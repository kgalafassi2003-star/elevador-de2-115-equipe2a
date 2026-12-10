# =============================================================================
# criar_projeto.tcl - Cria o projeto Quartus elevador_de2_115 (Quartus 18.1)
# Uso (Nios II Command Shell, pasta hw/quartus), DEPOIS de gerar o soc_system:
#     quartus_sh -t criar_projeto.tcl
# =============================================================================
load_package flow

set PROJ elevador_de2_115

if {[project_exists $PROJ]} {
    project_open $PROJ -revision $PROJ
} else {
    project_new $PROJ -revision $PROJ
}

# ---------------------------------------------------------------- dispositivo
set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE115F29C7
set_global_assignment -name TOP_LEVEL_ENTITY Elevador_top
set_global_assignment -name ORIGINAL_QUARTUS_VERSION 18.1.0
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name DEVICE_FILTER_PACKAGE FBGA
set_global_assignment -name DEVICE_FILTER_PIN_COUNT 780
set_global_assignment -name DEVICE_FILTER_SPEED_GRADE 7

# ------------------------------------------------------------------- arquivos
set_global_assignment -name VHDL_FILE Elevador_top.vhd
set_global_assignment -name VHDL_FILE ip/elevador_2a/bcd7seg.vhd
set_global_assignment -name QIP_FILE soc_system/synthesis/soc_system.qip
set_global_assignment -name SDC_FILE elevador.sdc
set_global_assignment -name IP_SEARCH_PATHS "ip/elevador_2a"
set_global_assignment -name NUM_PARALLEL_PROCESSORS ALL

# ------------------------------------------------------------- simulacao (EDA)
set_global_assignment -name EDA_SIMULATION_TOOL "ModelSim-Altera (VHDL)"
set_global_assignment -name EDA_OUTPUT_DATA_FORMAT VHDL -section_id eda_simulation

# ------------------------------------------- seguranca: pinos nao usados em Z
set_global_assignment -name RESERVE_ALL_UNUSED_PINS_WEAK_PULLUP "AS INPUT TRI-STATED"
set_global_assignment -name CYCLONEII_RESERVE_NCEO_AFTER_CONFIGURATION "USE AS REGULAR IO"

# --------------------------------------------------------------------- pinos
source pinos_de2_115.tcl

export_assignments
project_close
puts "Projeto $PROJ criado/atualizado. Compile com: quartus_sh --flow compile $PROJ"
