"""Extend a Thief II KPF with compatible Nightdive model paths from both games."""

import argparse
import hashlib
import json
import posixpath
import re
from collections import defaultdict
from pathlib import Path, PurePosixPath
from struct import unpack_from
from tempfile import NamedTemporaryFile
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo


IMAGE_EXTENSIONS = {".dds", ".png", ".tga", ".gif", ".pcx", ".cel", ".bmp", ".jpg", ".jpeg"}
SUPPORT_EXTENSIONS = IMAGE_EXTENSIONS | {".mtl", ".inc"}
NON_HUMANOID_MESHES = {"rope", "ropevine", "spidalb", "spidbea", "spidey7"}
ZOMBIE_PART = re.compile(r"(?:ham)?zom\d+")
MESH_TEXTURE = re.compile(rb"[\w.~!+-]{2,28}\.(?:psd|png|dds|tga|gif|pcx|bmp)(?=\x00)", re.I)
DEPENDENCY = re.compile(r'^\s*(include|texture)\s+(?:"([^"]+)"|(\S+))', re.I)
MATERIAL_PATH = re.compile(r"\b(?:materials|env)/[\w./-]+", re.I)
# The hidden door asks for the ND-prefixed name, but Nightdive ships GOLDMAN.dds.
TEXTURE_ALIASES = {"obj/txt16/nd-goldman.dds": "obj/txt16/goldman.dds"}


def index(archive):
    entries = {}
    for entry in archive.infolist():
        if entry.is_dir():
            continue
        path = entry.filename.replace("\\", "/").lower()
        if path.startswith("/") or any(part in ("", ".", "..") or ":" in part for part in path.split("/")):
            raise ValueError(f"Unsafe KPF member {entry.filename!r}")
        if path in entries:
            raise ValueError(f"Ambiguous case-insensitive member {entry.filename!r}")
        entries[path] = entry
    return entries


def original_models(original):
    paths = set()
    for namespace in ("obj", "mesh"):
        with ZipFile(original / "RES" / f"{namespace}.crf") as archive:
            paths.update(f"{namespace}/{key}" for key in index(archive) if key.endswith(".bin"))
    return paths


def model_textures(model):
    magic, version = unpack_from("<4sI", model)
    if magic == b"LGMM" and version == 1:
        return {m.group().decode("ascii").lower() for m in MESH_TEXTURE.finditer(model)}
    if magic != b"LGMD" or version not in (3, 4, 6):
        raise ValueError(f"Unsupported model format {magic!r} version {version}")

    count = model[0x42]
    start, end = unpack_from("<II", model, 0x4A)
    if not 0 < start <= start + count * 26 <= end <= len(model):
        raise ValueError("Invalid object material table")
    return {
        model[offset:offset + 16].split(b"\x00", 1)[0].decode("ascii").lower()
        for offset in range(start, start + count * 26, 26)
        if model[offset + 16] == 0
    }


def texture_key(path):
    # PSD suffix digits identify multiple material slots for the same texture.
    path = re.sub(r"\.psd\d*$", "", path, flags=re.I)
    suffix = PurePosixPath(path).suffix
    return path.removesuffix(suffix) if suffix in SUPPORT_EXTENSIONS else path


def extra_assets(nightdive, source, models):
    resources = defaultdict(set)
    for path in source:
        suffix = PurePosixPath(path).suffix
        if suffix in SUPPORT_EXTENSIONS:
            resources[texture_key(path)].add(path)
    additions = set(models)
    aliases = {}
    missing_resources = defaultdict(set)
    for path in models:
        stem = path.removesuffix(".bin")
        additions.update(stem + ext for ext in (".txt", ".cal", ".mtl", ".inc") if stem + ext in source)
        namespace = path.split("/", 1)[0]
        for reference in sorted(model_textures(nightdive.read(source[path]))):
            if re.fullmatch(r"replace\d+\.(?:gif|png|pcx|tga|dds)", reference):
                continue
            stem = texture_key(reference)
            folders = (f"{namespace}/txt16/", f"{namespace}/txt/", "obj/txt16/", "mesh/txt16/", "tex/")
            files = {name for folder in folders for name in resources[folder + stem]}
            if files:
                additions.update(files)
            elif f"{namespace}/txt16/{stem}.dds" in TEXTURE_ALIASES:
                alias = f"{namespace}/txt16/{stem}.dds"
                original = TEXTURE_ALIASES[alias]
                if original not in source:
                    raise ValueError(f"Missing alternate source for {alias}: {original}")
                aliases[alias] = original
            else:
                missing_resources[reference].add(path)

    pending = [path for path in additions if path.endswith((".mtl", ".inc"))]
    while pending:
        path = pending.pop()
        text = nightdive.read(source[path]).decode("latin1")
        dependencies = set()
        for line in text.splitlines():
            line = line.split("//", 1)[0].replace("\\", "/").lower()
            match = DEPENDENCY.match(line)
            if match:
                directive, quoted, token = match.groups()
                value = quoted or token
                if not value.startswith("$"):
                    if directive == "include":
                        # KPF includes may resolve relative to the current directory
                        # or to an archive root after leading parent components.
                        relative = posixpath.normpath(posixpath.join(posixpath.dirname(path), value))
                        while value.startswith("../"):
                            value = value[3:]
                        dependencies.add(relative if texture_key(relative) in resources else value)
                        continue
                    dependencies.add(value)
            dependencies.update(MATERIAL_PATH.findall(line))
        for dependency in dependencies:
            files = resources[texture_key(dependency)]
            if not files:
                missing_resources[dependency].add(path)
            for item in files - additions:
                additions.add(item)
                if item.endswith((".mtl", ".inc")):
                    pending.append(item)
    return additions, aliases, missing_resources


def build(original, baseline_path, remaster, output):
    hd_path = remaster / "mods" / "thiefee.kpf"
    with ZipFile(baseline_path) as baseline, ZipFile(hd_path) as nightdive:
        base = index(baseline)
        source = index(nightdive)
        candidates = sorted(original_models(original) & (source.keys() - base.keys()))
        exclusions = {}
        for path in candidates:
            stem = PurePosixPath(path).stem
            if path.startswith("mesh/") and stem not in NON_HUMANOID_MESHES:
                exclusions[path] = "Skinned mesh outside the confirmed spider, rope and vine set"
            if path.startswith("obj/") and ZOMBIE_PART.fullmatch(stem):
                exclusions[path] = "Humanoid enemy body part"
        models = sorted(set(candidates) - exclusions.keys())
        if not models:
            raise ValueError("No missing HD models matched the original Thief II archives")

        selected, aliases, missing_resources = extra_assets(nightdive, source, models)
        new_files = {path: source[path] for path in selected - base.keys()}
        for path, original in aliases.items():
            if path not in base and path not in new_files:
                new_files[path] = source[original]
        added = sorted(new_files)
        patches = {}
        if "obj/tablfan2.bin" in models:
            file = Path(__file__).with_name("hd-model-patches") / "miss1.mis.dml"
            if file.name in base:
                raise ValueError(f"Baseline already supplies a patch for the table: {file.name}")
            patches[file.name] = file.read_bytes()
        output.parent.mkdir(parents=True, exist_ok=True)
        with NamedTemporaryFile(dir=output.parent, prefix=output.name, suffix=".part", delete=False) as temp:
            temporary = Path(temp.name)
        try:
            with ZipFile(temporary, "w", compression=ZIP_DEFLATED, compresslevel=1) as result:
                for archive, files in ((baseline, base), (nightdive, {path: new_files[path] for path in added})):
                    for path, entry in files.items():
                        name = path if path in aliases and path not in base else entry.filename
                        member = ZipInfo(name, entry.date_time)
                        compression = ZIP_STORED if path.endswith(".dds") else ZIP_DEFLATED
                        result.writestr(member, archive.read(entry), compress_type=compression, compresslevel=1)
                for name, data in patches.items():
                    result.writestr(ZipInfo(name), data, compress_type=ZIP_DEFLATED)
            with ZipFile(temporary) as result:
                actual = index(result)
                if set(actual) != base.keys() | set(added) | patches.keys() or result.testzip() is not None:
                    raise ValueError("Output archive failed member and CRC checks")
                for path in base.keys() | new_files.keys():
                    entry = actual[path]
                    expected = base[path] if path in base else new_files[path]
                    if (entry.CRC, entry.file_size) != (expected.CRC, expected.file_size):
                        raise ValueError(f"Output changed the contents of {path}")
                for name, data in patches.items():
                    if result.read(actual[name]) != data:
                        raise ValueError(f"Output changed the contents of {name}")
            temporary.rename(output)
        finally:
            temporary.unlink(missing_ok=True)

    digest = hashlib.sha256()
    with output.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return {
        "sha256": digest.hexdigest(),
        "baseline_entries": len(base),
        "models_added": models,
        "support_added": sorted(set(added) - set(models)),
        "models_excluded": exclusions,
        "texture_aliases": aliases,
        "campaign_patches": sorted(patches),
        "unresolved_resource_names": {key: sorted(paths) for key, paths in sorted(missing_resources.items())},
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--original", required=True, type=Path, help="Original Thief II installation")
    parser.add_argument("--remaster", required=True, type=Path, help="Thief Remastered installation")
    parser.add_argument("--baseline", required=True, type=Path, help="Compatible thief2_hd.kpf")
    parser.add_argument("--output", required=True, type=Path, help="New .kpf path within the workspace")
    args = parser.parse_args()
    workspace = Path(__file__).resolve().parents[1]
    output = args.output.resolve()
    manifest = output.with_suffix(".json")
    if not output.is_relative_to(workspace / ".local") or output.suffix.lower() != ".kpf":
        parser.error("Choose a .kpf output under the workspace's .local directory")
    if output.exists() or manifest.exists():
        parser.error("The output archive or manifest already exists")
    report = build(args.original, args.baseline, args.remaster, output)
    manifest.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"Added {len(report['models_added'])} models and {len(report['support_added'])} supporting files.")
    print(f"Excluded {len(report['models_excluded'])} models.")
    print(output)
    print(manifest)


if __name__ == "__main__":
    main()
