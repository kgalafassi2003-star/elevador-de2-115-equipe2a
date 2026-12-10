# rodar_todos.do - Regressao dos 7 testbenches no ModelSim (sem formas de onda)
#     cd <projeto>/tests
#     do rodar_todos.do
# Confira no Transcript uma linha "SUCESSO" para cada testbench.
set IP ../hw/quartus/ip/elevador_2a
onbreak {resume}
quit -sim
if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work
foreach f {sync_2ff debounce pending_latch pwm bcd7seg ip_andar ip_trava ip_porta ip_fumaca ip_motor_pwm ip_botoes ip_lcd} {
    vcom -93 -work work $IP/$f.vhd
}
foreach tb {tb_ip_andar tb_ip_trava tb_ip_porta tb_ip_fumaca tb_ip_motor_pwm tb_ip_botoes tb_ip_lcd} {
    vcom -93 -work work tb/$tb.vhd
    vsim -t ns work.$tb
    run -all
    quit -sim
}
