# ip_botoes_hw.tcl - componente Platform Designer (Quartus 18.1)
# Projeto: Controlador de Elevador - SR OPT028 - Equipe 2A (UTFPR 2026-2)
# Avalon-MM Slave: enderecamento em WORDS, readLatency = 0, 4 palavras (16 bytes)
package require -exact qsys 16.1

# ----------------------------------------------------------------- modulo
set_module_property DESCRIPTION {CHAMADAS (0x00, R/W1C [4:0]) com sync, debounce e memoria de chamadas.}
set_module_property NAME ip_botoes
set_module_property VERSION 1.0
set_module_property INTERNAL false
set_module_property OPAQUE_ADDRESS_MAP true
set_module_property GROUP "Elevador 2A"
set_module_property AUTHOR "Equipe 2A - UTFPR"
set_module_property DISPLAY_NAME {ip_botoes - Botoes de Chamada (1 por pavimento)}
set_module_property INSTANTIATE_IN_SYSTEM_MODULE true
set_module_property EDITABLE true
set_module_property REPORT_TO_TALKBACK false
set_module_property ALLOW_GREYBOX_GENERATION false
set_module_property REPORT_HIERARCHY false

# --------------------------------------------------------------- arquivos
add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL ip_botoes
set_fileset_property QUARTUS_SYNTH ENABLE_RELATIVE_INCLUDE_PATHS false
set_fileset_property QUARTUS_SYNTH ENABLE_FILE_OVERWRITE_MODE false
add_fileset_file sync_2ff.vhd VHDL PATH sync_2ff.vhd
add_fileset_file debounce.vhd VHDL PATH debounce.vhd
add_fileset_file pending_latch.vhd VHDL PATH pending_latch.vhd
add_fileset_file ip_botoes.vhd VHDL PATH ip_botoes.vhd TOP_LEVEL_FILE

add_fileset SIM_VHDL SIM_VHDL "" ""
set_fileset_property SIM_VHDL TOP_LEVEL ip_botoes
set_fileset_property SIM_VHDL ENABLE_RELATIVE_INCLUDE_PATHS false
set_fileset_property SIM_VHDL ENABLE_FILE_OVERWRITE_MODE false
add_fileset_file sync_2ff.vhd VHDL PATH sync_2ff.vhd
add_fileset_file debounce.vhd VHDL PATH debounce.vhd
add_fileset_file pending_latch.vhd VHDL PATH pending_latch.vhd
add_fileset_file ip_botoes.vhd VHDL PATH ip_botoes.vhd TOP_LEVEL_FILE

# ------------------------------------------------------------- parametros
add_parameter DEBOUNCE_CICLOS POSITIVE 500000
set_parameter_property DEBOUNCE_CICLOS DEFAULT_VALUE 500000
set_parameter_property DEBOUNCE_CICLOS DISPLAY_NAME DEBOUNCE_CICLOS
set_parameter_property DEBOUNCE_CICLOS DESCRIPTION {Ciclos de debounce (10 ms @ 50 MHz)}
set_parameter_property DEBOUNCE_CICLOS TYPE POSITIVE
set_parameter_property DEBOUNCE_CICLOS UNITS None
set_parameter_property DEBOUNCE_CICLOS HDL_PARAMETER true
add_parameter ATIVO_BAIXO BOOLEAN false
set_parameter_property ATIVO_BAIXO DEFAULT_VALUE false
set_parameter_property ATIVO_BAIXO DISPLAY_NAME ATIVO_BAIXO
set_parameter_property ATIVO_BAIXO DESCRIPTION {Botoes ativos em nivel baixo}
set_parameter_property ATIVO_BAIXO TYPE BOOLEAN
set_parameter_property ATIVO_BAIXO UNITS None
set_parameter_property ATIVO_BAIXO HDL_PARAMETER true

# ------------------------------------------------------------------ clock
add_interface clock clock end
set_interface_property clock clockRate 0
set_interface_property clock ENABLED true
add_interface_port clock clk clk Input 1

# ------------------------------------------------------------------ reset
add_interface reset reset end
set_interface_property reset associatedClock clock
set_interface_property reset synchronousEdges DEASSERT
set_interface_property reset ENABLED true
add_interface_port reset reset_n reset_n Input 1

# ------------------------------------------------------ Avalon-MM slave s0
add_interface s0 avalon end
set_interface_property s0 addressUnits WORDS
set_interface_property s0 associatedClock clock
set_interface_property s0 associatedReset reset
set_interface_property s0 bitsPerSymbol 8
set_interface_property s0 burstOnBurstBoundariesOnly false
set_interface_property s0 burstcountUnits WORDS
set_interface_property s0 explicitAddressSpan 0
set_interface_property s0 holdTime 0
set_interface_property s0 linewrapBursts false
set_interface_property s0 maximumPendingReadTransactions 0
set_interface_property s0 maximumPendingWriteTransactions 0
set_interface_property s0 readLatency 0
set_interface_property s0 readWaitTime 1
set_interface_property s0 setupTime 0
set_interface_property s0 timingUnits Cycles
set_interface_property s0 writeWaitTime 0
set_interface_property s0 ENABLED true
add_interface_port s0 address address Input 2
add_interface_port s0 read read Input 1
add_interface_port s0 write write Input 1
add_interface_port s0 chipselect chipselect Input 1
add_interface_port s0 readdata readdata Output 32
add_interface_port s0 writedata writedata Input 32
set_interface_assignment s0 embeddedsw.configuration.isFlash 0
set_interface_assignment s0 embeddedsw.configuration.isMemoryDevice 0
set_interface_assignment s0 embeddedsw.configuration.isNonVolatileStorage 0
set_interface_assignment s0 embeddedsw.configuration.isPrintableDevice 0

# ------------------------------------------- conduit (sinais externos ao SoC)
add_interface conduit_end conduit end
set_interface_property conduit_end associatedClock clock
set_interface_property conduit_end associatedReset ""
set_interface_property conduit_end ENABLED true
add_interface_port conduit_end botoes btn Input 5
