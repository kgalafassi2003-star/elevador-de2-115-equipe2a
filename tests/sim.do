# ---------------------------------------------------------------------------
# sim.do - Compila os IPs + testbench e abre as formas de onda no ModelSim
#
# Uso (no console do ModelSim, com o diretorio de trabalho em tests/):
#     cd <repo>/tests
#     do sim.do tb_ip_motor_pwm
#     do sim.do tb_ip_andar   (tb_ip_trava, tb_ip_porta, tb_ip_fumaca, tb_ip_botoes, tb_ip_lcd)
#
# O resultado aparece no Transcript:
#     "tb_xxx: SUCESSO - todos os testes passaram"
# Capture a janela Wave (Zoom Full = tecla F) para a evidencia do Moodle.
# ---------------------------------------------------------------------------
if {$argc < 1} {
    set TB tb_ip_motor_pwm
} else {
    set TB $1
}

set IP ../hw/quartus/ip/elevador_2a

quit -sim
if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work

# blocos de apoio (ordem importa: dependencias primeiro)
vcom -93 -work work $IP/sync_2ff.vhd
vcom -93 -work work $IP/debounce.vhd
vcom -93 -work work $IP/pending_latch.vhd
vcom -93 -work work $IP/pwm.vhd
vcom -93 -work work $IP/bcd7seg.vhd
# IPs Avalon-MM
vcom -93 -work work $IP/ip_andar.vhd
vcom -93 -work work $IP/ip_trava.vhd
vcom -93 -work work $IP/ip_porta.vhd
vcom -93 -work work $IP/ip_fumaca.vhd
vcom -93 -work work $IP/ip_motor_pwm.vhd
vcom -93 -work work $IP/ip_botoes.vhd
vcom -93 -work work $IP/ip_lcd.vhd
# testbench
vcom -93 -work work tb/$TB.vhd

vsim -t ns work.$TB

# sinais do barramento Avalon e do conduit
add wave -divider "Avalon-MM"
add wave -radix binary      /$TB/clk
add wave -radix binary      /$TB/reset_n
add wave -radix binary      /$TB/chipselect
add wave -radix binary      /$TB/read
add wave -radix binary      /$TB/write
add wave -radix binary      /$TB/address
add wave -radix hexadecimal /$TB/writedata
add wave -radix hexadecimal /$TB/readdata
add wave -divider "DUT (todos os sinais)"
add wave -r /$TB/dut/*

run -all
wave zoom full
