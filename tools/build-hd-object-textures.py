"""Add upscaled Thief II object or mesh textures to a fitted KPF."""

import argparse
import csv
import io
from collections import Counter
from hashlib import sha256
from pathlib import Path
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


def prepare(source, original_assets, source_members, stage, asset_group):
    textures = {}
    for folder in ("txt", "txt16"):
        directory = source / asset_group / folder
        for file in sorted(directory.glob("*.png")):
            original_name = f"{folder}/{file.name[:-4]}".lower()
            if original_name not in source_members:
                raise ValueError(f"{file} does not match an original {asset_group} texture")
            stem = Path(original_name).stem
            if not stem.isascii() or any(char.isspace() for char in stem):
                raise ValueError(f"Cannot use unquoted material path for {file}")
            texture = f"{asset_group}/{folder}/{stem}.png"
            if texture in textures:
                raise ValueError(f"Multiple sources target the same game texture: {texture}")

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
                    staged_png = stage / texture
                    staged_png.parent.mkdir(parents=True, exist_ok=True)
                    pixels = upscale.convert("RGB")
                    if cutout:
                        alpha = alpha.point(ALPHA_TEST).resize(upscale.size, Image.Resampling.NEAREST)
                        pixels.putalpha(alpha)
                    pixels.save(staged_png, compress_level=2)
                    with Image.open(staged_png) as checked:
                        if (checked.size != upscale.size or checked.mode != pixels.mode or
                                ImageChops.difference(checked, pixels).getbbox(alpha_only=False)):
                            raise ValueError(f"PNG encoding changed the color or alpha: {file}")
                    textures[texture] = {
                        "input": str(file.relative_to(source)),
                        "original": f"{asset_group}/{source_members[original_name].filename}",
                        "original_size": f"{original.width}x{original.height}",
                        "upscaled_size": f"{upscale.width}x{upscale.height}",
                        "mask": kind,
                        "texture": texture,
                        "material": texture[:-4] + ".mtl" if cutout else "",
                        "staged": staged_png,
                    }
    if not textures:
        raise ValueError(f"No original-name PNGs found under {asset_group}/txt or {asset_group}/txt16")
    return textures


def assemble(baseline, textures, output, stage):
    temporary = stage / output.name
    with ZipFile(baseline) as base:
        old = archive_members(base)
        additions = {key for row in textures.values() for key in (row["material"], row["texture"]) if key}
        if old.keys() & additions:
            raise ValueError(f"Would overwrite fitted assets: {sorted(old.keys() & additions)}")
        for texture in textures:
            logical = texture[:-4]
            if any(logical + extension in old for extension in (".mtl", ".dds", ".png", ".gif", ".pcx", ".tga")):
                raise ValueError(f"Fitted pack already overrides {logical}")
        with ZipFile(temporary, "w") as result:
            result.comment = base.comment
            for entry in base.infolist():
                result.writestr(ZipInfo(entry.filename, entry.date_time), base.read(entry),
                                compress_type=entry.compress_type, compresslevel=1)
            for row in textures.values():
                if row["material"]:
                    # Keep binary masks out of the mip generator that thins dense foliage.
                    result.writestr(row["material"], b"force_alpha_key 1\nno_mipmap 1\n",
                                    compress_type=ZIP_DEFLATED)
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
    for flag in ("original", "source", "baseline", "output"):
        parser.add_argument("--" + flag, type=Path, required=True)
    parser.add_argument("--asset-group", choices=("obj", "mesh"), default="obj",
                        help="Original resource archive and texture directory (default: obj)")
    parser.add_argument("--mesh-source", type=Path,
                        help="Also add mesh upscales to an object build")
    args = parser.parse_args()
    if args.mesh_source and args.asset_group != "obj":
        parser.error("--mesh-source goes with --asset-group obj")
    output = args.output.resolve()
    workspace = Path(__file__).resolve().parents[1]
    manifest = output.with_suffix(".csv")
    if output.suffix.lower() != ".kpf" or not output.is_relative_to(workspace / ".local"):
        parser.error("Choose a .kpf output under the workspace's .local directory")
    if output.exists() or manifest.exists():
        parser.error("Output or manifest already exists")
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent, prefix=f"build-{args.asset_group}-") as temporary:
        stage = Path(temporary)
        sources = {args.asset_group: args.source}
        if args.mesh_source:
            sources["mesh"] = args.mesh_source
        textures = {}
        for group, source in sources.items():
            with ZipFile(args.original / "RES" / f"{group}.crf") as archive:
                textures.update(prepare(source, archive, archive_members(archive), stage, group))
            print(f"Staged {group} textures.", flush=True)
        assemble(args.baseline, textures, output, stage)
        rows = [{key: value for key, value in row.items() if key != "staged"}
                for row in textures.values()]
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
