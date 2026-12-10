# =============================================================================
# soc_system.tcl - Monta o SoC do elevador no Platform Designer (Quartus 18.1)
# Projeto: Controlador de Elevador - SR OPT028 - Equipe 2A (UTFPR 2026-2)
#
# Uso (Nios II Command Shell, na pasta hw/quartus):
#   qsys-script --script=soc_system.tcl --search-path="ip/**/*,$"
#   -> gera soc_system.qsys (abrir no Platform Designer para conferir)
#
# Conteudo do sistema (sistema final: M4):
#   clk_0         Clock Source 50 MHz (CLOCK_50) + reset (KEY0)
#   nios2_gen2_0  Nios II/e (impl = Tiny)
#   onchip_memory2_0  RAM on-chip 64 KB (especificacao: minimo 32 KB)
#   jtag_uart_0   JTAG UART (printf de depuracao / Hello World)
#   sysid_qsys_0  System ID (o Eclipse confere o ID ao descarregar o .elf)
#   timer_0       Interval Timer 1 ms (sys_clk do HAL: tempos de 2 s / 500 ms)
#   rs232_0       UART RS-232 (University Program) 9600 8N1 -> DB-9
#   pio_hex       PIO de saida 8 bits -> 2 digitos BCD (HEX1..HEX0)
#   andar, trava, porta, fumaca, motor, botoes, lcd -> 7 IPs customizados
#
# Mapa de enderecos (data_master):
#   0x0002_0000  onchip_memory2_0.s1     64 KB
#   0x0003_0800  nios2 debug_mem_slave    2 KB
#   0x0003_1000  timer_0.s1              32 B
#   0x0003_1020  andar.s0                16 B
#   0x0003_1030  trava.s0                16 B
#   0x0003_1040  porta.s0                16 B
#   0x0003_1050  fumaca.s0               16 B
#   0x0003_1060  motor.s0                16 B
#   0x0003_1070  botoes.s0               16 B
#   0x0003_1080  pio_hex.s1              16 B
#   0x0003_1090  sysid_qsys_0            8 B
#   0x0003_1098  jtag_uart_0              8 B
#   0x0003_10A0  rs232_0                  8 B
#   0x0003_1100  lcd.s0                 256 B
# IRQ: timer_0 = 0, jtag_uart_0 = 1, rs232_0 = 2
# =============================================================================
package require -exact qsys 16.1

create_system soc_system
set_project_property DEVICE_FAMILY {Cyclone IV E}
set_project_property DEVICE {EP4CE115F29C7}
set_project_property HIDE_FROM_IP_CATALOG {false}

# ----------------------------------------------------------------- clock/reset
add_instance clk_0 clock_source
set_instance_parameter_value clk_0 clockFrequency {50000000.0}
set_instance_parameter_value clk_0 clockFrequencyKnown {1}
set_instance_parameter_value clk_0 resetSynchronousEdges {NONE}

# --------------------------------------------------------------------- Nios II/e
add_instance nios2_gen2_0 altera_nios2_gen2
set_instance_parameter_value nios2_gen2_0 impl {Tiny}
set_instance_parameter_value nios2_gen2_0 resetSlave {onchip_memory2_0.s1}
set_instance_parameter_value nios2_gen2_0 resetOffset {0}
set_instance_parameter_value nios2_gen2_0 exceptionSlave {onchip_memory2_0.s1}
set_instance_parameter_value nios2_gen2_0 exceptionOffset {32}

# --------------------------------------------------------------- RAM on-chip
add_instance onchip_memory2_0 altera_avalon_onchip_memory2
set_instance_parameter_value onchip_memory2_0 dataWidth {32}
set_instance_parameter_value onchip_memory2_0 memorySize {65536.0}
set_instance_parameter_value onchip_memory2_0 initMemContent {1}
set_instance_parameter_value onchip_memory2_0 singleClockOperation {0}

# -------------------------------------------------------------------- JTAG UART
add_instance jtag_uart_0 altera_avalon_jtag_uart

# -------------------------------------------------------------------- System ID
add_instance sysid_qsys_0 altera_avalon_sysid_qsys
set_instance_parameter_value sysid_qsys_0 id {42}

# ------------------------------------------------------------- Interval Timer
add_instance timer_0 altera_avalon_timer
set_instance_parameter_value timer_0 period {1}
set_instance_parameter_value timer_0 periodUnits {MSEC}

# ------------------------------------------- UART RS-232 (University Program)
# Requer o "Intel FPGA University Program 18.1" instalado.
add_instance rs232_0 altera_up_avalon_rs232
foreach {p v} {avalon_bus_type {Memory Mapped} baud {9600} parity {None} data_bits {8} stop_bits {1}} {
    if {[catch {set_instance_parameter_value rs232_0 $p $v} err]} {
        puts "AVISO: parametro $p do rs232_0 nao aplicado ($err). Ajuste manualmente no Platform Designer."
    }
}

# --------------------------------------------------- PIO para os displays HEX
add_instance pio_hex altera_avalon_pio
set_instance_parameter_value pio_hex width {8}
set_instance_parameter_value pio_hex direction {Output}
set_instance_parameter_value pio_hex resetValue {0}

# ----------------------------------------------------------- IPs customizados
add_instance andar  ip_andar     1.0
add_instance trava  ip_trava     1.0
add_instance porta  ip_porta     1.0
add_instance fumaca ip_fumaca    1.0
add_instance motor  ip_motor_pwm 1.0
set_instance_parameter_value motor F_CLK {50000000}
add_instance botoes ip_botoes    1.0
set_instance_parameter_value botoes DEBOUNCE_CICLOS {500000}
set_instance_parameter_value botoes ATIVO_BAIXO {false}
add_instance lcd    ip_lcd       1.0
set_instance_parameter_value lcd F_CLK {50000000}

# ------------------------------------------------------- clock e reset de todos
set TODOS {nios2_gen2_0 onchip_memory2_0 jtag_uart_0 sysid_qsys_0 timer_0 rs232_0
           pio_hex andar trava porta fumaca motor botoes lcd}
array set CLK_IF   {nios2_gen2_0 clk    onchip_memory2_0 clk1   jtag_uart_0 clk
                    sysid_qsys_0 clk    timer_0 clk  rs232_0 clk  pio_hex clk
                    andar clock trava clock porta clock fumaca clock motor clock botoes clock
                    lcd clock}
array set RESET_IF {nios2_gen2_0 reset  onchip_memory2_0 reset1 jtag_uart_0 reset
                    sysid_qsys_0 reset  timer_0 reset rs232_0 reset pio_hex reset
                    andar reset trava reset porta reset fumaca reset motor reset botoes reset
                    lcd reset}
foreach c $TODOS {
    add_connection clk_0.clk $c.$CLK_IF($c)
    add_connection clk_0.clk_reset $c.$RESET_IF($c)
    add_connection nios2_gen2_0.debug_reset_request $c.$RESET_IF($c)
}

# ------------------------------------------------ barramentos e enderecos base
# instruction_master: RAM + memoria de depuracao
add_connection nios2_gen2_0.instruction_master onchip_memory2_0.s1
set_connection_parameter_value nios2_gen2_0.instruction_master/onchip_memory2_0.s1 baseAddress {0x00020000}
add_connection nios2_gen2_0.instruction_master nios2_gen2_0.debug_mem_slave
set_connection_parameter_value nios2_gen2_0.instruction_master/nios2_gen2_0.debug_mem_slave baseAddress {0x00030800}

# data_master: todos os slaves
set SLAVES {
    onchip_memory2_0.s1         0x00020000
    nios2_gen2_0.debug_mem_slave 0x00030800
    timer_0.s1                  0x00031000
    andar.s0                    0x00031020
    trava.s0                    0x00031030
    porta.s0                    0x00031040
    fumaca.s0                   0x00031050
    motor.s0                    0x00031060
    botoes.s0                   0x00031070
    pio_hex.s1                  0x00031080
    sysid_qsys_0.control_slave  0x00031090
    jtag_uart_0.avalon_jtag_slave 0x00031098
    rs232_0.avalon_rs232_slave  0x000310A0
    lcd.s0                      0x00031100
}
foreach {s base} $SLAVES {
    add_connection nios2_gen2_0.data_master $s
    set_connection_parameter_value nios2_gen2_0.data_master/$s baseAddress $base
}

# --------------------------------------------------------------------- IRQs
add_connection nios2_gen2_0.irq timer_0.irq
set_connection_parameter_value nios2_gen2_0.irq/timer_0.irq irqNumber {0}
add_connection nios2_gen2_0.irq jtag_uart_0.irq
set_connection_parameter_value nios2_gen2_0.irq/jtag_uart_0.irq irqNumber {1}
add_connection nios2_gen2_0.irq rs232_0.interrupt
set_connection_parameter_value nios2_gen2_0.irq/rs232_0.interrupt irqNumber {2}

# ---------------------------------------------- interfaces exportadas (top-level)
# Nomes gerados no soc_system: <export>_<papel>, ex.: andar_sensores, motor_pwm_out
add_interface clk clock sink
set_interface_property clk EXPORT_OF clk_0.clk_in
add_interface reset reset sink
set_interface_property reset EXPORT_OF clk_0.clk_in_reset

foreach {nome inst iface} {
    andar   andar   conduit_end
    trava   trava   conduit_end
    porta   porta   conduit_end
    fumaca  fumaca  conduit_end
    motor   motor   conduit_end
    botoes  botoes  conduit_end
    lcd     lcd     conduit_end
    hex     pio_hex external_connection
    rs232   rs232_0 external_interface
} {
    add_interface $nome conduit end
    set_interface_property $nome EXPORT_OF $inst.$iface
}

save_system soc_system.qsys
puts "soc_system.qsys criado. Abra no Platform Designer, confira e clique em Generate HDL (VHDL)."
