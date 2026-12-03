# Native HDR on the Moto G84 5G

[Português do Brasil](README.md) · [Download module 2.3.0](https://github.com/Aero97C/bangkk-HDR-Native/releases/download/v2.3.0/bangkk-hdr-native-2.3.0.zip) · [SHA-256](https://github.com/Aero97C/bangkk-HDR-Native/releases/download/v2.3.0/bangkk-hdr-native-2.3.0.zip.sha256) · [Release notes](https://github.com/Aero97C/bangkk-HDR-Native/releases/tag/v2.3.0)

This KernelSU module enables **Enhanced HDR brightness** on the Motorola Moto G84 5G (`bangkk`) running crDroid 13.1 with Android 17. Users can turn it on and adjust its intensity for compatible photos and videos. The module enables Android’s display pipeline. One playback test also ran **YouTube at 480p60 HDR in Chrome**.

**Have another Moto G84?** A second device can help confirm the result. You can contribute a baseline by checking whether Settings shows the control and reporting your ROM build and panel. [Join the community test](https://github.com/Aero97C/bangkk-HDR-Native/issues/1)

<p align="center"><img src="docs/images/hdr-settings.jpg" width="285" alt="Moto G84 settings showing Enhanced HDR brightness enabled, its SDR and HDR preview and its intensity slider"></p>

*Screenshot from the test device. The preview shows Android’s control. Measuring physical brightness requires an instrument.*

## What worked

| On the reference G84 | Observed result |
| --- | --- |
| Android and display | Android reported HDR capabilities at 60, 90 and 120 Hz. The native brightness control was available and adjustable. |
| YouTube in Chrome | «Costa Rica in HDR» played at **480p60** with 10-bit VP9 and BT.2020/PQ. Android reported an active HDR layer. The player dropped 38 of 7,750 frames (0.49%). A 1080p60 HDR option appeared. Sustained playback at that resolution remains unverified. |
| YouTube in Morphe | The player received HDR representations down to 480p and selected SDR stream 303, including in fullscreen. The official YouTube app still needs a separate test. |
| Ultra HDR photos | The owner observed the effect on compatible photos. Independent reproduction and calibrated luminance measurements are still open. |

The hardware composer reported HDR10, HLG and HDR10+ support and `dv=false`. Android’s base list also included Dolby Vision. The project makes no Dolby Vision playback or certification claim. [Device evidence](docs/technical-notes.md)

## Compatibility for 2.3.0

| Requirement | Reference-device configuration |
| --- | --- |
| Device and panel | Motorola Moto G84 5G, `bangkk`, `tm_nt37703_U8_1080x2400_655_dsc_vdo` |
| Android | crDroid 13.1, build `v13.1-20261108`, Android 17 (API 37) |
| Vendor firmware | Motorola Android 15 build `V1TCS35H.88-16-8`. The installer checks the complete fingerprint and the library digest. |
| Root environment | KernelSU with `resetprop` and kernel OverlayFS support. Disable the old `g84_hdr_unlock` module and reboot first if you used it. |

The v2.3.0 installer checks the property `ro.crdroid.version=17.0`. The ROM release is recorded separately as `ro.crdroid.build.version=13.1`. This accounts for the “17.0” label in the v2.3.0 installer. [Official G84 build](https://crdroid.net/bangkk/13)

One phone has been tested. The v2.2 activator logged seven completed transactions. On December 3, 2026, the **v2.3.0** installer prepared the library in a temporary directory on the same G84 and the new health check returned `HEALTH PASS`. A complete Manager installation and reboot with **v2.3.0** is still pending.

## Install

1. Verify the configuration above and arrange a way to boot with the module disabled. After the first unlock, activation restarts the display services and Android framework. The screen can go black and open apps can close. [KernelSU recovery](https://kernelsu.org/guide/rescue-from-bootloop.html)
2. Download **bangkk-hdr-native-2.3.0.zip** using the link at the top. This is the KernelSU package. To verify the download, place its SHA-256 file alongside it and run `sha256sum -c bangkk-hdr-native-2.3.0.zip.sha256`.
3. In **KernelSU Manager → Modules → Install from file**, select the ZIP and wait for confirmation. The installer prepares the library from the phone’s own copy. The public ZIP contains only scripts, metadata and display XML.
4. Reboot and unlock once. Allow the interface to return and the stability check to finish. Search Android Settings for **Enhanced HDR brightness**, enable it and adjust the intensity with a known HDR photo or video.

### Check activation

With an authorized ADB connection, run these diagnostics.

```sh
adb shell "su -c 'sh /data/adb/modules/g84_hdr_late/activate.sh --check'"
adb shell "su -c 'tail -n 15 /data/adb/g84-hdr-v2/activation.log'"
```

`HEALTH PASS` means the current display checks passed. A `COMMIT HDR v2.3.0` line records a transaction that completed its stability window. For a video claim, also verify the selected stream and the player’s HDR layer. [Interpreting playback evidence](docs/technical-notes.md#video-and-photos)

### Disable or recover

Disable **Moto G84 Native HDR** in KernelSU and reboot. Rebooting discards the RAM overlay. If the screen prevents access to the Manager, use KernelSU’s rescue procedure or an already authorized root ADB connection. For `blocked` or `pending`, keep the log and restore the stock view before retrying. [Recovery commands](docs/technical-notes.md#recovery)

## Source and reproduction

The build guide includes both library digests, the four-byte change, package generation and the test suite. Reports from other panels, player tests and calibrated measurements are welcome. [Build guide](docs/build.md) · [Report a result](https://github.com/Aero97C/bangkk-HDR-Native/issues/new/choose)

Original project software and documentation use the MIT license. The proprietary library and third-party material depicted in the screenshot belong to their respective owners. [License](LICENSE)
