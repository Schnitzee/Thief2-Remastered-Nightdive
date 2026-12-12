"""Compare authored Thief II ambient cues and their WAV candidates in both games."""

import argparse
import hashlib
import json
import runpy
from collections import defaultdict
from contextlib import ExitStack
from pathlib import Path, PurePosixPath
from struct import unpack_from
from zipfile import ZipFile

database_chunks = runpy.run_path(str(Path(__file__).with_name("check-mission-music.py")))["database_chunks"]
MISSION_IDS = (1, 2, *range(4, 17))


def properties(data):
    offset = 0
    while offset < len(data):
        obj, length = unpack_from("<iI", data, offset)
        offset += 8
        if offset + length > len(data):
            raise ValueError(f"Truncated property for object {obj}")
        yield obj, data[offset:offset + length]
        offset += length


def schema_samples(data):
    offset = 0
    while offset < len(data):
        obj, count = unpack_from("<iI", data, offset)
        offset += 8
        for _ in range(count):
            length, = unpack_from("<I", data, offset)
            offset += 4
            if offset + length >= len(data):
                raise ValueError(f"Truncated sample for schema {obj}")
            yield obj, offset, data[offset:offset + length].decode("ascii"), data[offset + length]
            offset += length + 1


def read_ambience(original):
    gamesys = database_chunks(original / "dark.gam")
    object_names = {
        obj: raw[4:].split(b"\0", 1)[0].decode("latin-1")
        for obj, raw in properties(gamesys[b"P$SymName"])
    }
    schema_ids = {}
    samples = defaultdict(list)
    for obj, _, sample, _ in schema_samples(gamesys[b"SchSamp"]):
        schema_name = object_names[obj].lower()
        schema_ids[schema_name] = obj
        samples[schema_name].append(sample.lower())

    cues = []
    for mission in MISSION_IDS:
        chunks = database_chunks(original / f"miss{mission}.mis")
        marker_names = {
            obj: raw[4:].split(b"\0", 1)[0].decode("latin-1")
            for obj, raw in properties(chunks[b"P$SymName"])
        }
        for obj, raw in properties(chunks.get(b"P$AmbientHa", b"")):
            radius, gain, flags, *fields = unpack_from("<iiI16s16s16s", raw)
            schemas = [field.split(b"\0", 1)[0].decode("ascii").lower() for field in fields]
            cues.append({
                "mission": mission, "object": obj, "radius": radius, "gain": gain,
                "flags": flags, "name": marker_names.get(obj),
                "schemas": [name for name in schemas if name],
            })
    return cues, schema_ids, samples


def wav_index(archive, prefix=""):
    wavs = defaultdict(list)
    for entry in archive.infolist():
        path = PurePosixPath(entry.filename.lower())
        if entry.filename.lower().startswith(prefix) and path.suffix == ".wav":
            wavs[path.stem].append(entry)
    return wavs


def wav_duration(data):
    if data[:4] != b"RIFF" or data[8:12] != b"WAVE":
        return None
    rate = byte_rate = block_align = size = format_code = None
    sample_count = None
    offset = 12
    while offset + 8 <= len(data):
        tag, length = unpack_from("<4sI", data, offset)
        offset += 8
        if tag == b"fmt " and length >= 16:
            format_code, _, rate, byte_rate, block_align = unpack_from("<HHIIH", data, offset)
        elif tag == b"fact" and length >= 4:
            sample_count, = unpack_from("<I", data, offset)
        elif tag == b"data":
            size = length
        offset += length + (length % 2)
    if sample_count and rate:
        return round(sample_count / rate, 3)
    if size is not None and byte_rate and block_align and format_code == 1:
        return round(size / byte_rate, 3)
    return None


def compare(original, game, campaign):
    cues, schema_ids, schema_to_samples = read_ambience(original)
    gamesys = database_chunks(original / "dark.gam")
    schema_play = dict(properties(gamesys[b"P$SchPlayPa"]))
    schema_loop = dict(properties(gamesys[b"P$SchLoopPa"]))
    parents = defaultdict(list)
    links = gamesys[b"L$MetaProp"]
    for offset in range(0, len(links), 14):
        child, parent = unpack_from("<ii", links, offset + 4)
        parents[child].append(parent)

    def property_donor(obj, records):
        if obj in records:
            return obj
        for parent in parents[obj]:
            donor = property_donor(parent, records)
            if donor is not None:
                return donor
        return None

    play_donors = {obj: property_donor(obj, schema_play) for obj in schema_ids.values()}
    loop_donors = {obj: property_donor(obj, schema_loop) for obj in schema_ids.values()}
    stream_cues = defaultdict(set)
    authored = defaultdict(set)
    unresolved = defaultdict(set)
    for cue in cues:
        if cue["flags"] & 16:
            continue
        for schema in cue["schemas"]:
            if schema not in schema_ids:
                unresolved[schema].add(cue["mission"])
                continue
            schema_id = schema_ids[schema]
            if unpack_from("<I", schema_play.get(play_donors[schema_id], bytes(4)))[0] & 32:
                stream_cues[schema].add((cue["mission"], cue["object"]))
            for sample in schema_to_samples.get(schema, ()):
                authored[sample].add((cue["mission"], schema))

    collisions, missing_source, missing_campaign = [], [], []
    with ExitStack() as stack:
        source = stack.enter_context(ZipFile(original / "RES/snd.crf"))
        original_files = wav_index(source)
        mounts = []
        for path in ("thief.kpf", "mods/t1rsfx.kpf", "mods/t1fixed.kpf", "mods/thiefee.kpf"):
            pak = stack.enter_context(ZipFile(game / path))
            mounts.append((path, pak, wav_index(pak, "snd/")))
        for name, usage in sorted(authored.items()):
            sources = original_files.get(name, ())
            if not sources:
                missing_source.append(name)
                continue
            for entry in sources:
                expected = source.read(entry)
                relative = PurePosixPath("snd") / entry.filename
                imported = campaign / relative
                if not imported.is_file() or imported.read_bytes() != expected:
                    missing_campaign.append(str(relative))
                alternatives = []
                for path, pak, index in mounts:
                    for replacement in index.get(name, ()):
                        if replacement.filename.lower() != str(relative).lower():
                            continue
                        data = pak.read(replacement)
                        if data != expected:
                            alternatives.append({"mount": path, "seconds": wav_duration(data)})
                if alternatives:
                    collisions.append({
                        "sample": name, "path": str(relative),
                        "sha256": hashlib.sha256(expected).hexdigest(),
                        "seconds": wav_duration(expected), "alternatives": alternatives,
                        "usedBy": sorted(usage),
                    })
    return {
        "markerCount": len(cues), "adaptiveEvents": [cue for cue in cues if cue["flags"] & 16],
        "streamedAmbience": {
            name: {
                "object": schema_ids[name],
                "playDonor": play_donors[schema_ids[name]],
                "playHex": schema_play[play_donors[schema_ids[name]]].hex(),
                "loopHex": schema_loop.get(loop_donors[schema_ids[name]], b"").hex(),
                "samples": schema_to_samples[name],
                "markers": sorted(markers),
            } for name, markers in sorted(stream_cues.items())
        },
        "ambientSampleCount": len(authored),
        "unresolvedSchemas": {name: sorted(missions) for name, missions in sorted(unresolved.items())},
        "missingOriginalWaves": missing_source, "changedOrMissingCampaignWaves": missing_campaign,
        "collisions": collisions,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path)
    parser.add_argument("game", type=Path)
    parser.add_argument("campaign", type=Path)
    parser.add_argument("--report", type=Path, required=True)
    args = parser.parse_args()
    result = compare(args.original, args.game, args.campaign)
    args.report.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print(f'{result["markerCount"]} markers, {result["ambientSampleCount"]} ambient WAV names, '
          f'{len(result["collisions"])} paths shared with different remaster WAVs')
