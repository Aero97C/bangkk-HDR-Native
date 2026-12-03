#!/usr/bin/env python3
"""Build the local HDR display payload for the exact tested bangkk vendor.

No downloads, root access, device access or firmware writes. The original
file must be obtained by the user. The output is never written unless both
the input and reconstructed output match the known SHA-256 hashes.
"""
import argparse
import hashlib
from pathlib import Path
import sys

STOCK_SHA256 = "e7228ea6b5c4eccd56e7fe2102367626a6d81f89c66206a2b7a60bf372865362"
PATCHED_SHA256 = "5ea2295e411454a4cb377e19fb56a88cf74138d71c5711b6f6a8f960ce5fd11f"

# Recorded in the original bangkk display research: one AArch64 instruction
# in DisplayBuiltIn::GetConfig at file offset 0x42c60.
OFFSET = 0x42C60
ORIGINAL = bytes.fromhex("e8 53 45 39")  # ldrb w8, [sp, #0x154]
REPLACEMENT = bytes.fromhex("28 00 80 52")  # mov w8, #1


def digest(data):
    return hashlib.sha256(data).hexdigest()


def reconstruct(stock):
    if digest(stock) != STOCK_SHA256:
        raise ValueError("Unsupported stock library: SHA-256 does not match.")
    if stock[OFFSET:OFFSET + len(ORIGINAL)] != ORIGINAL:
        raise ValueError("Unexpected instruction at the recorded offset.")
    result = stock[:OFFSET] + REPLACEMENT + stock[OFFSET + len(ORIGINAL):]
    if digest(result) != PATCHED_SHA256:
        raise ValueError("Reconstruction did not match the validated payload hash.")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stock", type=Path, help="Original libsdmcore.so")
    parser.add_argument("output", type=Path, help="New output file, never overwritten")
    args = parser.parse_args()
    try:
        result = reconstruct(args.stock.read_bytes())
        # Exclusive creation also prevents accidental in-place modifications.
        with args.output.open("xb") as output:
            output.write(result)
    except (OSError, ValueError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    print(f"Verified output SHA-256: {digest(result)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
