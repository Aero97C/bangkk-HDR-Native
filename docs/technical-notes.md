# Technical notes — v2.2

## Tested configuration
- Motorola Moto G84 5G, device codename bangkk
- Panel: tm_nt37703_U8_1080x2400_655_dsc_vdo
- crDroid 17 / Android 17
- Vendor fingerprint: motorola/bangkk_g/bangkk:15/V1TCS35H.88-16-8/2762f-8b2b3d:user/release-keys
- KernelSU environment with resetprop and OverlayFS

## Payload integrity

| File | SHA-256 |
|---|---|
| Stock libsdmcore.so | e7228ea6b5c4eccd56e7fe2102367626a6d81f89c66206a2b7a60bf372865362 |
| Modified libsdmcore.so | 5ea2295e411454a4cb377e19fb56a88cf74138d71c5711b6f6a8f960ce5fd11f |
| display_port_129.xml | caf68bec61887e04761c54878276d124ad9a5b6960e383c521452b8900ac3bfd |

The modified library is not included. The activator refuses mismatched hashes. A [hash-gated local reconstruction tool](build.md) is published and has passed synthetic tests. A successful run using a freshly extracted genuine stock library remains pending; the installed modified library hash has been verified.

## Sanitized live validation (2026-12-02)

Read-only Android diagnostics reported:

- HDR_CONVERSION_SYSTEM; preferred output type HDR_TYPE_INVALID (system-managed output selection). This is a separate framework diagnostic, not the Enhanced HDR brightness setting and not evidence of SDR-to-HDR conversion.
- Supported HDR types [1, 2, 3, 4] at 60, 90 and 120 Hz.
- Display resolution 1080 x 2400.
- Reported maximum luminance 500, maximum average luminance 250.005, minimum luminance 0.01; these are software-reported values, not physical measurements.
- Configured maximum HDR/SDR ratio 4.0; one framework override reported 3.711561. This is not a measured optical ratio.
- The activation log contains six successful v2.2 transactions between November 29 and December 2, each ending with the stability and next-boot stock-safe checks.
- Earlier versions failed, including a busy vendor overlay during attempted live rollback. This informed the deferred recovery design.

### Native Enhanced HDR brightness setting

An owner-provided screenshot of Android Settings shows **Brilho HDR aprimorado** (Enhanced HDR brightness) enabled, with the intensity slider at its maximum position and an SDR/HDR comparison preview. The UI explicitly states that this setting only affects images and videos that support HDR. This is the everyday HDR feature referred to in the project: adjustable, system-managed brightness for compatible HDR content, not automatic conversion of SDR to HDR. The screenshot establishes the presence and state of the control, not calibrated physical luminance or video decoder compatibility.

The owner previously observed Ultra HDR photo functionality. Independent image-based and calibrated testing is still welcome. The YouTube experiment identified an HDR representation at 480p, but the recorded player selection was SDR. End-to-end HDR video playback remains unverified.

The original screenshot is available [here](images/hdr-settings.jpg), cropped to remove the notification and navigation bars and resized, without generative editing.

### Health-check correction (2026-12-02)

The original v2.2 check could fail when a diagnostic dump exceeded the Android per-argument size limit. The current revision stores large SurfaceFlinger and display diagnostics in a private temporary directory, verifies command status and searches the files directly. The corrected check returned HEALTH PASS on the running Moto G84 and was installed without restarting display services. Activation and rollback logic are unchanged. Full post-reboot regression testing of this correction is still pending.

## Recovery design

The original module waits until boot and unlock, uses a temporary RAM-backed overlay instead of writing the vendor partition, and preserves the stock persistent native-mode setting for the next boot. A pending or blocked transaction disables subsequent automatic activation.

If testing a complete matching module, have an independently verified recovery method available before enabling it. Disable the g84_hdr_late module through the root manager or its supported recovery mechanism, then reboot. Do not try to unmount the live vendor overlay after the display services have reloaded. The original experimental g84_hdr_unlock module must remain disabled. The codec experiment is not required and is not part of this repository.

A successful health check is not a guarantee against bootloops, panel damage or incompatibilities on other firmware. Do not install the published source tree as-is.

## Reproduction evidence

On a compatible test device, use read-only diagnostics such as:

```sh
adb shell dumpsys display
adb shell dumpsys SurfaceFlinger
adb shell am get-config
```

Look for HDR capability reporting, HDR conversion mode, the loaded display configuration, widecg-highdr, and HWC HDR10/HLG support. Compare against the stock configuration. For video playback, additionally verify actual codec, bit depth, transfer function, color primaries and dropped frames. Remove personal identifiers from logs before sharing.
