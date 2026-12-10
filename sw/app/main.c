/*
 * main.c - Firmware final do controlador de elevador no Nios II/e
 * SR OPT028 - UTFPR 2026-2 - Equipe 2A (Motor DC/PWM + 1 botao por andar)
 *
 * Laco principal (secao 6.2 da especificacao), sem nenhum bloqueio:
 *     le_sensores(); elevador_passo(); aciona_atuadores();
 *     atualiza_ihm(); envia_telemetria();
 *
 * Usa somente o HAL do Nios II. Base de tempo: timer_0 (sys_clk de 1 ms).
 * Mensagens de depuracao vao para a JTAG UART sem bloquear: se nao houver
 * nios2-terminal aberto, os caracteres sao descartados e o elevador continua.
 */
#include <stdint.h>
#include <string.h>
#include "system.h"
#include "io.h"
#include "sys/alt_alarm.h"
#include "unistd.h"
#include "ips_regs.h"
#include "elevador.h"

#ifndef LCD_BASE
#warning "LCD_BASE ausente no system.h: SoC sem ip_lcd. O requisito RQ-EL-08 NAO sera atendido."
#endif

#define TELEMETRIA_MS  480u      /* RQ-EL-09: no maximo 500 ms entre pacotes */

static void log_str(const char *s)
{
    while (*s) {
        if ((IORD(JTAG_UART_0_BASE, REG_JTAG_CONTROL) >> 16) == 0)
            return;                                  /* sem espaco: descarta */
        IOWR(JTAG_UART_0_BASE, REG_JTAG_DATA, (uint8_t)*s++);
    }
}

static void log_estado(const elevador_t *e)
{
    char andar[] = " andar ?\n";

    if (e->posicao_conhecida)
        andar[7] = (char)('0' + e->andar_atual);
    log_str("[FSM] ");
    log_str(elevador_nome_estado(e->estado));
    log_str(andar);
}

static void log_chamadas(uint8_t limpa_botoes)
{
    int i;
    char msg[] = "[BTN] Chamada pavimento 0\n";

    for (i = 0; i < N_ANDARES; i++) {
        if (limpa_botoes & (1u << i)) {
            msg[24] = (char)('0' + i);
            log_str(msg);
        }
    }
}

/* RQ-EL-14 (Errata E2): registro de duty e direcao no terminal de depuracao */
static void log_pwm(uint8_t direcao, uint8_t duty)
{
    char buf[16];
    const char *d = (direcao == DIR_SUBINDO)  ? "01(SUBINDO)" :
                    (direcao == DIR_DESCENDO) ? "10(DESCENDO)" : "00(PARADO)";
    unsigned v = duty;
    int i = 0;

    log_str("[PWM] DIRECAO=");
    log_str(d);
    log_str(" DUTY=");
    if (v >= 100u) {
        buf[i++] = '1';
        buf[i++] = '0';
        buf[i++] = '0';
    } else {
        if (v >= 10u)
            buf[i++] = (char)('0' + (v / 10u));
        buf[i++] = (char)('0' + (v % 10u));
    }
    buf[i++] = '%';
    buf[i++] = '\n';
    buf[i] = '\0';
    log_str(buf);
}

static uint32_t agora_ms(void)
{
    return (uint32_t)alt_nticks() * (1000u / alt_ticks_per_second());
}

static void le_sensores(entradas_t *in)
{
    in->andar  = ANDAR_LE();
    in->porta  = PORTA_LE();
    in->fumaca = FUMACA_LE();
    in->botoes = BOTOES_LE();
}

static void aciona_atuadores(const saidas_t *out)
{
    if (out->limpa_botoes)
        BOTOES_LIMPA(out->limpa_botoes);
    if (out->duty) {                     /* trava antes de movimentar */
        TRAVA_ESCREVE(out->travas);
        MOTOR_DIR_ESCREVE(out->direcao);
        MOTOR_DUTY_ESCREVE(out->duty);
    } else {                             /* para antes de destravar */
        MOTOR_DUTY_ESCREVE(0);
        MOTOR_DIR_ESCREVE(DIR_PARADO);
        TRAVA_ESCREVE(out->travas);
    }
}

/* RQ-EL-07 (HEX1..HEX0 em BCD) e RQ-EL-08 (LCD 16x2) */
static void atualiza_ihm(const elevador_t *e, const entradas_t *in,
                         const saidas_t *out)
{
    /* BCD de 2 digitos: "00".."04"; apagado enquanto a posicao e desconhecida */
    HEX_ESCREVE(e->posicao_conhecida ? e->andar_atual : 0xFFu);

#ifdef LCD_BASE
    {
        static char mostrado[32];
        char l1[17], l2[17];
        int i;

        elevador_lcd(e, in, out, l1, l2);
        for (i = 0; i < 32; i++) {
            char c = (i < 16) ? l1[i] : l2[i - 16];
            if (c != mostrado[i]) {
                LCD_ESCREVE(i, c);
                mostrado[i] = c;
            }
        }
    }
#else
    (void)in;
    (void)out;
#endif
}

/* RQ-EL-09: pacote de 4 bytes a cada mudanca e no maximo a cada 500 ms */
static void envia_telemetria(const elevador_t *e, const entradas_t *in,
                             const saidas_t *out, int mudou_estado,
                             uint32_t agora)
{
    static uint8_t ultimo[4];
    static uint32_t t_ultimo;
    static int pendente = 1;
    uint8_t pkt[4];
    int i;

    elevador_pacote(e, in, out, pkt);
    if (mudou_estado || memcmp(pkt, ultimo, 4) != 0 ||
        agora - t_ultimo >= TELEMETRIA_MS)
        pendente = 1;
    if (!pendente)
        return;
    /* so envia o pacote inteiro; sem espaco, tenta na proxima volta */
    if ((IORD(RS232_0_BASE, REG_RS232_CONTROL) >> 16) < 4u)
        return;
    for (i = 0; i < 4; i++)
        IOWR(RS232_0_BASE, REG_RS232_DATA, pkt[i]);
    memcpy(ultimo, pkt, 4);
    t_ultimo = agora;
    pendente = 0;
}

int main(void)
{
    elevador_t e;
    entradas_t in;
    saidas_t out;

    /* estado seguro antes de qualquer outra coisa */
    MOTOR_DUTY_ESCREVE(0);
    MOTOR_DIR_ESCREVE(DIR_PARADO);
    TRAVA_ESCREVE(TRAVA_TODAS);
    BOTOES_LIMPA(MASCARA_ANDARES);

    log_str("\nElevador 2A - firmware final (SCAN + RQ-EL-14 PWM ramp)\n");

    if (alt_ticks_per_second() == 0 || alt_ticks_per_second() > 1000) {
        log_str("ERRO: configure sys_clk_timer = timer_0 no BSP\n");
        for (;;)
            ;                            /* permanece parado e travado */
    }

    elevador_init(&e, agora_ms());

    {
        uint8_t ant_duty = 0xFFu, ant_dir = 0xFFu, ant_travas = TRAVA_TODAS;
        uint8_t ant_porta = 0u;
        for (;;) {
            estado_t anterior = e.estado;
            uint32_t agora = agora_ms();

            le_sensores(&in);
            elevador_passo(&e, &in, agora, &out);
            aciona_atuadores(&out);
            atualiza_ihm(&e, &in, &out);
            envia_telemetria(&e, &in, &out, e.estado != anterior, agora);
            if (out.limpa_botoes)
                log_chamadas(out.limpa_botoes);
            if (e.estado != anterior) {
                if (e.estado == EST_ALARME)
                    log_str("[ALARME] FUMACA DETECTADA! Indo para um pavimento.\n");
                else if (anterior == EST_ALARME)
                    log_str("[ALARME] Fumaca encerrada. Retornando a IDLE.\n");
                else if (e.estado == EST_ACELERANDO && out.duty == 0)
                    log_str("[PWM] Aguardando 500 ms (protecao ponte H)...\n");
                log_estado(&e);
            }
            if ((in.porta & MASCARA_ANDARES) && !ant_porta &&
                (anterior == EST_ACELERANDO || anterior == EST_MOVENDO)) {
                log_str("[SEG] Porta aberta em movimento! Parando.\n");
            }
            ant_porta = in.porta & MASCARA_ANDARES;
            if (out.travas != ant_travas && out.travas != TRAVA_TODAS) {
                char msg[] = "[FSM] Pavimento 0: trava liberada.\n";
                msg[16] = (char)('0' + e.andar_atual);
                log_str(msg);
            }
            ant_travas = out.travas;
            if (out.duty != ant_duty || out.direcao != ant_dir) {
                log_pwm(out.direcao, out.duty);
                ant_duty = out.duty;
                ant_dir = out.direcao;
            }
            usleep(1000);
        }
    }
    return 0;
}
