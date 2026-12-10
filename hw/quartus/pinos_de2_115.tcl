# =============================================================================
# pinos_de2_115.tcl - Atribuicao de pinos do Elevador_top (DE2-115, EP4CE115F29C7)
# Uso: Quartus > Tools > Tcl Scripts... > pinos_de2_115.tcl > Run
#      (ou automaticamente pelo criar_projeto.tcl)
#
# Fontes: CLOCK_50, KEY, HEX0/HEX1, LEDR e LEDG conforme tabela de pinagem da
# disciplina (Prova 1). GPIO[35..0] (conector de expansao JP5) e UART conforme
# DE2-115 User Manual (Tabelas de Expansion Header e RS-232) - CONFERIR no manual
# da revisao do kit antes de ligar hardware externo.
# =============================================================================

# ------------------------------------------------------------- clock e reset
set_location_assignment PIN_Y2  -to CLOCK_50
set_location_assignment PIN_M23 -to {KEY[0]}
set_location_assignment PIN_M21 -to {KEY[1]}
set_location_assignment PIN_N21 -to {KEY[2]}
set_location_assignment PIN_R24 -to {KEY[3]}

# ------------------------------------------------------- UART RS-232 (DB-9)
set_location_assignment PIN_G12 -to UART_RXD
set_location_assignment PIN_G9  -to UART_TXD

# ------------------------------------------- GPIO - conector de expansao 40 pinos
set_location_assignment PIN_AB22 -to {GPIO[0]}    ; # At
set_location_assignment PIN_AC15 -to {GPIO[1]}    ; # Tt
set_location_assignment PIN_AB21 -to {GPIO[2]}    ; # A1
set_location_assignment PIN_Y17 -to {GPIO[3]}     ; # T1
set_location_assignment PIN_AC21 -to {GPIO[4]}    ; # A2
set_location_assignment PIN_Y16 -to {GPIO[5]}     ; # T2
set_location_assignment PIN_AD21 -to {GPIO[6]}    ; # A3
set_location_assignment PIN_AE16 -to {GPIO[7]}    ; # T3
set_location_assignment PIN_AD15 -to {GPIO[8]}    ; # A4
set_location_assignment PIN_AE15 -to {GPIO[9]}    ; # T4
set_location_assignment PIN_AC19 -to {GPIO[10]}   ; # Pt
set_location_assignment PIN_AF16 -to {GPIO[11]}   ; # Ft
set_location_assignment PIN_AD19 -to {GPIO[12]}   ; # P1
set_location_assignment PIN_AF15 -to {GPIO[13]}   ; # F1
set_location_assignment PIN_AF24 -to {GPIO[14]}   ; # P2
set_location_assignment PIN_AE21 -to {GPIO[15]}   ; # F2
set_location_assignment PIN_AF25 -to {GPIO[16]}   ; # P3
set_location_assignment PIN_AC22 -to {GPIO[17]}   ; # F3
set_location_assignment PIN_AE22 -to {GPIO[18]}   ; # P4
set_location_assignment PIN_AF21 -to {GPIO[19]}   ; # F4
set_location_assignment PIN_AF22 -to {GPIO[20]}   ; # PWM_OUT
set_location_assignment PIN_AD22 -to {GPIO[21]}   ; # DIR_A
set_location_assignment PIN_AG25 -to {GPIO[22]}   ; # DIR_B
set_location_assignment PIN_AD25 -to {GPIO[23]}   ; # ENABLE
set_location_assignment PIN_AH25 -to {GPIO[24]}   ; # BTN_T
set_location_assignment PIN_AE25 -to {GPIO[25]}   ; # BTN_1
set_location_assignment PIN_AG22 -to {GPIO[26]}   ; # BTN_2
set_location_assignment PIN_AE24 -to {GPIO[27]}   ; # BTN_3
set_location_assignment PIN_AH22 -to {GPIO[28]}   ; # BTN_4
set_location_assignment PIN_AF26 -to {GPIO[29]}   ; # livre
set_location_assignment PIN_AE20 -to {GPIO[30]}   ; # livre
set_location_assignment PIN_AG23 -to {GPIO[31]}   ; # livre
set_location_assignment PIN_AF20 -to {GPIO[32]}   ; # livre
set_location_assignment PIN_AH26 -to {GPIO[33]}   ; # livre
set_location_assignment PIN_AH23 -to {GPIO[34]}   ; # livre
set_location_assignment PIN_AG26 -to {GPIO[35]}   ; # livre

# -------------------------------------------------------- displays HEX (a..g)
set_location_assignment PIN_G18 -to {HEX0[0]}
set_location_assignment PIN_F22 -to {HEX0[1]}
set_location_assignment PIN_E17 -to {HEX0[2]}
set_location_assignment PIN_L26 -to {HEX0[3]}
set_location_assignment PIN_L25 -to {HEX0[4]}
set_location_assignment PIN_J22 -to {HEX0[5]}
set_location_assignment PIN_H22 -to {HEX0[6]}
set_location_assignment PIN_M24 -to {HEX1[0]}
set_location_assignment PIN_Y22 -to {HEX1[1]}
set_location_assignment PIN_W21 -to {HEX1[2]}
set_location_assignment PIN_W22 -to {HEX1[3]}
set_location_assignment PIN_W25 -to {HEX1[4]}
set_location_assignment PIN_U23 -to {HEX1[5]}
set_location_assignment PIN_U24 -to {HEX1[6]}

# --------------------------------------------------------------------- LEDs
set_location_assignment PIN_G19 -to {LEDR[0]}
set_location_assignment PIN_F19 -to {LEDR[1]}
set_location_assignment PIN_E19 -to {LEDR[2]}
set_location_assignment PIN_F21 -to {LEDR[3]}
set_location_assignment PIN_F18 -to {LEDR[4]}
set_location_assignment PIN_E18 -to {LEDR[5]}
set_location_assignment PIN_J19 -to {LEDR[6]}
set_location_assignment PIN_H19 -to {LEDR[7]}
set_location_assignment PIN_J17 -to {LEDR[8]}
set_location_assignment PIN_G17 -to {LEDR[9]}
set_location_assignment PIN_J15 -to {LEDR[10]}
set_location_assignment PIN_H16 -to {LEDR[11]}
set_location_assignment PIN_J16 -to {LEDR[12]}
set_location_assignment PIN_H17 -to {LEDR[13]}
set_location_assignment PIN_F15 -to {LEDR[14]}
set_location_assignment PIN_G15 -to {LEDR[15]}
set_location_assignment PIN_G16 -to {LEDR[16]}
set_location_assignment PIN_H15 -to {LEDR[17]}
set_location_assignment PIN_E21 -to {LEDG[0]}
set_location_assignment PIN_E22 -to {LEDG[1]}
set_location_assignment PIN_E25 -to {LEDG[2]}
set_location_assignment PIN_E24 -to {LEDG[3]}
set_location_assignment PIN_H21 -to {LEDG[4]}
set_location_assignment PIN_G20 -to {LEDG[5]}
set_location_assignment PIN_G22 -to {LEDG[6]}
set_location_assignment PIN_G21 -to {LEDG[7]}
set_location_assignment PIN_F17 -to {LEDG[8]}

# ------------------------------------------------------------- LCD 16x2
# DE2-115 User Manual, tabela "Pin Assignments for LCD Module" (sem backlight)
set_location_assignment PIN_L3 -to {LCD_DATA[0]}
set_location_assignment PIN_L1 -to {LCD_DATA[1]}
set_location_assignment PIN_L2 -to {LCD_DATA[2]}
set_location_assignment PIN_K7 -to {LCD_DATA[3]}
set_location_assignment PIN_K1 -to {LCD_DATA[4]}
set_location_assignment PIN_K2 -to {LCD_DATA[5]}
set_location_assignment PIN_M3 -to {LCD_DATA[6]}
set_location_assignment PIN_M5 -to {LCD_DATA[7]}
set_location_assignment PIN_L4 -to LCD_EN
set_location_assignment PIN_M1 -to LCD_RW
set_location_assignment PIN_M2 -to LCD_RS
set_location_assignment PIN_L5 -to LCD_ON

# ------------------------------------------------------- padrao de I/O 3.3 V
# GPIO (JP6 do DE2-115 em 3.3 V, padrao de fabrica), UART e CLOCK_50.
# KEY, LEDR, LEDG e HEX ficam com o padrao default do projeto, como nos
# tutoriais da disciplina.
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to CLOCK_50
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to UART_RXD
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to UART_TXD
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to {GPIO[*]}
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to {LCD_DATA[*]}
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to LCD_EN
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to LCD_RW
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to LCD_RS
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to LCD_ON
