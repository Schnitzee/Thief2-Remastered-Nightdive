"""Compare original authored interactive object models with a replacement KPF."""

import argparse
import json
from collections import defaultdict
from math import isfinite
from pathlib import Path
from struct import Struct, unpack_from
from zipfile import ZipFile


SUBOBJECT = Struct("<8sBi14f12h")
ATTACHMENT = Struct("<I3f")


def values(sequence):
    if not all(isfinite(value) for value in sequence):
        raise ValueError("non-finite coordinates")
    return [round(value, 5) for value in sequence]


def model_layout(data):
    if len(data) < 0x6E:
        raise ValueError("truncated header")
    magic, version = unpack_from("<4sI", data)
    if magic != b"LGMD" or version not in (3, 4, 6):
        raise ValueError(f"unsupported model format {magic!r}/{version}")

    attachment_count, object_count = unpack_from("<BB", data, 0x44)
    objects, materials, _, attachments, vertices = unpack_from("<5I", data, 0x46)
    if not 0x6E <= objects <= objects + object_count * SUBOBJECT.size <= materials <= len(data):
        raise ValueError("invalid subobject table")
    if not materials <= attachments <= attachments + attachment_count * ATTACHMENT.size <= vertices <= len(data):
        raise ValueError("invalid attachment table")

    parts = []
    for index in range(object_count):
        _, movement, parent, *fields = SUBOBJECT.unpack_from(data, objects + index * SUBOBJECT.size)
        minimum, maximum = fields[:2]
        child, sibling, attach_start, attach_count = fields[14:18]
        if attach_count < 0 or (attach_count and not 0 <= attach_start <= attachment_count - attach_count):
            raise ValueError(f"invalid attachment range for subobject {index}")
        parts.append({
            "movement": movement,
            "hierarchy": [parent, child, sibling],
            "range": values((minimum, maximum)),
            "matrix": values(fields[2:11]),
            "pivot": values(fields[11:14]),
            "attachments": [attach_start, attach_count] if attach_count else [],
        })

    markers = []
    for index in range(attachment_count):
        identifier, *point = ATTACHMENT.unpack_from(data, attachments + index * ATTACHMENT.size)
        markers.append([identifier, values(point)])
    return {"bounds": values(unpack_from("<6f", data, 0x18)),
            "origin": values(unpack_from("<3f", data, 0x30)), "parts": parts, "markers": markers}


def index(archive, prefix=""):
    return {entry.filename.lower()[len(prefix):]: entry for entry in archive.infolist()
            if entry.filename.lower().startswith(prefix) and entry.filename.lower().endswith(".bin")}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path, help="Original Thief II installation")
    parser.add_argument("pack", type=Path, help="Replacement KPF archive")
    parser.add_argument("interactions", type=Path, help="audit-switches --interactions --json output")
    args = parser.parse_args()

    fixtures = defaultdict(list)
    for obj in json.loads(args.interactions.read_text(encoding="utf-8")):
        model = obj["properties"].get("ModelName")
        if model:
            name = bytes.fromhex(model["bytes"]).split(b"\0", 1)[0].decode("latin-1").lower()
            fixtures[name + ".bin"].append(f'{obj["mission"]}/{obj["id"]}')

    report = {"matched": 0, "identical": 0, "different": [], "unsupported": []}
    with ZipFile(args.original / "RES" / "obj.crf") as original, ZipFile(args.pack) as pack:
        originals, replacements = index(original), index(pack, "obj/")
        for name in sorted(fixtures.keys() & originals.keys() & replacements.keys()):
            source, replacement = original.read(originals[name]), pack.read(replacements[name])
            report["matched"] += 1
            if source == replacement:
                report["identical"] += 1
                continue
            try:
                before, after = model_layout(source), model_layout(replacement)
            except ValueError as exc:
                report["unsupported"].append({"model": name, "reason": str(exc)})
                continue
            changes = [field for field in before if before[field] != after[field]]
            if changes:
                report["different"].append({"model": name, "fixtures": fixtures[name], "changes": changes,
                                            "original": before, "replacement": after})
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
