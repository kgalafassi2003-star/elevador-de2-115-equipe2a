/*
 * ips_regs.h - Mapa de registradores MMIO dos IPs do elevador (Equipe 2A)
 * SR OPT028 - UTFPR 2026-2 - Variante 2A (Motor DC/PWM + 1 botao/andar)
 *
 * Os enderecos base vem do system.h gerado pelo BSP a partir do .sopcinfo
 * (nomes das instancias no Platform Designer: andar, trava, porta, fumaca,
 * motor, botoes, pio_hex). IORD/IOWR (io.h) recebem o NUMERO DO REGISTRADOR
 * (palavra de 32 bits): offset 0x04 => registrador 1, 0x08 => registrador 2.
 * IORD/IOWR usam ldwio/stwio, que ignoram a cache de dados (Nios II/e nao tem
 * cache, mas o codigo continua correto se o nucleo for trocado por /f).
 */
#ifndef IPS_REGS_H_
#define IPS_REGS_H_

#include <stdint.h>
#include "io.h"
#include "system.h"

/* ------------------------------------------------------- numeros de registrador */
#define REG_ANDAR_STATUS     0   /* 0x00  R    [4:0]  At..A4                     */
#define REG_TRAVA_CTRL       0   /* 0x00  R/W  [4:0]  Tt..T4 ('1' = travada)     */
#define REG_PORTA_STATUS     0   /* 0x00  R    [4:0]  Pt..P4 ('1' = aberta)      */
#define REG_FUMACA_STATUS    0   /* 0x00  R    [4:0]  Ft..F4                     */
#define REG_FUMACA_ALARME    1   /* 0x04  R    [0]    OR de STATUS               */
#define REG_MOTOR_DUTY       0   /* 0x00  R/W  [6:0]  0..100 %                   */
#define REG_MOTOR_DIR        1   /* 0x04  R/W  [1:0]  00/01/10                   */
#define REG_MOTOR_FREQ       2   /* 0x08  R/W  [15:0] Hz (reset 1000)            */
#define REG_BOTOES_CHAMADAS  0   /* 0x00  R/W1C [4:0] chamadas pendentes         */
#define REG_LCD_CHAR         0   /* 0x00..0x7C R/W [7:0] 32 caracteres (2 x 16)  */
#define REG_LCD_STATUS      32   /* 0x80  R    [0]    inicializacao concluida    */
#define REG_RS232_DATA       0   /* IP rs232 (University Program): dado          */
#define REG_RS232_CONTROL    1   /*   controle: [31:16] = espaco na FIFO de TX   */
#define REG_JTAG_DATA        0   /* IP JTAG UART: dado                           */
#define REG_JTAG_CONTROL     1   /*   controle: [31:16] = espaco na FIFO de TX   */

/* ----------------------------------------------------------------- constantes */
#define N_ANDARES        5
#define MASCARA_ANDARES  0x1Fu

#define MOTOR_PARADO     0x00u
#define MOTOR_SUBINDO    0x01u
#define MOTOR_DESCENDO   0x02u
#define MOTOR_DUTY_MIN   20u      /* RQ-EL-12: abaixo disso o IP trata como 0 */
#define MOTOR_DUTY_MAX   100u
#define MOTOR_FREQ_PADRAO 1000u

#define TRAVA_TODAS      0x1Fu    /* valor de reset do ip_trava */

/* ------------------------------------------------------------ acesso de leitura */
#define ANDAR_LE()        ((uint8_t)(IORD(ANDAR_BASE,  REG_ANDAR_STATUS)    & MASCARA_ANDARES))
#define PORTA_LE()        ((uint8_t)(IORD(PORTA_BASE,  REG_PORTA_STATUS)    & MASCARA_ANDARES))
#define FUMACA_LE()       ((uint8_t)(IORD(FUMACA_BASE, REG_FUMACA_STATUS)   & MASCARA_ANDARES))
#define FUMACA_ALARME()   ((uint8_t)(IORD(FUMACA_BASE, REG_FUMACA_ALARME)   & 0x01u))
#define TRAVA_LE()        ((uint8_t)(IORD(TRAVA_BASE,  REG_TRAVA_CTRL)      & MASCARA_ANDARES))
#define BOTOES_LE()       ((uint8_t)(IORD(BOTOES_BASE, REG_BOTOES_CHAMADAS) & MASCARA_ANDARES))
#define MOTOR_DUTY_LE()   ((uint8_t)(IORD(MOTOR_BASE,  REG_MOTOR_DUTY)      & 0x7Fu))
#define MOTOR_DIR_LE()    ((uint8_t)(IORD(MOTOR_BASE,  REG_MOTOR_DIR)       & 0x03u))
#define MOTOR_FREQ_LE()   ((uint16_t)(IORD(MOTOR_BASE, REG_MOTOR_FREQ)      & 0xFFFFu))

/* ------------------------------------------------------------ acesso de escrita */
#define TRAVA_ESCREVE(m)      IOWR(TRAVA_BASE,  REG_TRAVA_CTRL,      (m) & MASCARA_ANDARES)
#define BOTOES_LIMPA(m)       IOWR(BOTOES_BASE, REG_BOTOES_CHAMADAS, (m) & MASCARA_ANDARES) /* W1C */
#define MOTOR_DUTY_ESCREVE(d) IOWR(MOTOR_BASE,  REG_MOTOR_DUTY,      (d))
#define MOTOR_DIR_ESCREVE(d)  IOWR(MOTOR_BASE,  REG_MOTOR_DIR,       (d) & 0x03u)
#define MOTOR_FREQ_ESCREVE(f) IOWR(MOTOR_BASE,  REG_MOTOR_FREQ,      (f) & 0xFFFFu)
#define HEX_ESCREVE(bcd2)     IOWR(PIO_HEX_BASE, 0,                  (bcd2) & 0xFFu)
#ifdef LCD_BASE                     /* instancia "lcd" (ip_lcd) no Platform Designer */
#define LCD_ESCREVE(pos, c)   IOWR(LCD_BASE, REG_LCD_CHAR + (pos),   (uint8_t)(c))
#define LCD_PRONTO()          ((uint8_t)(IORD(LCD_BASE, REG_LCD_STATUS) & 0x01u))
#endif

/* Converte o bitmask de sensores de andar no numero do pavimento (0..4).
 * Retorna -1 se nenhum sensor estiver ativo (elevador entre andares) ou se
 * mais de um estiver ativo (falha de sensor). */
static inline int andar_de_mascara(uint8_t m)
{
    switch (m & MASCARA_ANDARES) {
        case 0x01: return 0;
        case 0x02: return 1;
        case 0x04: return 2;
        case 0x08: return 3;
        case 0x10: return 4;
        default:   return -1;
    }
}

#endif /* IPS_REGS_H_ */
