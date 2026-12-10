"""Add upscaled Thief II object textures to a fitted KPF."""

import argparse
import csv
import io
import subprocess
from collections import Counter
from hashlib import sha256
from pathlib import Path
from struct import unpack_from
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

from PIL import Image, ImageChops


ALPHA_MASK = [0] + [255] * 255
ALPHA_TEST = [0] * 128 + [255] * 128


def archive_members(archive):
    members = {}
    for entry in archive.infolist():
        if entry.is_dir():
            continue
        path = entry.filename.replace("\\", "/").lower()
        if path in members:
            raise ValueError(f"Duplicate archive name: {entry.filename}")
        members[path] = entry
    return members


def mask_for(original):
    if original.mode == "P" and "transparency" not in original.info:
        # Dark Engine interprets palette index zero as transparent.
        return Image.frombytes("L", original.size, original.tobytes()).point(ALPHA_MASK)
    return original.convert("RGBA").getchannel("A")


def prepare(source, original_assets, source_members, stage):
    textures = {}
    for folder in ("txt", "txt16"):
        directory = source / "obj" / folder
        for file in sorted(directory.glob("*.png")):
            original_name = f"{folder}/{file.name[:-4]}".lower()
            if original_name not in source_members:
                raise ValueError(f"{file} does not match an original object texture")
            stem = Path(original_name).stem
            if not stem.isascii() or any(char.isspace() for char in stem):
                raise ValueError(f"Cannot use unquoted material path for {file}")
            material = f"obj/{folder}/{stem}.mtl"
            if material in textures:
                raise ValueError(f"Multiple sources target the same game material: {material}")

            with Image.open(io.BytesIO(original_assets.read(source_members[original_name]))) as original:
                with Image.open(file) as upscale:
                    if upscale.format != "PNG":
                        raise ValueError(f"Expected PNG image: {file}")
                    if (upscale.width * original.height != upscale.height * original.width or
                            upscale.width <= original.width or upscale.height <= original.height):
                        raise ValueError(f"Expected an upscale with original proportions: {file}")
                    alpha = mask_for(original)
                    cutout = alpha.getextrema() != (255, 255)
                    kind = "cutout" if cutout else "opaque"
                    staged_png = stage / kind / folder / f"{stem}.png"
                    staged_png.parent.mkdir(parents=True, exist_ok=True)
                    rgba = upscale.convert("RGBA")
                    if cutout:
                        rgba.putalpha(alpha.resize(upscale.size, Image.Resampling.NEAREST))
                    rgba.save(staged_png, compress_level=1)
                    textures[material] = {
                        "input": str(file.relative_to(source)),
                        "original": f"obj/{source_members[original_name].filename}",
                        "original_size": f"{original.width}x{original.height}",
                        "upscaled_size": f"{upscale.width}x{upscale.height}",
                        "mask": kind,
                        "texture": f"obj/_t2objectai/{folder}/{stem}.dds",
                        "staged": staged_png,
                    }
    if not textures:
        raise ValueError("No original-name PNGs found under obj/txt or obj/txt16")
    return textures


def convert(textures, converter, stage):
    for kind in ("cutout", "opaque"):
        for folder in ("txt", "txt16"):
            directory = stage / kind / folder
            if not directory.exists():
                continue
            names = sorted(file.name for file in directory.glob("*.png"))
            listing = directory / "files.txt"
            listing.write_text("\n".join(names) + "\n", encoding="ascii")
            options = ["-nologo", "-f", "BC7_UNORM", "-m", "0", "-o", ".", "--file-list", listing.name]
            if kind == "cutout":
                options += ["--keep-coverage", "0.5"]
            result = subprocess.run([str(converter), *options], cwd=directory,
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            (directory / "texconv.log").write_bytes(result.stdout)
            if result.returncode:
                raise RuntimeError(result.stdout.decode(errors="replace"))
            print(f"Converted {len(names)} {kind} textures in {folder}.", flush=True)

    for row in textures.values():
        png = row["staged"]
        dds = png.with_suffix(".dds")
        with dds.open("rb") as handle:
            header = handle.read(148)
        with Image.open(dds) as image, Image.open(png) as expected:
            mip_levels = max(expected.size).bit_length()
            if (header[:4] != b"DDS " or header[84:88] != b"DX10" or
                    unpack_from("<I", header, 128)[0] != 98 or
                    unpack_from("<I", header, 28)[0] != mip_levels or image.size != expected.size):
                raise ValueError(f"Unexpected DDS format, dimensions or mip count: {dds}")
            alpha = image.convert("RGBA").getchannel("A").point(ALPHA_TEST)
            if ImageChops.difference(alpha, expected.getchannel("A").point(ALPHA_TEST)).getbbox():
                raise ValueError(f"Compression changed the level-zero cutout: {dds}")
        row["staged"] = dds
        row["mip_levels"] = mip_levels


def material_pass(row):
    lines = ["render_material_only 1"]
    if row["mask"] == "cutout":
        lines.append("force_alpha_key 1")
    # Leave the original logical texture and model UVs in place while sampling HD art.
    lines.extend(("", "render_pass", "{", f"    texture {row['texture'][:-4]}", "    shaded 1", "}", ""))
    return "\n".join(lines).encode("ascii")


def assemble(baseline, textures, output, stage):
    temporary = stage / output.name
    with ZipFile(baseline) as base:
        old = archive_members(base)
        additions = {key for material, row in textures.items() for key in (material, row["texture"])}
        if old.keys() & additions:
            raise ValueError(f"Would overwrite fitted assets: {sorted(old.keys() & additions)}")
        for material in textures:
            logical = material[:-4]
            if any(logical + extension in old for extension in (".dds", ".png", ".gif", ".pcx", ".tga")):
                raise ValueError(f"Fitted pack already overrides {logical}")
        with ZipFile(temporary, "w") as result:
            result.comment = base.comment
            for entry in base.infolist():
                result.writestr(ZipInfo(entry.filename, entry.date_time), base.read(entry),
                                compress_type=entry.compress_type, compresslevel=1)
            for material, row in sorted(textures.items()):
                result.writestr(material, material_pass(row), compress_type=ZIP_DEFLATED)
                result.write(row["staged"], row["texture"], compress_type=ZIP_STORED)
        with ZipFile(temporary) as result:
            indexed = archive_members(result)
            if set(indexed) != old.keys() | additions or result.testzip() is not None:
                raise ValueError("KPF failed member or CRC verification")
            if any((indexed[path].CRC, indexed[path].file_size) != (entry.CRC, entry.file_size)
                   for path, entry in old.items()):
                raise ValueError("The output changed a fitted asset")
    temporary.rename(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for flag in ("original", "source", "baseline", "texconv", "output"):
        parser.add_argument("--" + flag, type=Path, required=True)
    args = parser.parse_args()
    output = args.output.resolve()
    workspace = Path(__file__).resolve().parents[1]
    manifest = output.with_suffix(".csv")
    if output.suffix.lower() != ".kpf" or not output.is_relative_to(workspace / ".local"):
        parser.error("Choose a .kpf output under the workspace's .local directory")
    if output.exists() or manifest.exists():
        parser.error("Output or manifest already exists")
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent, prefix="build-objects-") as temporary:
        stage = Path(temporary)
        with ZipFile(args.original / "RES" / "obj.crf") as archive:
            textures = prepare(args.source, archive, archive_members(archive), stage)
        convert(textures, args.texconv.resolve(strict=True), stage)
        assemble(args.baseline, textures, output, stage)
        rows = [{"material": material, **{key: value for key, value in row.items() if key != "staged"}}
                for material, row in sorted(textures.items())]
        with manifest.open("w", encoding="utf-8-sig", newline="") as handle:
            writer = csv.DictWriter(handle, fieldnames=list(rows[0]))
            writer.writeheader()
            writer.writerows(rows)
    digest = sha256()
    with output.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    print(f"{len(textures)} textures: {dict(Counter(row['mask'] for row in textures.values()))}")
    print(f"SHA-256 {digest.hexdigest()}")
    print(output)
    print(manifest)


if __name__ == "__main__":
    main()
