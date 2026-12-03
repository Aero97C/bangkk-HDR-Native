# Resultados no G84 e recuperação

[Projeto](../README.md) · [English](technical-notes.md) · [Compilação e hashes](compilacao.md)

## Aparelho de referência

Moto G84 5G (`bangkk`), painel `tm_nt37703_U8_1080x2400_655_dsc_vdo`, resolução de 1080 × 2400, crDroid 13.1, build `v13.1-20261108`, sobre Android 17 (API 37), KernelSU com `resetprop`, tmpfs e OverlayFS. A identificação completa do firmware do fornecedor é `motorola/bangkk_g/bangkk:15/V1TCS35H.88-16-8/2762f-8b2b3d:user/release-keys`.

Para comparar outro G84, estas consultas ADB funcionam antes de instalar o módulo. No aparelho de referência retornaram `13.1`, `v13.1-20261108` e `17.0`, nessa ordem. O último valor é a propriedade conferida pelo instalador v2.3.0. [Build oficial do crDroid](https://crdroid.net/bangkk/13)

```sh
adb shell getprop ro.crdroid.build.version
adb shell getprop ro.crdroid.display.version
adb shell getprop ro.crdroid.version
```

## Sinais do Android e da tela

| Origem | Resultado em 2 e 3 de dezembro de 2026 |
| --- | --- |
| Informações base da tela | `[1, 2, 3, 4]` em 60, 90 e 120 Hz. Na API do Android, os números correspondem a Dolby Vision, HDR10, HLG e HDR10+. |
| Informações sobrescritas pelo framework | `mOverrideDisplayInfo` informou `[2, 3, 4]`. |
| Compositor físico (HWC) | `wideColorGamut=true hdr10plus=true hdr10=true hlg=true dv=false`. Reprodução em Dolby Vision continua sem confirmação. |
| Configuração em uso | Recurso `widecg-highdr`, arquivo `/vendor/etc/displayconfig/display_port_129.xml` carregado e mapa de brilho HDR presente. |
| Ajuste nativo | **Brilho HDR aprimorado** aparece com chave, intensidade e prévia SDR/HDR. |
| Conversão | `HDR_CONVERSION_SYSTEM` com saída preferencial `HDR_TYPE_INVALID`. Esse campo registra a seleção de saída pelo sistema. A intensidade tem controle próprio nas Configurações. |
| Luminância | O sistema informou máxima de 500, máxima média de 250,005 e mínima de 0,01 cd/m². O XML configura relação HDR/SDR de até 4,0. Um ajuste do framework registrou 3,711561. |

Os números de luminância e relação vieram do software. Pico físico, precisão de cores, consumo e desgaste do painel ainda precisam de medição. A captura do projeto mostra o ajuste real do Android com as barras de status e navegação recortadas. [Captura original do teste](images/hdr-settings.jpg) · [Constantes HDR no Android](https://developer.android.com/reference/android/view/Display.HdrCapabilities)

## Vídeo e fotos

No Chrome, o player web do YouTube reproduziu *Costa Rica em HDR* em **480p60 HDR**, com VP9 de 10 bits, primárias BT.2020 e transferência PQ. O Android detectou uma camada HDR e informou relação HDR/SDR de aproximadamente 4. Foram descartados 38 de 7.750 quadros (0,49%). A opção 1080p60 HDR apareceu. Ainda faltam uma reprodução sustentada nessa resolução e a verificação de uso de decodificação por hardware na sessão em 480p.

No Morphe, o player recebeu representações HDR inclusive em 480p e selecionou a faixa 303 SDR. Entrar em tela cheia manteve a seleção. O aplicativo oficial do YouTube segue sem um teste próprio documentado. Em fotos Ultra HDR, o proprietário observou o efeito em imagens compatíveis.

Para reproduzir o teste de vídeo, registre o cliente e sua versão, o vídeo, a qualidade selecionada, o codec e a profundidade de bits. Anote também as primárias, a transferência, a camada de saída e a contagem de quadros descartados e totais. Isso permite comparar o que o servidor ofereceu com o que o player realmente exibiu. [Vídeo HDR no Android](https://developer.android.com/media/grow/hdr-playback) · [Indicadores de HDR no YouTube](https://support.google.com/youtube/answer/7126552)

## Como a ativação funciona

1. O serviço espera o Android terminar de iniciar e o usuário desbloquear o aparelho. Confere o alvo, a montagem original de `/vendor`, os hashes e os serviços gráficos.
2. Prepara a biblioteca e o XML em RAM, valida permissões, proprietários, hashes e a árvore de arquivos antes de montar a sobreposição. A partição de fornecedor permanece íntegra.
3. Grava o valor original persistente de modo nativo (`1`), ajusta as propriedades em execução e reinicia compositor, SurfaceFlinger e Zygote. Confere os diagnósticos e exige pelo menos 45 segundos de estabilidade dos processos.
4. Ao concluir, o valor ativo de modo nativo é `0` e o persistente lido de volta é `1`. Uma falha após recarregar o display deixa a sobreposição em RAM até o próximo reinício e bloqueia novas tentativas automáticas.

O log da v2.2 contém sete transações concluídas entre 29/11 e 2/12. A última foi às 22h14 de 2/12, horário de São Paulo, depois da correção que passou a consultar os diagnósticos extensos em arquivos temporários privados. Na v2.3.0, os testes abrangeram a preparação da biblioteca e o diagnóstico da tela já ativa. [Ensaio da v2.3.0](compilacao.md)

O comando `--check` avalia o HDR ativo. O `--preflight` verifica se uma nova ativação poderá começar e requer o aparelho desbloqueado, com a visão original de `/vendor`. Executar o ativador sem opção inicia o procedimento. [Código do ativador](../module/activate.sh)

## Recuperação

| Sintoma | Ação |
| --- | --- |
| Instalador recusou painel, ROM, firmware ou biblioteca | Compare a identificação e o hash completos com o guia. Se usava `g84_hdr_unlock`, desative o módulo antigo e reinicie. |
| A interface voltou, mas `--check` falhou | Preserve as últimas linhas de `activation.log`, desative `g84_hdr_late` no KernelSU e reinicie. |
| Tela preta persistente | Use um ADB com root já autorizado ou o modo seguro do KernelSU para desativar o módulo. Reinicie para descartar a sobreposição. Desmontar `/vendor` enquanto o display o utiliza pode comprometer o sistema em execução. |
| Estado `blocked` ou `pending` | Recupere a inicialização original e preserve o log antes de preparar outra tentativa. |

Se o ADB já estiver autorizado, estes comandos desativam o módulo e reiniciam o aparelho.

```sh
adb shell "su -c 'touch /data/adb/modules/g84_hdr_late/disable'"
adb reboot
```

Após o reinício, confira se o hash corresponde ao original e se a propriedade persistente vale `1`.

```sh
adb shell sha256sum /vendor/lib64/libsdmcore.so
adb shell "su -c '/data/adb/ksu/bin/resetprop -P persist.sys.sf.native_mode'"
```

O módulo pode então ser removido no Manager. Para tentar novamente depois de resolver a causa de uma falha, mantenha-o desativado, confira o hash original **completo** e arquive o estado anterior em um shell root. O arquivo `activation.log` permanece disponível para diagnóstico.

```sh
adb shell
su
cd /data/adb/g84-hdr-v2
mv state "state.before-retry.$(date +%s)"
exit
exit
```

Reinstale a versão compatível e habilite-a no Manager para o próximo teste. Ao abrir um relato, inclua somente o trecho de log relevante, sem identificadores pessoais. [Guia de recuperação do KernelSU](https://kernelsu.org/guide/rescue-from-bootloop.html) · [Hashes de referência](compilacao.md)
