# Controlador de Elevador — Nios II no DE2-115 (Equipe 2A — Tag v1.0)

**SR OPT028 · UTFPR Câmpus Campo Mourão · 2026-2**  
**Variante 2A:** Motor DC/PWM com rampa (Errata E2: 10 pp / 110 ms, 40% nominal, pausa 500 ms), 1 botão por andar e fila SCAN (LOOK)  
**Integrantes:** Kauan Alexsandro Galafassi (Dev HW, RA 2458632) · Ezequiel de Carvalho Luz (Dev SW, RA 1711130)

---

## Verificações Atuais (10/12/2026 — Tag `v1.0`)
- **ModelSim-Altera 10.5b (`tests/`):** **7/7 *testbenches* VHDL (`SUCESSO`, 0 erros)** executados diretamente sobre os IPs finais em `hw/quartus/ip/elevador_2a/`, com capturas de formas de onda em `tests/evidencias/wave_tb_ip_*.png` e log completo em `tests/transcript_modelsim.txt`.
- **Quartus Prime 18.1 + TimeQuest (`hw/quartus/` e `P2_reconf/hw/`):** síntese limpa (**0 erros**, **`TNS = 0,000 ns`**) para `Elevador_top` (Oficial JP5: 3.456 LEs) e `Elevador_placa_top` (Bancada autônoma + DB-9 + saída PWM no Pino 23 JP5 / `GPIO[20]`: 3.594 LEs).
- **Nios II EDS (`sw/app/` e `P2_reconf/sw/app/`):** BSP HAL + `elevador.elf` (`21.348 bytes`, ~42 KB livres) compilados com correção no **Byte 3** de telemetria (bit 7 isolado estritamente para alarme de fumaça, evitando leitura de porta aberta como fumaça no Gêmeo Digital).
- **Testes automatizados em C (`sw/teste_pc/test_elevador.exe`):** **58/58 verificações aprovadas (0 falhas)** em 8 cenários e 200 sequências aleatórias de chamadas, portas e fumaça.
- **Relatório Técnico ABNT:** [docs/Relatorio_Tecnico_Equipe2A_ABNT.pdf](docs/Relatorio_Tecnico_Equipe2A_ABNT.pdf) e fonte completa para Overleaf em [docs/Relatorio_Equipe2A_Overleaf.zip](docs/Relatorio_Equipe2A_Overleaf.zip).

---

## Estrutura do Repositório (`hw/`, `sw/`, `docs/`, `tests/`, `P2_reconf/`)

```text
p2_reconfiguraveis/
├── hw/quartus/                   <- Hardware oficial JP5 (Elevador_top.vhd, 7 IPs VHDL, soc_system.qsys/.sopcinfo, .sof)
├── P2_reconf/                    <- Modo autônomo na placa DE2-115 (SW[17..0], LEDs, RS-232 COM8, GPIO[20..23] osciloscópio)
├── sw/                           <- BSP HAL, hello_m2.elf, firmware final corrigido (elevador.c/.h, main.c, elevador.elf), teste_pc/
├── tests/                        <- 7 testbenches VHDL (tb/), rodar_todos.do, sim.do, transcript_modelsim.txt e evidencias/*.png
├── docs/                         <- Relatório ABNT (.pdf), projeto Overleaf (.tex + .zip), especificação, atas, stand-ups e guias
├── gravar_no_kit.bat             <- Menu interativo para gravar .sof/.elf no kit DE2-115
└── LEIA-ME.md
```

---

## Como enviar o repositório Git local (já com a tag `v1.0`) para o GitHub
Caso queira hospedar remotamente para compartilhar a URL com o professor:
```powershell
cd C:\Users\kauan\Documents\p2_reconfiguraveis
git remote add origin https://github.com/SEU_USUARIO/elevador-de2-115-equipe2a.git
git push -u origin main
git push origin v1.0
```
