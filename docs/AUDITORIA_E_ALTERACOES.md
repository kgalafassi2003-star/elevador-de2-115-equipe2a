# Auditoria contra a especificação 2A e alterações feitas

Base: `Espec_SR_Equipe2A_2026-2_1.pdf` e o projeto `P2_projeto.zip` (versão M4 de 25/11).

## 1. Requisitos

| Requisito | Situação encontrada | O que foi feito | Evidência atual |
|---|---|---|---|
| RQ-EL-01 5 pavimentos | Atendido | Mantido | Teste no PC |
| RQ-EL-02 sensores de andar | Atendido | Mantido | `tb_ip_andar` |
| RQ-EL-03 parar no destino | Parcial: após o sensor o motor seguia a 35 % por 300 ms, sem conferir se parou sobre ele | Rampa de parada de cerca de 40 ms, 200 ms de sensor estável e volta lenta se ultrapassar | Testes 1 e 6 |
| RQ-EL-04 trava só parado e A='1' | Não garantido: a porta era destravada sem reler o sensor depois da parada | Condição aplicada na saída da FSM em todos os estados | Conferida a cada ms nos testes |
| RQ-EL-05 não mover com porta aberta | **Não atendido**: `main_m3.c` e `main_m4.c` não liam o `ip_porta` | Qualquer P='1' zera o motor; retoma com nova rampa | Teste 3 |
| RQ-EL-06 fumaça | Divergente: descia sempre ao Térreo e nunca saía da emergência | Segue ao próximo sensor no sentido atual, para, destrava, ignora e descarta chamadas, volta a IDLE com F=0 | Testes 4, 5 e 6 |
| RQ-EL-07 HEX0–HEX1 em BCD | Parcial: HEX1 mostrava o sentido | HEX1..HEX0 = andar em BCD | Código (`main.c`) |
| RQ-EL-08 LCD 16×2 | **Não implementado** | Novo `ip_lcd`, no Platform Designer, top-level, pinos e firmware | `tb_ip_lcd`, teste 7 |
| RQ-EL-09 telemetria | Divergente: byte 2 era flag, byte 3 checksum; com os delays o intervalo passava de 500 ms; não enviava na mudança | Pacote da seção 7; envio a cada mudança e a cada 480 ms; sem bloqueio | Teste 7 (conteúdo do pacote) |
| RQ-EL-10 arquitetura bifurcada | Atendido | FSM separada do acesso MMIO | Estrutura |
| RQ-EL-11 testbench por IP | 6 de 6 passavam; faltam capturas do ModelSim no zip | Novo `tb_ip_lcd` | 7 de 7 no GHDL |
| RQ-EL-12 PWM e direção | Atendido no IP | IP mantido; rampa não bloqueante | `tb_ip_motor_pwm`, testes |
| RQ-EL-13 1 botão, FCFS ou SCAN | Parcial: SCAN não atendia chamada nova no caminho; justificativa não estava em relatório | SCAN (variante LOOK) com parada no caminho; justificativa no relatório | Teste 2 |

## 2. Outros problemas encontrados

- `sw/app/main.c` (versão antiga na raiz) usava `IP_ANDAR_BASE`, `IP_PORTA_BASE` etc. Essas
  macros não existem no `system.h` (o correto é `ANDAR_BASE`), então os `#ifdef` removiam em
  silêncio todas as leituras e escritas.
- Os firmwares M3/M4 usavam `delay_ms` dentro dos estados: sensores e fumaça deixavam de ser
  lidos por centenas de ms.
- `README_GERAL_M1_M4.md` e o cabeçalho de `main_m4.c` trocavam a numeração (por exemplo,
  "RQ-EL-05 = 2 s de porta", "RQ-EL-08 = fumaça").
- O guia "Explicação do Projeto" marca RQ-EL-03, 04 e 07 como atendidos; esta auditoria
  discorda pelos motivos da tabela acima.
- FSM antiga não usava os estados da seção 6.1 (faltavam CALCULANDO e a espera por P='1').

## 3. Alterações por arquivo

| Arquivo | Alteração |
|---|---|
| `ip/elevador_2a/ip_lcd.vhd`, `ip_lcd_hw.tcl` | Novos |
| `tests/tb/tb_ip_lcd.vhd`, `tests/rodar_todos.do` | Novos |
| `soc_system.qsys`, `soc_system.tcl` | Instância `lcd` em 0x0003_1100 (editados fora do Platform Designer) |
| `Elevador_top.vhd`, `pinos_de2_115.tcl`, `.qsf`, `.sdc` | Portas e pinos `LCD_*` |
| `sw/app/main.c`, `elevador.c`, `elevador.h` | Firmware reescrito |
| `sw/app/ips_regs.h` | Registradores do LCD, RS-232 e JTAG UART |
| `sw/teste_pc/` | Novos testes da FSM |
| `sw/stub_pc/`, scripts `.sh` e `.bat` | Atualizados para a nova estrutura |
| Os 6 IPs originais e seus testbenches | **Sem alteração** |
| Pastas M1–M4, `db/`, `incremental_db/`, saídas de compilação | Removidas da estrutura (continuam no seu zip original) |

## 4. Decisões de interpretação (confirmar com o professor se houver dúvida)

- "Pavimento mais próximo" (RQ-EL-06): sem sensor de posição contínua, é o próximo sensor no
  sentido do movimento, ou o atual se o sensor ainda estiver ativo.
- Chamadas pendentes são descartadas no alarme.
- Em ABRINDO não há tempo limite: a seção 6.1 só sai com P='1'.
- Porta aberta em qualquer andar interrompe o movimento imediatamente, mesmo entre andares
  e durante o alarme.
- Mapeamento de GPIO concentrado no único conector de 40 pinos do kit (permitido pela seção 4).

## 5. O que foi verificado e o que não foi

Verificado em ambiente Linux, sem ferramentas Intel:
- 7 testbenches no GHDL 4.1 (VHDL-93).
- 58 verificações da FSM no PC, incluindo 200 sequências aleatórias.
- Compilação do firmware com `gcc` e stubs; elaboração do `Elevador_top` com um substituto do
  `soc_system`; consistência entre `soc_system.qsys` e `soc_system.tcl`; um pino para cada porta.

**Não verificado:** Platform Designer, síntese e timing no Quartus 18.1, `nios2-elf-gcc`/BSP,
ModelSim, scripts `.bat`, LCD e demais sinais no kit, gêmeo digital.

## 6. Pendências que dependem da equipe

1. Gerar o SoC, compilar, gravar e testar no kit.
2. Capturar telas: ModelSim (formas de onda), Flow Summary, Platform Designer, terminal serial.
3. Completar o relatório (`docs/Relatorio_Tecnico_RASCUNHO.docx`) e conferir as normas ABNT.
4. Criar ou atualizar o repositório Git (o zip não traz `.git`), convidar o professor e marcar `v1.0`.
5. Atas e stand-ups: o zip só tem a ata do M0 e o stand-up do M2. Registrem apenas o que de
   fato ocorreu (modelo em `docs/standups/modelo_standup.md`).
6. **Papéis divergentes:** o PDF do Termo de Abertura diz Kauan = Dev SW e Ezequiel = Dev HW;
   o `termo_abertura_M0.md`, os códigos, o stand-up e a ata dizem o contrário. Corrijam antes
   da entrega.
7. A especificação e o termo citam "RQ-EL-14", que não existe na lista de requisitos.
8. Estudar `elevador.c` e `ip_lcd.vhd` antes da arguição oral.
