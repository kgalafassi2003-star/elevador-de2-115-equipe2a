# Verificação RTL dos IPs — Equipe 2A (RQ-EL-11)

Todos os 7 testbenches em `tests/tb/` foram executados no **ModelSim-Intel FPGA Starter Edition 10.5b** em **10/12/2026** diretamente contra os fontes finais dos IPs em `hw/quartus/ip/elevador_2a/*.vhd` (mesmos arquivos VHDL sintetizados no SoC final `hw/quartus/output_files/elevador_de2_115.sof` e `P2_reconf/hw/output_files/elevador_placa.sof`).

## Resultado da execução (`rodar_todos.do`)

- **7/7 testbenches aprovados (`0 errors`)** — log completo em [transcript_modelsim.txt](transcript_modelsim.txt).
- **Capturas das formas de onda** em `tests/evidencias/`:
  - `wave_tb_ip_andar.png` (`ip_andar.vhd`)
  - `wave_tb_ip_trava.png` (`ip_trava.vhd`)
  - `wave_tb_ip_porta.png` (`ip_porta.vhd`)
  - `wave_tb_ip_fumaca.png` (`ip_fumaca.vhd`)
  - `wave_tb_ip_motor_pwm.png` (`ip_motor_pwm.vhd` + `pwm.vhd`)
  - `wave_tb_ip_botoes.png` (`ip_botoes.vhd`)
  - `wave_tb_ip_lcd.png` (`ip_lcd.vhd` + `lcd_controller.vhd`)

## Como reexecutar no ModelSim

No diretório `tests/`, execute:

```tcl
vsim -c -do rodar_todos.do
```
