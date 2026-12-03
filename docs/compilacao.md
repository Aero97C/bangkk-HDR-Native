# Como reproduzir o módulo do Moto G84

[Projeto](../README.md) · [English](build.md) · [Resultados no aparelho](notas-tecnicas.md)

## Gerar o mesmo ZIP do GitHub

Em uma cópia da versão que você quer conferir, execute os comandos abaixo. O empacotador usa apenas a biblioteca padrão do Python 3. Os testes também usam um shell Unix e utilitários como `sha256sum`, `dd` e `od`.

```sh
python3 tools/package_module.py --output-dir out
(cd out && sha256sum -c bangkk-hdr-native-2.3.0.zip.sha256)
cmp out/bangkk-hdr-native-2.3.0.zip downloads/bangkk-hdr-native-2.3.0.zip
python3 -m unittest discover -s tests -v
```

Se o `cmp` terminar com código zero, o arquivo gerado é idêntico ao distribuído pelo projeto. Para tornar isso reproduzível, o empacotador fixa a data, a ordem e as permissões das entradas. O Manager encontra os metadados, o instalador, as funções compartilhadas, o serviço de inicialização e o ativador na raiz do ZIP. O sexto arquivo é o XML da tela, em `payload/`. A lista de arquivos é explícita. [Código do empacotador](../tools/package_module.py)

## Recriar a biblioteca a partir do firmware original

Extraia `vendor/lib64/libsdmcore.so` da sua própria imagem ou backup original da Motorola, compilação `V1TCS35H.88-16-8`. Se o HDR já estiver ativo, o caminho `/vendor/lib64/libsdmcore.so` visível no Android pode apontar para a cópia modificada. Use um nome novo para o arquivo de saída.

```sh
python3 tools/build_payload.py /caminho/original/libsdmcore.so /caminho/novo/libsdmcore-hdr.so
```

| Arquivo de referência | SHA-256 |
| --- | --- |
| Biblioteca original, 473.384 bytes | `e7228ea6b5c4eccd56e7fe2102367626a6d81f89c66206a2b7a60bf372865362` |
| Biblioteca HDR em uso, 473.384 bytes | `5ea2295e411454a4cb377e19fb56a88cf74138d71c5711b6f6a8f960ce5fd11f` |
| XML da tela | `caf68bec61887e04761c54878276d124ad9a5b6960e383c521452b8900ac3bfd` |

A diferença ocupa uma instrução AArch64 no deslocamento `0x42c60` do arquivo. Os quatro bytes originais são `e8 53 45 39`. A versão HDR contém `28 00 80 52`. O gerador confere o hash de entrada, a instrução e o hash completo da saída. Ele recusa sobrescrever um arquivo existente. As bibliotecas ficam no equipamento onde foram geradas. [Gerador em Python](../tools/build_payload.py)

## O que acontece no KernelSU

O Manager extrai o ZIP em uma área de preparação. O instalador confere o aparelho, a ROM, o firmware, o painel, o ambiente e o hash do XML. Ele copia a biblioteca visível para um arquivo temporário. Se a cópia for original, aplica a alteração e verifica o resultado. Se um módulo anterior já expuser a cópia HDR exata, pode reutilizá-la. A saída só recebe o nome definitivo quando o hash corresponde ao esperado. O serviço repete as verificações antes de ativar o HDR após o desbloqueio. [Instalador](../module/customize.sh) · [Verificações](../module/common.sh)

## Ensaio no aparelho de referência, 3 de dezembro de 2026

1. A biblioteca original foi lida diretamente do sistema ext4 que fica sob a sobreposição de `/vendor`. O display continuou ativo durante a leitura.
2. A comparação com a biblioteca carregada encontrou exatamente os quatro bytes acima. As duas cópias tinham o mesmo tamanho.
3. O gerador em Python recebeu o arquivo original e produziu o SHA-256 da biblioteca em uso.
4. O ZIP foi extraído em um diretório temporário em RAM no próprio G84. O instalador rodou com o BusyBox do KernelSU usando a cópia HDR visível. A rotina de reconstrução também recebeu a biblioteca original. As duas saídas bateram byte por byte com a biblioteca em uso.
5. O ativador do ZIP retornou `HEALTH PASS` ao conferir a tela já ativa. O ciclo completo de instalação da v2.3.0 pelo Manager seguido de reinício continua pendente.

Os testes automatizados cobrem os dois tipos de entrada, hashes incorretos, instrução inesperada, preservação da saída, restrições de compatibilidade, início de transação e reprodução do ZIP distribuído. [Testes](../tests)
