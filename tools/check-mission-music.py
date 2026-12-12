"""Compare the two adaptive scores and their trigger markers with a local Thief II install."""

import argparse
from pathlib import Path
from struct import unpack_from
from zipfile import ZipFile


def database_chunks(path):
    data = path.read_bytes()
    if data[268:272] != bytes.fromhex("deadbeef"):
        raise ValueError(f"Invalid mission database: {path}")
    directory, = unpack_from("<I", data)
    count, = unpack_from("<I", data, directory)
    result = {}
    for item in range(directory + 4, directory + 4 + count * 20, 20):
        tag, offset, size = unpack_from("<12sII", data, item)
        result[tag.split(b"\0", 1)[0]] = data[offset + 24:offset + 24 + size]
    return result


def music_markers(chunks):
    data = chunks.get(b"P$AmbientHa", b"")
    result = {}
    offset = 0
    while offset < len(data):
        obj, size = unpack_from("<iI", data, offset)
        start = offset + 8
        offset = start + size
        flags, = unpack_from("<I", data, start + 8)
        if flags & 16:
            result[obj] = data[start:offset]
    return result


def main(original, campaign):
    with ZipFile(original / "RES/song.crf") as songs, ZipFile(original / "RES/snd.crf") as sounds:
        tracks = {name.lower(): name for name in songs.namelist()}
        silence = next(name for name in sounds.namelist() if name.lower() == "sfx/empty.wav")
        if (campaign / "snd/sfx/t2sil.wav").read_bytes() != sounds.read(silence):
            raise ValueError("Campaign silence differs from the original sample")
        for mission, expected_markers, offsets in [(1, 10, (88, 968)), (4, 8, (88, 440))]:
            filename = f"miss{mission}.mis"
            old_chunks = database_chunks(original / filename)
            new_chunks = database_chunks(campaign / filename)
            markers = music_markers(old_chunks)
            if len(markers) != expected_markers or markers != music_markers(new_chunks):
                raise ValueError(f"Authored music markers differ in {filename}")
            if old_chunks[b"SONGPARAMS"] != new_chunks[b"SONGPARAMS"]:
                raise ValueError(f"Song parameters differ in {filename}")
            track = old_chunks[b"SONGPARAMS"].split(b"\0", 1)[0].decode("ascii") + ".snc"
            expected = bytearray(songs.read(tracks[track]))
            for offset in offsets:
                if expected[offset:offset + 10] != b"empty.wav\0":
                    raise ValueError(f"Unexpected sample field in {track} at {offset}")
                expected[offset:offset + 9] = b"t2sil.wav"
            if (campaign / "song" / track).read_bytes() != expected:
                raise ValueError(f"Unexpected changes to {track}")
            print(f"{filename}: {expected_markers} original markers, 2 isolated silence references")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path)
    parser.add_argument("campaign", type=Path)
    args = parser.parse_args()
    main(args.original, args.campaign)
