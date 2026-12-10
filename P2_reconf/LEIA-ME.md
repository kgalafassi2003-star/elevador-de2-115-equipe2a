# P2_reconf — Elevador 100% na Placa DE2-115 (Chaves SW + LEDs)

Pasta autocontida criada em `C:\Users\kauan\Documents\p2_reconfiguraveis\P2_reconf`.
Todos os pinos do conector externo `JP5` (`GPIO`) e DB-9 foram substituidos pelas chaves `SW` e pelos LEDs/HEX/LCD da propria placa DE2-115.

## Como rodar em 2 passos

1. Abra **`gravar_no_kit.bat`**.
2. Aperte **`1`** (grava `hw\output_files\elevador_placa.sof`) e depois **`2`** (carrega `sw\app\elevador.elf` e abre o console JTAG UART).

## Mapa das Chaves (`SW` e `KEY[0]`)

- **`SW[4..0]`**: Botoes de chamada (`SW[0]` = Terreo ... `SW[4]` = 4.o andar). Suba para `1` e pode voltar para `0`.
- **`SW[9..5]`**: Sensores de porta aberta (`Pt..P4`, `1` = aberta).
- **`SW[14..10]`**: Sensores de fumaca (`Ft..F4`, `1` = alarme de fumaca).
- **`SW[16]`**: `0` (padrao) = passageiro automatico abre e fecha a porta ao destravar; `1` = porta 100% manual por `SW[9..5]`.
- **`KEY[0]`**: Reset global (retorna cabine virtual ao Terreo `00`).

## Mapa dos LEDs, HEX e LCD

- **`LEDG[0]`**: Motor funcionando (`ENABLE = 1`)
- **`LEDG[1]`**: Motor subindo (`DIR_A`)
- **`LEDG[2]`**: Motor descendo (`DIR_B`)
- **`LEDG[3]`**: Sinal `PWM_OUT` (intensidade acompanha a rampa 20% -> 50%)
- **`LEDG[8..4]`**: Posicao atual da cabine nos andares (`LEDG[4]` = Terreo ... `LEDG[8]` = 4.o andar)
- **`LEDR[4..0]`**: Travas das portas `Tt..T4` (aceso = travada, apagado = porta destravada)
- **`LEDR[9..5]`**: Portas abertas `Pt..P4`
- **`LEDR[14..10]`**: Sensores de fumaca `Ft..F4`
- **`LEDR[15]`**: Motor parado / travado (`not ENABLE`)
- **`LEDR[16]`**: Passageiro automatico ligado (`SW[16]='0'`)
- **`LEDR[17]`**: Alarme global de fumaca
- **`HEX1..HEX0` e `LCD 16x2`**: Andar atual (`00..04`), sentido e chamadas/alertas
