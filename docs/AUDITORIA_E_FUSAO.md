# Registro da Fusao Final e Conformidade (Equipe 2A - P2 Reconfiguraveis)

**Diretorio oficial compilado e verificado:** `C:\Users\kauan\Documents\p2_reconfiguraveis`  
**Backups preservados sem alteracao:**  
- `C:\Users\kauan\Documents\Faculdade\10ºPeriodo\reconfiguraveis\P2_projeto` (projeto M1-M4 anterior)  
- `C:\Users\kauan\Documents\elevador_2a_quartus18` (arquitetura base enviada pelo Ezequiel)

---

## 1. O que foi aproveitado de cada versao ("Melhor dos Dois Mundos")

### Do projeto do Ezequiel (`elevador_2a_quartus18`):
1. **IP Customizado `ip_lcd.vhd` (Base `0x0003_1100`) + `tb_ip_lcd.vhd`:** Controlador HD44780 8 bits em VHDL puro que atualiza automaticamente as 2 linhas de 16 caracteres do display LCD sem delays bloqueantes no C.
2. **FSM deterministica de 1 ms nao bloqueante (`sw/app/elevador.c` + `elevador.h`):**
   - Implementa exatamente os 9 estados da Secao 6.1 (`IDLE`, `CALCULANDO`, `ACELERANDO`, `MOVENDO`, `DESACELERANDO`, `ABRINDO`, `PORTA_ABERTA`, `FECHANDO`, `ALARME`).
   - Intertravamento rigoroso: `PORTA_LE()` lida a cada 1 ms (`RQ-EL-05`), destravamento `T` somente parado com `A='1'` confirmado (`RQ-EL-04`), recuperacao automatica caso passe do sensor (`overshoot`) e referenciamento caso ligue entre andares (`RQ-EL-03`).
   - Algoritmo **SCAN (variante LOOK)** com atendimento de chamadas no caminho (`atende_no_caminho`, `RQ-EL-13`).
   - Evacuacao de emergencia de fumaca (`RQ-EL-06`): segue ate o pavimento mais proximo no sentido atual (ou libera o atual se parado), descarta chamadas, destrava a porta daquele andar e retorna a `IDLE` apenas quando `F='0'` em todos os andares.
   - Telemetria RS-232 9600 8N1 (`RQ-EL-09`) com pacote exato de 4 bytes da Secao 7 enviado na mudanca de estado ou no maximo a cada 480 ms (< 500 ms).
   - Displays `HEX1..HEX0` em BCD puro (`00..04`, `RQ-EL-07`).
3. **Infraestrutura completa de testes (`sw/teste_pc/` + `tests/`):**
   - 7 testbenches VHDL autoverificaveis no ModelSim (`tb_ip_andar`, `tb_ip_trava`, `tb_ip_porta`, `tb_ip_fumaca`, `tb_ip_motor_pwm`, `tb_ip_botoes`, `tb_ip_lcd`).
   - Simulador de poco no PC com 200 sequencias aleatorias e checagem de invariantes de seguranca em cada tick de 1 ms.

### Da versao anterior / Correcoes da Errata (23/11/2026) integradas na fusao:
1. **Conformidade total com a Errata E2 — `RQ-EL-14` (Rampa de PWM para Equipe 2A):**
   - `elevador.h`: `ACEL_PASSO = 10u`, `ACEL_PERIODO_MS = 105u` ($\ge 100$ ms), `DESACEL_PASSO = 10u`, `DESACEL_PERIODO_MS = 105u`, `PAUSA_HBRIDGE_MS = 500u`, `REPOSICIONA_MS = 500u`, `DUTY_NOMINAL = 50u` (evita ultrapassagem durante desaceleracao gradual) e `DUTY_APROXIMACAO = 30u`.
   - `elevador.c`:
     - Partida e desaceleracao em degraus de no maximo **10 pontos percentuais** (`0 -> 10 -> 20 -> 30 -> 40 -> 50` e `50 -> 40 -> 30 -> 20 -> 10 -> 0`) com intervalo $\ge 105$ ms entre degraus (`ip_motor_pwm.vhd` mantem PWM fisico em 0% abaixo de 20%, garantindo `RQ-EL-12`).
     - Tempo morto obrigatorio de **$\ge 500$ ms** com `duty = 0` e `DIRECAO = 00` antes de partir ou inverter sentido para protecao da ponte H (`RQ-EL-14(c)`).
     - Correcao de fim de curso em `st_em_movimento` e `entra_alarme`: caso o alarme dispare com o elevador desacelerando ou apos cruzar o sensor do Terreo/`4.o andar`, o controlador preserva o destino e reposiciona em sentido oposto em vez de seguir indefinidamente para fora do poco.
   - `main.c`: adicionada funcao nao bloqueante `log_pwm()` para registrar `[PWM] dir=... duty=...%` no terminal JTAG UART (`nios2-terminal`) sempre que `DUTY_CYCLE` ou `DIRECAO` mudam (verificacao exigida pela Errata E2).
2. **Testes da Errata no `sw/teste_pc/test_elevador.c`:**
   - Adicionadas verificacoes em todos os passos de 1 ms para degrau $\le 10$ pp, periodo $\ge 100$ ms e pausa ponte H $\ge 500$ ms, alem da checagem `RQ-EL-12` em cruzeiro (`>= 20%`), aprovando **58/58 verificacoes com 0 falhas** (incluindo 200 sequencias aleatorias).
3. **Compilacao nativa completa no Intel Quartus Prime 18.1 + Nios II EDS + ModelSim 10.5b:**
   - Caminho 100% ASCII (`C:\Users\kauan\Documents\p2_reconfiguraveis`), eliminando erros com acentos/simbolos (`10ºPeriodo`).
   - Hardware `.sof`, `.sopcinfo`, BSP HAL e binarios `.elf` (`hello_m2.elf` e `elevador.elf`) gerados e prontos para gravacao imediata via `gravar_no_kit.bat`.
