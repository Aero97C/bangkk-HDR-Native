# Reconstructing the display payload locally

This procedure is intentionally offline and does not touch an Android device. It is specific to the stock Motorola vendor build V1TCS35H.88-16-8 and the TM NT37703 panel. The library belongs to its respective copyright holders; obtain it from your own matching stock firmware or backup. Do not download a random prepatched library or distribute the generated binary.

## Build

1. Extract `vendor/lib64/libsdmcore.so` from the matching, unmodified stock firmware into a separate directory on your computer. A copy from an already HDR-enabled device is not the stock input.
2. Install Python 3 and clone this repository.
3. From the repository root, run:

```sh
python3 tools/build_payload.py /path/to/stock/libsdmcore.so module/payload/libsdmcore.so
```

The program checks the full SHA-256 of the original input, the expected instruction at the recorded file offset, and the full SHA-256 of the reconstructed output. It refuses unknown firmware and existing output files, including an attempt to overwrite the input. It does not write an output unless the two hashes match.

Expected stock SHA-256:

`e7228ea6b5c4eccd56e7fe2102367626a6d81f89c66206a2b7a60bf372865362`

Expected reconstructed SHA-256:

`5ea2295e411454a4cb377e19fb56a88cf74138d71c5711b6f6a8f960ce5fd11f`

## Validation status

The patched hash has been confirmed against the library currently in use on the tested Moto G84. The recorded instruction change is recovered from the original research notes. The local builder passed synthetic reconstruction and rejection tests (wrong input hash, unexpected instruction and wrong output hash). A successful run using a fresh copy of the actual stock firmware has not yet been independently reproduced in this publication session: the stock partition could not be accessed in an isolated, read-only mount without disturbing the live display setup.

Consequently the builder is provided as a hash-gated research tool, not a verified release installer. If a real stock input produces the expected output hash, it is byte-for-byte identical to the validated library. If any check fails, stop and report the discrepancy; do not relax the checks.

A complete module also needs the published scripts and XML, executable shell scripts, a compatible KernelSU setup, and a tested recovery mechanism. The repository does not contain a prebuilt flashable ZIP or the proprietary payload. Review [technical notes](technical-notes.md) before any device-side testing.

## Tests

```sh
python3 -m unittest discover -s tests -v
```
