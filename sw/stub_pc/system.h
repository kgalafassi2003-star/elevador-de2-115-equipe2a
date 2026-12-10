/*
 * stub_pc/system.h - Enderecos base iguais aos do soc_system.tcl, para
 * compilar no PC. No kit, use o system.h gerado pelo BSP.
 */
#ifndef STUB_SYSTEM_H_
#define STUB_SYSTEM_H_

#define ONCHIP_MEMORY2_0_BASE 0x00020000
#define TIMER_0_BASE          0x00031000
#define ANDAR_BASE            0x00031020
#define TRAVA_BASE            0x00031030
#define PORTA_BASE            0x00031040
#define FUMACA_BASE           0x00031050
#define MOTOR_BASE            0x00031060
#define BOTOES_BASE           0x00031070
#define PIO_HEX_BASE          0x00031080
#define SYSID_QSYS_0_BASE     0x00031090
#define SYSID_QSYS_0_ID       42
#define JTAG_UART_0_BASE      0x00031098
#define RS232_0_BASE          0x000310A0
#define RS232_0_NAME          "/dev/rs232_0"
#define LCD_BASE              0x00031100

#endif
