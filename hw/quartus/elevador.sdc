# elevador.sdc - Restricoes de tempo (TimeQuest) - Elevador_top / DE2-115
# Clock de 50 MHz da placa
create_clock -name CLOCK_50 -period 20.000 [get_ports {CLOCK_50}]

# Clock do JTAG (Nios II debug / JTAG UART)
create_clock -name altera_reserved_tck -period 100.000 [get_ports {altera_reserved_tck}]
set_clock_groups -asynchronous -group [get_clocks {altera_reserved_tck}]

derive_pll_clocks
derive_clock_uncertainty

# Entradas e saidas assincronas (sensores, botoes, LEDs, ponte H, UART):
# as entradas passam por sync_2ff dentro dos IPs; nao ha relacao de fase a cumprir.
set_false_path -from [get_ports {KEY[*] GPIO[*] UART_RXD}]
set_false_path -to   [get_ports {GPIO[*] UART_TXD HEX0[*] HEX1[*] LEDR[*] LEDG[*] LCD_*}]
