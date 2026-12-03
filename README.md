# HDR nativo no Moto G84 5G

[English](README.en.md) · [Baixar o módulo 2.3.0](https://github.com/Aero97C/bangkk-HDR-Native/releases/download/v2.3.0/bangkk-hdr-native-2.3.0.zip) · [SHA-256](https://github.com/Aero97C/bangkk-HDR-Native/releases/download/v2.3.0/bangkk-hdr-native-2.3.0.zip.sha256) · [Notas da versão](https://github.com/Aero97C/bangkk-HDR-Native/releases/tag/v2.3.0)

No Motorola Moto G84 5G (`bangkk`), este módulo KernelSU habilita **Brilho HDR aprimorado** no crDroid 13.1 com Android 17. Dá para ligar o recurso, ajustar sua intensidade e deixar o Android aplicá-lo quando uma foto ou um vídeo compatível aparece na tela. O projeto habilita a base de exibição do sistema. Um dos testes também reproduziu **YouTube em 480p60 HDR pelo Chrome**.

**Tem outro Moto G84?** Estamos procurando uma confirmação em outro aparelho. Você pode contribuir só conferindo se o ajuste aparece na sua ROM e informando a build e o painel. [Participar do teste da comunidade](https://github.com/Aero97C/bangkk-HDR-Native/issues/1)

<p align="center"><img src="docs/images/hdr-settings.jpg" width="285" alt="Tela do G84 com Brilho HDR aprimorado ligado, prévia SDR e HDR e controle de intensidade"></p>

*Captura do aparelho de teste. A prévia ilustra o controle do Android. O brilho físico do painel precisa ser medido com instrumento.*

## O que funcionou

| No G84 de referência | Resultado observado |
| --- | --- |
| Android e tela | O sistema publicou capacidades HDR em 60, 90 e 120 Hz. A opção de brilho aprimorado ficou disponível e ajustável. |
| YouTube no Chrome | O vídeo «Costa Rica em HDR» rodou em **480p60**, VP9 de 10 bits, BT.2020/PQ. O Android detectou a camada HDR. Foram 38 quadros descartados em 7.750 (0,49%). 1080p60 HDR apareceu entre as opções e continua sem teste sustentado. |
| YouTube no Morphe | O player recebeu faixas HDR até em 480p e selecionou a faixa 303 SDR, inclusive em tela cheia. O aplicativo oficial do YouTube continua sem validação separada. |
| Fotos Ultra HDR | O proprietário observou o efeito em fotos compatíveis. A reprodução por outra pessoa e as medições de luminância continuam em aberto. |

O compositor declarou HDR10, HLG e HDR10+ e informou `dv=false`. A lista base do Android também inclui Dolby Vision. O projeto não reivindica reprodução ou certificação Dolby Vision. [Registro técnico dos testes](docs/notas-tecnicas.md)

## Compatibilidade da versão 2.3.0

| Requisito | Ambiente do aparelho testado |
| --- | --- |
| Aparelho e painel | Motorola Moto G84 5G, `bangkk`, painel `tm_nt37703_U8_1080x2400_655_dsc_vdo` |
| Android | crDroid 13.1, build `v13.1-20261108`, Android 17 (API 37) |
| Firmware de fornecedor | Motorola Android 15, compilação `V1TCS35H.88-16-8`. O instalador confere a identificação completa e a biblioteca por SHA-256. |
| Ambiente | KernelSU com `resetprop` e kernel com OverlayFS. Se usou o antigo `g84_hdr_unlock`, desative-o e reinicie antes de instalar. |

A v2.3.0 verifica a propriedade `ro.crdroid.version=17.0`. A versão pública da ROM aparece em `ro.crdroid.build.version=13.1`. Por isso o instalador da v2.3.0 exibe “17.0”. [Build oficial do G84](https://crdroid.net/bangkk/13)

Há um único aparelho de referência. A v2.2 registrou sete ativações completas nele. Em 3/12/2026, o instalador da **v2.3.0** preparou a biblioteca em um diretório temporário no mesmo G84 e a nova verificação de saúde retornou `HEALTH PASS`. O primeiro ciclo completo de instalação e reinício da **v2.3.0** ainda está pendente.

## Instalar

1. Confira a tabela acima e tenha um meio de recuperar o aparelho com o módulo desativado. Após o primeiro desbloqueio, o ativador reinicia os serviços gráficos e o framework. A tela pode apagar e os apps abertos podem fechar. [Recuperação pelo KernelSU](https://kernelsu.org/guide/rescue-from-bootloop.html)
2. Baixe **bangkk-hdr-native-2.3.0.zip** pelo link no topo. Esse é o arquivo para o KernelSU. Se quiser conferir a integridade, baixe também o SHA-256 e rode `sha256sum -c bangkk-hdr-native-2.3.0.zip.sha256` na pasta dos dois arquivos.
3. No **KernelSU Manager**, abra **Módulos → Instalar de arquivo**, selecione o ZIP e aguarde a confirmação. A biblioteca é preparada localmente a partir da cópia do próprio aparelho. O ZIP público contém somente scripts, metadados e o XML da tela.
4. Reinicie e faça o primeiro desbloqueio. Aguarde o retorno da interface e a verificação de estabilidade. Nas Configurações, procure **Brilho HDR aprimorado**, ative a chave e ajuste a intensidade com uma foto ou um vídeo HDR.

### Conferir o resultado

Com ADB já autorizado, os comandos abaixo consultam o estado atual do módulo.

```sh
adb shell "su -c 'sh /data/adb/modules/g84_hdr_late/activate.sh --check'"
adb shell "su -c 'tail -n 15 /data/adb/g84-hdr-v2/activation.log'"
```

`HEALTH PASS` confirma os testes do display nesta inicialização. A linha `COMMIT HDR v2.3.0` registra que a transação concluiu e passou pela janela de estabilidade. Para vídeo, confira também a faixa em reprodução e a camada HDR do player. [Como interpretar os sinais](docs/notas-tecnicas.md#vídeo-e-fotos)

### Desativar ou recuperar

Desative **Moto G84 Native HDR** no KernelSU e reinicie. A sobreposição em RAM desaparece no reinício. Se a tela impedir o uso do Manager, entre pelo modo de recuperação do KernelSU ou use o ADB com root já autorizado. Se encontrar `blocked` ou `pending`, preserve o log e volte ao estado original antes de tentar novamente. [Comandos de recuperação](docs/notas-tecnicas.md#recuperação)

## Código e reprodução

O guia inclui os dois hashes da biblioteca, a alteração de quatro bytes, a montagem do ZIP e os testes para quem quiser reproduzir o resultado. Relatos de outro painel, testes do player e medições com colorímetro são bem-vindos. [Guia de compilação](docs/compilacao.md) · [Relatar um resultado](https://github.com/Aero97C/bangkk-HDR-Native/issues/new/choose)

O código e a documentação originais usam a licença MIT. A biblioteca proprietária e o material de terceiros na captura pertencem aos respectivos titulares. [Licença](LICENSE)
