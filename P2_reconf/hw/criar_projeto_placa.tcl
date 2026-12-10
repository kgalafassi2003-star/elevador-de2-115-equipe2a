load_package flow

set PROJ elevador_placa

if {[project_exists $PROJ]} {
    project_open $PROJ -revision $PROJ
} else {
    project_new $PROJ -revision $PROJ
}

set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE115F29C7
set_global_assignment -name TOP_LEVEL_ENTITY Elevador_placa_top
set_global_assignment -name ORIGINAL_QUARTUS_VERSION 18.1.0
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name DEVICE_FILTER_PACKAGE FBGA
set_global_assignment -name DEVICE_FILTER_PIN_COUNT 780
set_global_assignment -name DEVICE_FILTER_SPEED_GRADE 7

set_global_assignment -name VHDL_FILE Elevador_placa_top.vhd
set_global_assignment -name VHDL_FILE ip/elevador_2a/bcd7seg.vhd
set_global_assignment -name QIP_FILE soc_system/synthesis/soc_system.qip
set_global_assignment -name SDC_FILE elevador.sdc
set_global_assignment -name IP_SEARCH_PATHS "ip/elevador_2a"
set_global_assignment -name NUM_PARALLEL_PROCESSORS ALL

set_global_assignment -name RESERVE_ALL_UNUSED_PINS_WEAK_PULLUP "AS INPUT TRI-STATED"
set_global_assignment -name CYCLONEII_RESERVE_NCEO_AFTER_CONFIGURATION "USE AS REGULAR IO"

source pinos_placa_de2_115.tcl

export_assignments
project_close
puts "Projeto $PROJ criado."
