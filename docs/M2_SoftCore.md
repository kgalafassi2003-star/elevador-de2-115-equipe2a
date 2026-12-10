# Marco M2 — SoftCore

**Projeto:** Controlador de Elevador com Nios II no DE2-115 — SR OPT028, UTFPR 2026-2
**Equipe 2A — Variante 2A:** Motor DC/PWM + 1 botão por andar
**Integrantes:** Kauan Alexsandro Galafassi (Dev HW) · Ezequiel de Carvalho Luz (Dev SW)
**Data-limite do marco (Espec., cap. 9):** 17/11/2026 23h59

---

## 1. Entregas obrigatórias do M2 e onde estão

| # | Entrega obrigatória (Espec. cap. 9) | Como foi atendida | Arquivos / evidência |
|---|---|---|---|
| 1 | Todos os IPs VHDL completos e compilando | 6 IPs Avalon-MM + 5 blocos de apoio; compilam e elaboram sem erros; 6 testbenches autoverificáveis passando | `hw/quartus/ip/elevador_2a/*.vhd`, `tests/tb/*.vhd` |
| 2 | Projeto Platform Designer com Nios II + ao menos 2 IPs integrados | Nios II/e + RAM + JTAG UART + RS-232 + timer + sysid + PIO **+ os 6 IPs** (supera o mínimo de 2) | `hw/quartus/soc_system.tcl`, `hw/quartus/ip/elevador_2a/*_hw.tcl` |
| 3 | BSP gerado | BSP HAL a partir do `soc_system.sopcinfo` (Eclipse ou script) | `sw/criar_bsp_app.sh` → `sw/bsp/` |
| 4 | Programa Hello World rodando no Nios II via JTAG | Hello World + autoteste MMIO de leitura/escrita dos IPs pelo JTAG UART | `sw/app/hello_m2.c`, `sw/app/ips_regs.h` |
| 5 | Stand-up de progresso postado no Moodle | Texto pronto | `docs/standup_M2.md` |

---

## 2. Estrutura do repositório

```
hw/quartus/
  ip/elevador_2a/        IPs VHDL + componentes Platform Designer (_hw.tcl)
    ip_andar.vhd   ip_trava.vhd   ip_porta.vhd
    ip_fumaca.vhd  ip_motor_pwm.vhd  ip_botoes.vhd
    sync_2ff.vhd  debounce.vhd  pending_latch.vhd  pwm.vhd  bcd7seg.vhd
    ip_*_hw.tcl
  soc_system.tcl         monta o SoC (qsys-script) -> soc_system.qsys
  Elevador_top.vhd       top-level: soc_system + GPIO + HEX + LEDs
  pinos_de2_115.tcl      atribuição de pinos
  elevador.sdc           restrições de tempo
  criar_projeto.tcl      cria o projeto Quartus elevador_de2_115
  build_hw.sh            fluxo completo por linha de comando
sw/
  app/hello_m2.c         Hello World + autoteste dos IPs (M2)
  app/ips_regs.h         mapa de registradores MMIO
  stub_pc/               stubs dos IPs para compilar/testar o firmware no PC
  criar_bsp_app.sh       gera BSP + Makefile, compila e descarrega
tests/
  tb/tb_ip_*.vhd         testbenches autoverificáveis (1 por IP)
  sim.do                 script ModelSim (compila, simula, abre o Wave)
  run_ghdl.sh            regressão opcional com GHDL
docs/
  M2_SoftCore.md         este documento
  standup_M2.md          stand-up para o Moodle
```

---

## 3. IPs VHDL (Dev HW)

Todos seguem a interface mínima obrigatória da Seção 5 da especificação:
`clk` (50 MHz), `reset_n`, `address[1:0]`, `read`, `write`, `chipselect`,
`readdata[31:0]`, `writedata[31:0]`. Endereçamento por **palavra** (offset 0x04 →
`address = "01"`), **readLatency = 0** (leitura combinacional a partir de
registradores ou de entradas já sincronizadas), 4 palavras (16 bytes) por IP.

| IP | Offset | Registrador | Acesso | Conduit (sinais externos) |
|---|---|---|---|---|
| `ip_andar` | 0x00 | STATUS [4:0] At..A4 | R | `sensores_andar[4:0]` (in) |
| `ip_trava` | 0x00 | CTRL [4:0] Tt..T4, '1' = travada | R/W | `travas[4:0]` (out) |
| `ip_porta` | 0x00 | STATUS [4:0] Pt..P4, '1' = aberta | R | `sensores_porta[4:0]` (in) |
| `ip_fumaca` | 0x00 / 0x04 | STATUS [4:0] / ALARME [0] = OR | R / R | `sensores_fumaca[4:0]` (in), `alarme` (out) |
| `ip_motor_pwm` | 0x00 / 0x04 / 0x08 | DUTY_CYCLE [6:0] / DIRECAO [1:0] / FREQUENCIA [15:0] | R/W | `pwm_out`, `dir_a`, `dir_b`, `enable` (out) |
| `ip_botoes` | 0x00 | CHAMADAS [4:0] | R/W1C | `botoes[4:0]` (in) |

### Decisões de projeto

- **Sincronização das entradas.** Todo sinal vindo do GPIO passa por `sync_2ff`
  (2 flip-flops) antes de chegar ao barramento, reduzindo o risco de metaestabilidade.
- **`ip_trava` reseta travado (`0x1F`).** Depois de um reset a posição do elevador é
  desconhecida; travar todas as portas é o estado seguro. O firmware libera
  (T = '0') apenas com o elevador parado e A = '1' (RQ-EL-04).
- **`ip_motor_pwm`:**
  - duty < 20 % com o motor em movimento é tratado como 0 % (RQ-EL-12). Com DIRECAO = 00 o PWM fica desligado.
  - Escrita de duty > 100 é saturada em 100.
  - O código de DIRECAO 11 (inválido) é tratado como parado: `dir_a` e `dir_b` nunca ficam em '1' ao mesmo tempo, o que protege a ponte H.
  - FREQUENCIA (reset = 1000 Hz) é **programável**, sem divisor em hardware. O `pwm.vhd` usa um acumulador de fase que gera um *tick* a 100 × f_PWM; um contador de 0 a 99 é comparado com o duty. Escrever 0 equivale a 1000 Hz.
  - Por usar *clock enable*, o PWM não cria um novo domínio de clock (Aulas 01/04).
- **`ip_botoes`:** cadeia `sync_2ff` → `debounce` → detector de borda → `pending_latch`.
  - O `debounce` é a máquina temporizada de 4 estados da Apostila Aula 04 (Tabela 2), com T = 10 ms × 50 MHz = 500 000 ciclos (19 bits).
  - A chamada fica memorizada até o Nios escrever '1' no bit (W1C).
  - Se a escrita W1C coincidir com um novo pressionamento, o **set tem prioridade**: nenhuma chamada se perde.
  - O generic `ATIVO_BAIXO` permite usar botões com pull-up.
- **readLatency = 0** foi mantida conforme o guia da equipe. A Apostila Aula 08 (Código 1)
  mostra a alternativa com leitura registrada (latência 1). Os IPs não têm efeito
  colateral na leitura, então qualquer das duas funciona.

---

## 4. Verificação (RQ-EL-11)

Cada IP tem um testbench autoverificável em `tests/tb/`. Os testbenches usam
procedimentos `avalon_read`/`avalon_write` e verificam com `assert`. Ao final
imprimem `SUCESSO` ou `FALHOU com N erro(s)`.

| Testbench | O que verifica |
|---|---|
| `tb_ip_andar` | STATUS para cada andar; múltiplos bits; atraso de 2 FF; escrita ignorada (RO); endereço inválido; leitura sem chipselect |
| `tb_ip_trava` | reset = 0x1F; R/W de cada bit; saída `travas`; bits [31:5] descartados; endereço inválido; escrita sem chipselect; reset assíncrono |
| `tb_ip_porta` | STATUS para cada porta; todas abertas; atraso de sincronização; escrita ignorada; endereços inválidos |
| `tb_ip_fumaca` | STATUS e ALARME para cada sensor; múltiplos sensores; retorno a 0; conduit `alarme`; escrita ignorada |
| `tb_ip_motor_pwm` | valores de reset; R/W e saturação; ponte H para 00/01/10/11; duty **medido** em 0, 20, 50, 80 e 100 %; corte < 20 %; período medido a 10 kHz e 1 kHz |
| `tb_ip_botoes` | repique não gera chamada; chamada memorizada; W1C seletivo; botão mantido não regera; múltiplas chamadas; set > clr; `ATIVO_BAIXO` |

**Resultado da regressão (GHDL 4.1, VHDL-93):** os 6 testbenches passaram. Medições
do `tb_ip_motor_pwm`:

- duty: 0,0 % (15 %), 19,9 % (20 %), 50,0 %, 80,0 %, 100,0 % e 30,0 % (a 1 kHz);
- período: 5000 ciclos a 10 kHz (100 µs) e 50 000 ciclos a 1 kHz (1 ms).

**Como rodar no ModelSim-Altera 10.5b** (evidência oficial):

```
cd <repo>/tests
do sim.do tb_ip_motor_pwm      # ou tb_ip_andar, tb_ip_trava, tb_ip_porta, tb_ip_fumaca, tb_ip_botoes
```

O script compila tudo, abre o Wave com os sinais Avalon e do DUT e executa `run -all`.
Confira no Transcript a mensagem `SUCESSO` e capture a janela Wave (tecla **F** = Zoom Full).

---

## 5. Passo a passo de execução do M2

> Todos os comandos de linha valem para o **Nios II 18.1 Command Shell**. Os passos
> equivalentes pela interface gráfica estão indicados.

### 5.1 [Kauan — HW] Montar o SoC no Platform Designer

**Opção A — script (recomendado, reprodutível):**

```
cd hw/quartus
qsys-script --script=soc_system.tcl --search-path="ip/**/*,$"
```

Abra o `soc_system.qsys` gerado no Platform Designer (Tools → Platform Designer → File → Open).
Na aba **System Contents**, confira os componentes; na aba **Address Map**, confira os endereços.

**Opção B — interface gráfica** (mesmo resultado):

1. **Tools → Platform Designer**, salve como `hw/quartus/soc_system.qsys`. Os IPs aparecem no
   IP Catalog no grupo **Elevador 2A**, porque os `_hw.tcl` estão em `hw/quartus/ip/**`.
2. Adicione os componentes da tabela abaixo, com os nomes de instância indicados. O firmware
   depende desses nomes, pelas macros do `system.h`.
3. Ligue `clk_0.clk` e `clk_0.clk_reset` em todos os componentes, e `debug_reset_request`
   nos resets.
4. Ligue o `data_master` a todos os slaves e o `instruction_master` à RAM e ao `debug_mem_slave`.
5. Configure os vetores do Nios II (aba Vectors): **Reset** = `onchip_memory2_0.s1`, offset 0x0;
   **Exception** = `onchip_memory2_0.s1`, offset 0x20.
6. Use **System → Assign Base Addresses** ou digite os endereços da tabela, e **Assign Interrupt Numbers**.
7. Exporte os conduits com os nomes `andar`, `trava`, `porta`, `fumaca`, `motor`, `botoes`, `hex` e `rs232`.

| Instância | Componente | Configuração | Base | IRQ |
|---|---|---|---|---|
| `clk_0` | Clock Source | 50 MHz | — | — |
| `nios2_gen2_0` | Nios II Processor | **Nios II/e** | debug 0x0003_0800 | — |
| `onchip_memory2_0` | On-Chip Memory (RAM) | 32 bits, **64 KB** | 0x0002_0000 | — |
| `timer_0` | Interval Timer | 1 ms | 0x0003_1000 | 0 |
| `andar` | ip_andar | — | 0x0003_1020 | — |
| `trava` | ip_trava | — | 0x0003_1030 | — |
| `porta` | ip_porta | — | 0x0003_1040 | — |
| `fumaca` | ip_fumaca | — | 0x0003_1050 | — |
| `motor` | ip_motor_pwm | F_CLK = 50 000 000 | 0x0003_1060 | — |
| `botoes` | ip_botoes | DEBOUNCE_CICLOS = 500 000 | 0x0003_1070 | — |
| `pio_hex` | PIO | 8 bits, saída | 0x0003_1080 | — |
| `sysid_qsys_0` | System ID | id = 42 (0x2A) | 0x0003_1090 | — |
| `jtag_uart_0` | JTAG UART | padrão | 0x0003_1098 | 1 |
| `rs232_0` | RS232 UART (University Program) | 9600, 8N1, Memory Mapped | 0x0003_10A0 | 2 |

Depois: **Generate → Generate HDL…**, com Synthesis = **VHDL** e sem simulação. Por linha de comando:

```
qsys-generate soc_system.qsys --synthesis=VHDL --output-directory=soc_system --search-path="ip/**/*,$"
```

> **Se o `rs232_0` der erro**, o University Program 18.1 não está instalado ou os nomes
> dos parâmetros diferem. O script avisa com `AVISO: parametro ... nao aplicado`. Ajuste o
> componente pela GUI (9600 baud, paridade None, 8 bits de dados, 1 stop bit).

### 5.2 [Kauan — HW] Projeto Quartus, compilação e gravação

```
quartus_sh -t criar_projeto.tcl                 # cria elevador_de2_115 (.qpf/.qsf) + pinos
quartus_sh --flow compile elevador_de2_115
quartus_pgm -m jtag -o "p;output_files/elevador_de2_115.sof"
```

Ou, de uma vez: `./build_hw.sh program`.

Pela GUI, o fluxo é este:

1. Crie o projeto `elevador_de2_115` (Cyclone IV E, EP4CE115F29C7), com top-level `Elevador_top`.
2. Adicione `Elevador_top.vhd`, `ip/elevador_2a/bcd7seg.vhd`, `soc_system/synthesis/soc_system.qip` e `elevador.sdc`.
3. Rode **Tools → Tcl Scripts → pinos_de2_115.tcl**.
4. **Processing → Start Compilation** e grave pelo **Programmer**.

> Se o nome de alguma porta do `soc_system` diferir do `component` em `Elevador_top.vhd`
> (principalmente `rs232_RXD`/`rs232_TXD` e `hex_export`), copie a declaração de
> **Generate → Show Instantiation Template** (VHDL) para o top-level.

### 5.3 [Ezequiel — SW] Gerar o BSP e rodar o Hello World via JTAG

**Pelo Nios II Software Build Tools for Eclipse:**

1. Quartus → **Tools → Nios II Software Build Tools for Eclipse**, com workspace em `sw/`.
2. **File → New → Nios II Application and BSP from Template**:
   - SOPC Information File: `hw/quartus/soc_system.sopcinfo` (ou `hw/quartus/soc_system/soc_system.sopcinfo`);
   - CPU: `nios2_gen2_0`;
   - Project name: `elevador_app`;
   - Template: **Hello World Small**.
3. Substitua o `hello_world_small.c` pelo `sw/app/hello_m2.c` e copie `sw/app/ips_regs.h` para o projeto.
4. BSP (`elevador_app_bsp`): botão direito → **Nios II → BSP Editor**. Na aba Main, confira:
   - `stdin`, `stdout` e `stderr` = `jtag_uart_0`;
   - `sys_clk_timer` = `timer_0`;
   - `enable_small_c_library` e `enable_reduced_device_drivers` marcados.

   Clique em **Generate**, depois botão direito no BSP → **Nios II → Generate BSP**.
5. **Project → Build All**.
6. Com o `.sof` já gravado: botão direito em `elevador_app` → **Run As → Nios II Hardware**.
   A saída aparece na aba **Nios II Console**.

**Pela linha de comando:**

```
cd sw
./criar_bsp_app.sh run        # nios2-bsp + Makefile + make + nios2-download + nios2-terminal
```

**Saída esperada no console:**

```
==============================================================
 Hello World! Nios II/e - Controlador de Elevador (Equipe 2A)
 SR OPT028 - UTFPR 2026-2 - Marco M2: SoftCore
==============================================================
 sysid = 0x2a | RAM on-chip @ 0x20000
 IPs: andar@0x31020 trava@0x31030 porta@0x31040
      fumaca@0x31050 motor@0x31060 botoes@0x31070

Autoteste dos registradores Avalon-MM:
  [ip_trava] CTRL (reset) = 0x1f  OK
  ...
  [ip_botoes] CHAMADAS apos W1C 0x1F = 0x0  OK
  [ip_andar]  STATUS = 0x0
  [ip_porta]  STATUS = 0x0
  [ip_fumaca] STATUS = 0x0  ALARME = 0x0

RESULTADO: 11/11 testes OK

Monitor (imprime quando algum sensor/botao muda):
andar[T1234]=00000 portas[T1234]=00000 fumaca[T1234]=00000 chamadas[T1234]=00000 alarme=0
```

Na placa, durante o autoteste, LEDR[4..0] mostra as travas (0x15, 0x0A e depois todas
acesas = travadas) e HEX1..HEX0 mostra `02`. Depois, ligar qualquer pino de sensor do GPIO
em 3,3 V faz o monitor imprimir a mudança. Se for um sensor de andar, HEX0 mostra o andar.

> Esta saída foi validada no PC com os stubs (`sw/stub_pc`, `make && ./hello_m2_pc`). No kit,
> os valores de STATUS dependem do que estiver ligado ao GPIO. Pinos de entrada desconectados
> **flutuam** e podem ler '0' ou '1' aleatoriamente. Para o teste, ligue os pinos usados a GND
> (via resistor de 1–10 kΩ) ou ao hardware externo.

---

## 6. Evidências para o Moodle

1. Print do **Compilation Report** do Quartus (Flow Summary sem erros) com o `soc_system` + 6 IPs.
2. Print do Platform Designer: abas **System Contents** e **Address Map**.
3. Print do **Transcript + Wave** do ModelSim de ao menos um testbench (sugestão: `tb_ip_motor_pwm` e `tb_ip_botoes`).
4. Print do BSP gerado (BSP Editor ou pasta `bsp/` com `system.h`).
5. Print do **Nios II Console** com o Hello World e `RESULTADO: 11/11 testes OK`.
6. Foto do kit com HEX = `02` e LEDR[4..0] acesos.
7. Commit/tag no Git: `git tag -a m2 -m "Marco M2 - SoftCore"`.
8. Stand-up (`docs/standup_M2.md`).

---

## 7. Desvios e observações (documentar no relatório)

1. **Conector de expansão.** O DE2-115 tem **um** conector de 40 pinos (GPIO[35..0], JP5),
   e não JP1 e JP2 de 40 pinos cada, como diz a Seção 4 da especificação. A especificação
   permite reorganizar o mapeamento desde que documentado. Os 29 sinais foram concentrados
   no conector único:

   | Sinal | GPIO | Sinal | GPIO |
   |---|---|---|---|
   | At, A1..A4 | 0, 2, 4, 6, 8 | Tt, T1..T4 | 1, 3, 5, 7, 9 |
   | Pt, P1..P4 | 10, 12, 14, 16, 18 | Ft, F1..F4 | 11, 13, 15, 17, 19 |
   | PWM_OUT, DIR_A, DIR_B, ENABLE | 20, 21, 22, 23 | BTN_T..BTN_4 | 24..28 |

   Para mudar o mapeamento, altere só as constantes `GPIO_*` em `Elevador_top.vhd`.
   **Confira os números de pino de `pinos_de2_115.tcl` no DE2-115 User Manual da revisão do
   kit antes de ligar hardware externo.**
2. **UART RS-232.** O guia M1–M4 (seção 4.1) indica TXD → PIN_B25 e RXD → PIN_B22. Pelo
   DE2-115 User Manual, o conector DB-9 usa **UART_RXD = PIN_G12** e **UART_TXD = PIN_G9**,
   que foram os usados aqui (conferir no manual).
3. **RAM on-chip de 64 KB** (mínimo da especificação: 32 KB). Dá folga para a FSM completa
   e a telemetria nos marcos M3/M4; o EP4CE115 tem cerca de 486 KB de M9K.
4. **Itens extras no SoC:** `timer_0` (base de tempo para os 2 s de porta e os 500 ms de
   telemetria), `sysid` (verificação do Eclipse) e `pio_hex` (RQ-EL-07). O LCD 16×2 fica para o M4.
5. O guia da equipe chama a variante de "Variante B"; a especificação usa **Variante 2A**.

---

## 8. Próximo marco (M3 — SoC Integrado)

- Ligar o hardware externo (ou chaves de bancada) ao GPIO e validar os sensores pelo monitor do `hello_m2`.
- FSM parcial em C (IDLE → CALCULANDO → ACELERANDO → MOVENDO → DESACELERANDO → ABRINDO → PORTA_ABERTA → FECHANDO): detectar o pavimento, mover entre 2 andares e abrir a porta.
- Telemetria de 4 bytes pelo `rs232_0` (9600 8N1), verificada em terminal serial e no Gêmeo Digital.
