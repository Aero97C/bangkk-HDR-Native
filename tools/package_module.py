#!/usr/bin/env python3
"""Build the public KernelSU ZIP from the distributable files only."""
import argparse
import hashlib
from io import BytesIO
from pathlib import Path
import stat
from zipfile import ZIP_STORED, ZipFile, ZipInfo


ROOT = Path(__file__).resolve().parents[1]
# Keep local firmware, backups and unrelated files out of every public build.
FILES = {
    "activate.sh": 0o755,
    "common.sh": 0o644,
    "customize.sh": 0o644,
    "module.prop": 0o644,
    "payload/display_port_129.xml": 0o644,
    "service.sh": 0o755,
}


def package_bytes():
    buffer = BytesIO()
    with ZipFile(buffer, "w", compression=ZIP_STORED) as archive:
        for name, mode in FILES.items():
            entry = ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            entry.create_system = 3
            entry.external_attr = (stat.S_IFREG | mode) << 16
            archive.writestr(entry, (ROOT / "module" / name).read_bytes())
    return buffer.getvalue()


def release_name():
    metadata = dict(line.split("=", 1) for line in
                    (ROOT / "module/module.prop").read_text().splitlines())
    return f"bangkk-hdr-native-{metadata['version']}.zip"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=ROOT / "downloads")
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    name = release_name()
    contents = package_bytes()
    checksum = f"{hashlib.sha256(contents).hexdigest()}  {name}\n"
    (args.output_dir / name).write_bytes(contents)
    (args.output_dir / (name + ".sha256")).write_text(checksum, encoding="ascii")
    print(checksum, end="")


if __name__ == "__main__":
    main()
