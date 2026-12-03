# Display and playback evidence

[Português](notas-tecnicas.md) · [Project](../README.en.md) · [Build and hashes](build.md)

## Reference device

| Component | Value |
| --- | --- |
| Device | Motorola Moto G84 5G, `bangkk`, 1080 × 2400 |
| Panel | `tm_nt37703_U8_1080x2400_655_dsc_vdo` |
| Framework | crDroid 13.1, build `v13.1-20261108`, Android 17 (API 37) |
| Vendor fingerprint | `motorola/bangkk_g/bangkk:15/V1TCS35H.88-16-8/2762f-8b2b3d:user/release-keys` |
| Module runtime | KernelSU, `resetprop`, tmpfs and OverlayFS |

These ADB queries work before installation. The reference G84 returned `13.1`, `v13.1-20261108` and `17.0`, respectively. The v2.3.0 installer checks the last property. [Official crDroid build](https://crdroid.net/bangkk/13)

```sh
adb shell getprop ro.crdroid.build.version
adb shell getprop ro.crdroid.display.version
adb shell getprop ro.crdroid.version
```

## What the display reported

Read-only Android diagnostics collected on December 2–3, 2026 gave the following results.

| Layer | Observation | Interpretation |
| --- | --- | --- |
| Android display device and base display info | `supportedHdrTypes=[1, 2, 3, 4]` at 60, 90 and 120 Hz | Android’s constants map to Dolby Vision, HDR10, HLG and HDR10+. |
| Framework override | `mOverrideDisplayInfo` exposed `[2, 3, 4]` | The reported type list varies by framework view. |
| Hardware composer | `wideColorGamut=true hdr10plus=true hdr10=true hlg=true dv=false` | The composer reports HDR10, HLG and HDR10+. Dolby Vision playback has no supporting result here. |
| Active configuration | `widecg-highdr`, vendor `display_port_129.xml`, HDR brightness map loaded | The framework loaded the HDR display configuration. |
| Native brightness UI | Switch, intensity slider and SDR/HDR preview in Settings | The user can adjust the enhancement for compatible content. |
| Conversion mode | `HDR_CONVERSION_SYSTEM`, preferred output type `HDR_TYPE_INVALID` | The system selected the output mode. The enhanced-brightness setting has its own control. |
| Luminance and ratio | Android reported maximum 500, maximum average 250.005 and minimum 0.01 cd/m². The XML configures an HDR/SDR ratio up to 4.0. One framework override was 3.711561. | All values come from software. Optical peak brightness, color accuracy, battery impact and panel aging have not been measured. |

The original Settings capture was cropped to remove the status and navigation bars and resized for the README. [Device screenshot](images/hdr-settings.jpg) · [Android HDR constants](https://developer.android.com/reference/android/view/Display.HdrCapabilities)

## Video and photos

| Test from December 2, 2026 | What was observed |
| --- | --- |
| YouTube web player in Chrome, “Costa Rica in HDR” | Sustained 480p60 HDR, 10-bit VP9, BT.2020 primaries and PQ transfer. Android reported an HDR layer and an HDR/SDR ratio of about 4. The player dropped 38 of 7,750 frames (0.49%). 1080p60 HDR appeared in the quality list without a sustained run at that setting. |
| YouTube/Morphe app, including fullscreen | The player received HDR representations down to 480p and selected stream 303 in SDR. The official, unmodified Android app has no separate confirmed result in this record. |
| Ultra HDR photos | Owner-observed on compatible images. A controlled stock/modified comparison and independent reproduction remain open. |

To reproduce a video result, record the client and version, the exact video and selected quality, the active codec and bit depth, transfer function, primaries, presence of an HDR output layer, duration or frame count and drops. Each observation answers a different question. A quality menu shows the offered streams. Playback statistics and the compositor indicate what played and how Android treated the output. Whether a vendor hardware decoder accelerated the Chrome run remains unverified. [Android HDR playback](https://developer.android.com/media/grow/hdr-playback) · [YouTube HDR quality indicators](https://support.google.com/youtube/answer/7126552)

## Activation and validation history

1. KernelSU starts the service at boot. It waits for boot completion and the first unlock. Preflight checks the original vendor view, exact device, payload hashes and running services before touching display state.
2. The activator stages the library and XML in tmpfs. It checks permissions, ownership, contents and the merged vendor view, then overlays `/vendor` in RAM. The vendor partition stays intact.
3. It saves the stock persistent native-mode value (`1`), sets the runtime HDR properties and restarts the composer, SurfaceFlinger and Zygote. It checks both framework and compositor diagnostics and requires at least 45 seconds of stable service PIDs.
4. At commit, the active boot keeps native mode `0` and the persistent value reads back as `1`. A failed or interrupted transaction blocks automatic retries. Once display reload starts, rollback is deferred to reboot.

| Version and date | Evidence |
| --- | --- |
| v2.2, Nov 29–Dec 2 | Seven logged commits on the reference device. The last occurred Dec 2 at 22:14 São Paulo time, after the health-check correction. The corrected check reads large diagnostics from private temporary files to avoid the Android argument-size limit. |
| v2.3.0, Dec 3 | The local Python and KernelSU shell builders reproduced the live library from the original vendor file. The packaged installer hook ran in temporary RAM on the G84, and the packaged `--check` returned `HEALTH PASS` against the live configuration. |
| Pending for v2.3.0 | End-to-end installation through the Manager followed by activation after a reboot. Other handsets and panel revisions also need independent testing. |

For the active system, run `activate.sh --check` as documented in the README. The separate `--preflight` checks prerequisites for a new transaction and expects the **stock** vendor view and an unlocked phone. It will fail on an already active overlay. Running the script without an option starts activation. [Activator source](../module/activate.sh)

## Recovery

| Symptom | Action |
| --- | --- |
| Installer rejects target, library, XML or legacy module | Read the installer message. Compare the panel, ROM and vendor build with the reference table. If the legacy activator is present, disable it and reboot. The hashes in the build guide identify the two accepted library inputs. |
| UI returns but the health check fails | Save the last activation-log lines. Disable `g84_hdr_late` in KernelSU and reboot to discard the overlay. |
| Screen stays black | Use an already authorized root ADB connection to disable the module, or enter KernelSU safe mode to disable modules. Reboot with the HDR module disabled. Leave a live vendor overlay in place until reboot. |
| Log or installer reports `blocked` or `pending` | The transaction requires manual review. First recover a stock boot with the module disabled. Preserve the log before attempting another installation. |

With an already authorized root ADB connection, run these commands to disable the module and reboot.

```sh
adb shell "su -c 'touch /data/adb/modules/g84_hdr_late/disable'"
adb reboot
```

After reboot, run both checks to confirm the stock library and the persistent native-mode value.

```sh
adb shell sha256sum /vendor/lib64/libsdmcore.so
adb shell "su -c '/data/adb/ksu/bin/resetprop -P persist.sys.sf.native_mode'"
```

The reference stock SHA-256 begins with `e7228ea6` (full value in the build guide), and the reference persistent value is `1`. At this point the module can be uninstalled in the Manager. If the cause of a failed transaction has been resolved and you intend to retest, keep the module disabled, verify the **full** stock digest, then archive the previous state in a root shell. The activation log is a separate file and stays available.

```sh
adb shell
su
cd /data/adb/g84-hdr-v2
mv state "state.before-retry.$(date +%s)"
exit
exit
```

Reinstall the matching module in the Manager and enable it for the next test. Keep the older `g84_hdr_unlock` disabled. Share only short, redacted log excerpts with the ROM, panel, build and test result. [KernelSU rescue guide](https://kernelsu.org/guide/rescue-from-bootloop.html)
