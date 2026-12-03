# Building the Moto G84 HDR module

[Português](compilacao.md) · [Project](../README.en.md) · [Device evidence](technical-notes.md)

## Reproduce the public ZIP

Run these commands in a checkout of the version you want to reproduce. They require Python 3 and, for the tests, a Unix-like shell with the usual file utilities. Python uses the standard library.

```sh
python3 tools/package_module.py --output-dir out
(cd out && sha256sum -c bangkk-hdr-native-2.3.0.zip.sha256)
cmp out/bangkk-hdr-native-2.3.0.zip downloads/bangkk-hdr-native-2.3.0.zip
python3 -m unittest discover -s tests -v
```

The packager writes an uncompressed ZIP with fixed timestamps, file order and Unix modes. Its six entries are the module metadata, the installer hook, the shared shell functions, the boot service, the activator and the display XML. The archive contains the module files at its root, as expected by KernelSU Manager. An explicit file list excludes any local firmware or build products. [Packager](../tools/package_module.py) · [KernelSU module format](https://kernelsu.org/guide/module.html#module-installer)

## Reconstruct the library on a computer

Obtain `vendor/lib64/libsdmcore.so` from your own unmodified Motorola vendor image or backup for `V1TCS35H.88-16-8`. On a running HDR-enabled system, the visible `/vendor/lib64/libsdmcore.so` can already be the modified file. Use a new output filename.

```sh
python3 tools/build_payload.py /path/to/stock/libsdmcore.so /path/to/new/libsdmcore-hdr.so
```

| Reference | SHA-256 |
| --- | --- |
| Stock library, 473,384 bytes | `e7228ea6b5c4eccd56e7fe2102367626a6d81f89c66206a2b7a60bf372865362` |
| Active HDR library, 473,384 bytes | `5ea2295e411454a4cb377e19fb56a88cf74138d71c5711b6f6a8f960ce5fd11f` |
| Display configuration XML | `caf68bec61887e04761c54878276d124ad9a5b6960e383c521452b8900ac3bfd` |

The entire difference between the two reference libraries is one AArch64 instruction in the display configuration routine, at file offset `0x42c60`. The original bytes are `e8 53 45 39` and the replacement bytes are `28 00 80 52`. The Python builder verifies the source digest, the instruction and the full result. It uses exclusive output creation. Keep both vendor files local. [Offline builder](../tools/build_payload.py)

## What the installer does on the phone

KernelSU extracts the package into its staging directory. The hook checks the codename, ROM, vendor fingerprint, panel, environment and XML digest. It copies the visible vendor library to a temporary file there, verifies the input and reconstructs it when needed. During an upgrade, an already active copy with the exact target hash can be reused. The hook gives the result its final filename only after its full digest matches. An unknown library or an existing failed transaction stops installation. Boot activation repeats its own checks against the stock vendor view. [Installer](../module/customize.sh) · [Device and digest checks](../module/common.sh)

## Reference-device verification · December 3, 2026

1. Read the original file directly from the ext4 vendor filesystem underlying the active RAM overlay on the reference phone. The vendor mount and running display services stayed in place.
2. Compared the original with the live library. They had the two SHA-256 values above. Exactly four bytes differed, all at the recorded instruction.
3. Ran the published Python builder on that stock file. Its output had the live library’s SHA-256.
4. Extracted the public ZIP to a temporary RAM directory on the G84. The installer hook ran under the device’s KernelSU BusyBox with the active library. The shell reconstruction also ran on the genuine stock file. Both results matched the live library byte-for-byte.
5. Ran the packaged activator with `--check` against the active display. It returned `HEALTH PASS`. These checks exercised the hook and the verification code. A full KernelSU Manager install and reboot with v2.3.0 remains to be exercised.

The host tests cover known and unknown input, a wrong instruction, a wrong output digest, upgrade input, output preservation, device checks, the worker guard, package layout, permissions and byte-for-byte reproduction of the published ZIP. [Tests](../tests)
