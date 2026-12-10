/*
 * stub_ips.c - Modelo comportamental (no PC) dos IPs Avalon-MM do elevador.
 * Reproduz o comportamento dos registradores verificado nos testbenches VHDL:
 *   ip_trava  : CTRL R/W [4:0], reset 0x1F
 *   ip_motor  : DUTY satura em 100; DIRECAO [1:0]; FREQUENCIA reset 1000
 *   ip_botoes : CHAMADAS W1C
 *   ip_fumaca : ALARME = OR(STATUS)
 * Permite que o Dev SW desenvolva a FSM em paralelo ao Dev HW (Espec. 6.2).
 */
#include <stdio.h>
#include "io.h"
#include "system.h"

static uint8_t  in_andar = 0x01, in_porta = 0, in_fumaca = 0;   /* elevador no Terreo */
static uint8_t  r_trava = 0x1F, r_chamadas = 0, r_dir = 0, r_duty = 0;
static uint16_t r_freq = 1000;
static uint32_t r_hex = 0;
static uint8_t  r_lcd[32];

void stub_set_entradas(uint8_t andar, uint8_t porta, uint8_t fumaca)
{
    in_andar = andar & 0x1F; in_porta = porta & 0x1F; in_fumaca = fumaca & 0x1F;
}
void    stub_pressiona_botao(int andar) { if (andar >= 0 && andar < 5) r_chamadas |= (uint8_t)(1u << andar); }
uint8_t stub_get_travas(void)           { return r_trava; }

uint32_t stub_iord(uint32_t base, uint32_t reg)
{
    switch (base) {
    case ANDAR_BASE:  return reg == 0 ? in_andar : 0;
    case PORTA_BASE:  return reg == 0 ? in_porta : 0;
    case FUMACA_BASE: return reg == 0 ? in_fumaca : (reg == 1 ? (in_fumaca != 0) : 0);
    case TRAVA_BASE:  return reg == 0 ? r_trava : 0;
    case BOTOES_BASE: return reg == 0 ? r_chamadas : 0;
    case MOTOR_BASE:  return reg == 0 ? r_duty : reg == 1 ? r_dir : reg == 2 ? r_freq : 0;
    case PIO_HEX_BASE: return r_hex;
    case SYSID_QSYS_0_BASE: return SYSID_QSYS_0_ID;
    case LCD_BASE:    return reg < 32 ? r_lcd[reg] : (reg == 32 ? 1 : 0);
    case JTAG_UART_0_BASE:                                  /* reg 1: espaco TX */
    case RS232_0_BASE: return reg == 1 ? (64u << 16) : 0;
    default:
        fprintf(stderr, "stub: leitura em endereco desconhecido 0x%x\n", (unsigned)base);
        return 0;
    }
}

void stub_iowr(uint32_t base, uint32_t reg, uint32_t d)
{
    switch (base) {
    case TRAVA_BASE:  if (reg == 0) r_trava = d & 0x1F; break;
    case BOTOES_BASE: if (reg == 0) r_chamadas &= (uint8_t)~(d & 0x1F); break;   /* W1C */
    case MOTOR_BASE:
        if (reg == 0) r_duty = d > 100 ? 100 : (uint8_t)(d & 0x7F);
        else if (reg == 1) r_dir = d & 0x3;
        else if (reg == 2) r_freq = d & 0xFFFF;
        break;
    case PIO_HEX_BASE: r_hex = d & 0xFF; break;
    case LCD_BASE:    if (reg < 32) r_lcd[reg] = d & 0xFF; break;
    case JTAG_UART_0_BASE: if (reg == 0) putchar((int)(d & 0xFF)); break;
    case RS232_0_BASE: break;
    case ANDAR_BASE: case PORTA_BASE: case FUMACA_BASE: break;                   /* RO */
    default:
        fprintf(stderr, "stub: escrita em endereco desconhecido 0x%x\n", (unsigned)base);
    }
}
