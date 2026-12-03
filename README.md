# bangkk HDR Native

Experimental native HDR display enablement for Motorola Moto G84 5G (bangkk).

**Display activator v2.2 — validated on one device.** Tested on crDroid 17 / Android 17 with Motorola Android 15 vendor firmware V1TCS35H.88-16-8 and TM NT37703 panel.

The goal is to enable the Android HDR display pipeline independently of any specific app or video decoder, including the native Enhanced HDR brightness control in Android Settings.

| Feature | Status |
|---|---|
| Android HDR display capability | Confirmed |
| Android Enhanced HDR brightness | Available and enabled; user-adjustable intensity |
| 60 / 90 / 120 Hz | HDR capability reported in all three modes |
| Ultra HDR photos | Previously observed working; further independent validation welcome |
| YouTube / hardware HDR video decoding | Not established; separate research |

Android reports HDR types 1, 2, 3 and 4 (Dolby Vision, HDR10, HLG, HDR10+). These are reported capabilities, not proof of playback, certification or licensing for each format.

## Everyday HDR

The native Android **Enhanced HDR brightness** setting (Portuguese: **Brilho HDR aprimorado**) is available on the tested device. It includes an enable/disable switch, a brightness intensity slider, and an SDR/HDR preview. Android applies the enhancement to compatible HDR images and videos, rather than converting ordinary SDR content to HDR. The availability of this setting does not establish HDR playback in any particular app.

<p align="center">
  <img src="docs/images/hdr-settings.jpg" width="350" alt="Original Moto G84 Settings screenshot: Enhanced HDR brightness enabled with adjustable intensity">
</p>

*Actual Android Settings screenshot from the tested device; notification and navigation bars removed, resized for documentation. The screenshot is not a measurement of physical HDR luminance.*

## Implementation

The v2.2 activator boots with the stock vendor pipeline, waits for boot and user unlock, validates the panel, firmware, file hashes and services, then stages a RAM-backed vendor overlay containing a modified display library and display configuration. It reloads the display stack and checks stability for at least 45 seconds. Failed or interrupted transactions block automatic retries. The persistent native-mode property is kept at the stock value for the next boot.

- [Activator](module/activate.sh)
- [Module service](module/service.sh)
- [Module metadata](module/module.prop)
- [Display configuration](module/payload/display_port_129.xml)
- [Technical notes and recovery](docs/technical-notes.md)
- [Local payload generation and tests](docs/build.md)

## Limitations and safety

This is an experimental source publication, **not a ready-to-install release**. The proprietary Qualcomm/Motorola library is not redistributed. A [local payload-generation tool](docs/build.md) is provided with exact input and output SHA-256 checks; a successful run against a freshly extracted stock library remains to be independently reproduced. Do not install the incomplete source tree or substitute a library from another firmware.

Root access, exact firmware and panel compatibility, a compatible kernel/root environment and a proven recovery path are required. Earlier experimental versions failed; a black screen, framework restart or bootloop remains possible. Back up first. Do not use on untested panels or firmware.

No calibrated luminance, color accuracy, panel lifespan or battery impact measurements have been completed. HDR capability does not turn all SDR content into HDR.

## Community

Contributions are welcome, especially independent panel measurements, compatibility testing, independent verification of the local payload builder and work on 10-bit video decoding. Keep the display layer separate from application-specific playback experiments. Please sanitize diagnostics and never post credentials, device serials or full proprietary firmware binaries.

## License

Original project software and documentation are provided under the [MIT License](LICENSE). Proprietary vendor libraries and third-party material depicted in the screenshot are excluded. Device and product names belong to their respective owners.

## Português

Este projeto habilita a base HDR nativa do Moto G84 (bangkk). A implementação v2.2 foi validada em um aparelho, incluindo a opção nativa **Brilho HDR aprimorado**, com chave de ativação, controle de intensidade e ajuste automático de brilho em conteúdo HDR compatível, além das capacidades HDR nos modos de 60, 90 e 120 Hz. A decodificação de vídeo e o YouTube são etapas independentes. O código e a configuração são publicados sem redistribuir a biblioteca proprietária. Há um [gerador local com verificação SHA-256](docs/build.md), testado com dados sintéticos; a reconstrução com uma cópia original recém-extraída ainda precisa ser reproduzida. Não há pacote pronto para instalação.
