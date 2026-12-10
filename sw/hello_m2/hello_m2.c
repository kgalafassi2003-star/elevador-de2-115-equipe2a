/*
 * hello_m2.c - Marco M2 (SoftCore): Hello World no Nios II/e via JTAG UART
 *              + autoteste MMIO dos 6 IPs customizados do elevador.
 * SR OPT028 - UTFPR 2026-2 - Equipe 2A (Motor DC/PWM + 1 botao por andar)
 *
 * Saida esperada no console (nios2-terminal ou aba "Nios II Console"):
 *   Hello World! Nios II/e ...
 *   [ip_trava] ... OK
 *   ...
 *   RESULTADO: n/n testes OK
 *   monitor: andar=... portas=... fumaca=... chamadas=...
 *
 * Usa apenas alt_putstr/alt_printf (sys/alt_stdio.h), compativeis com a
 * "small C library" do BSP; alt_printf aceita %x, %s e %c.
 *
 * Seguranca: o teste NAO liga o motor. DIRECAO so e escrita com 01/10 se
 * TESTE_DIRECAO_MOTOR for definido (use apenas sem a ponte H conectada).
 */
#include <stdint.h>
#include "system.h"
#include "sys/alt_stdio.h"
#include "unistd.h"
#include "ips_regs.h"

#ifndef CICLOS_MONITOR          /* no kit: monitor infinito */
#define CICLOS_MONITOR 0        /* 0 = infinito */
#endif

static unsigned testes = 0, falhas = 0;

static void confere(const char *ip, const char *nome, uint32_t lido, uint32_t esperado)
{
    testes++;
    if (lido == esperado) {
        alt_printf("  [%s] %s = 0x%x  OK\n", ip, nome, lido);
    } else {
        falhas++;
        alt_printf("  [%s] %s = 0x%x  FALHOU (esperado 0x%x)\n", ip, nome, lido, esperado);
    }
}

static void imprime_dec(unsigned v)        /* alt_printf nao tem %d */
{
    char buf[10];
    int i = 0;
    do { buf[i++] = (char)('0' + v % 10u); v /= 10u; } while (v && i < 10);
    while (i) alt_putchar(buf[--i]);
}

static void mostra_mascara(const char *nome, uint8_t m)
{
    char s[6];
    int i;
    for (i = 0; i < N_ANDARES; i++)           /* ordem T 1 2 3 4 */
        s[i] = (m & (1u << i)) ? '1' : '0';
    s[N_ANDARES] = '\0';
    alt_printf("%s[T1234]=%s ", nome, s);
}

int main(void)
{
    alt_putstr("\n\n==============================================================\n");
    alt_putstr(" Hello World! Nios II/e - Controlador de Elevador (Equipe 2A)\n");
    alt_putstr(" SR OPT028 - UTFPR 2026-2 - Marco M2: SoftCore\n");
    alt_putstr("==============================================================\n");
    alt_printf(" sysid = 0x%x | RAM on-chip @ 0x%x\n",
               (unsigned)IORD(SYSID_QSYS_0_BASE, 0), (unsigned)ONCHIP_MEMORY2_0_BASE);
    alt_printf(" IPs: andar@0x%x trava@0x%x porta@0x%x\n",
               (unsigned)ANDAR_BASE, (unsigned)TRAVA_BASE, (unsigned)PORTA_BASE);
    alt_printf("      fumaca@0x%x motor@0x%x botoes@0x%x\n\n",
               (unsigned)FUMACA_BASE, (unsigned)MOTOR_BASE, (unsigned)BOTOES_BASE);

    /* ------------------------------------------------ ip_trava (R/W) */
    alt_putstr("Autoteste dos registradores Avalon-MM:\n");
    confere("ip_trava", "CTRL (reset)", TRAVA_LE(), TRAVA_TODAS);
    TRAVA_ESCREVE(0x15);
    confere("ip_trava", "CTRL <- 0x15", TRAVA_LE(), 0x15);
    TRAVA_ESCREVE(0x0A);
    confere("ip_trava", "CTRL <- 0x0A", TRAVA_LE(), 0x0A);
    TRAVA_ESCREVE(TRAVA_TODAS);                 /* volta ao estado seguro */
    confere("ip_trava", "CTRL <- 0x1F", TRAVA_LE(), TRAVA_TODAS);

    /* ------------------------------------------- ip_motor_pwm (R/W) */
    confere("ip_motor_pwm", "FREQUENCIA (reset)", MOTOR_FREQ_LE(), MOTOR_FREQ_PADRAO);
    confere("ip_motor_pwm", "DIRECAO (reset)", MOTOR_DIR_LE(), MOTOR_PARADO);
    MOTOR_DUTY_ESCREVE(50);
    confere("ip_motor_pwm", "DUTY <- 50", MOTOR_DUTY_LE(), 50);
    MOTOR_DUTY_ESCREVE(150);
    confere("ip_motor_pwm", "DUTY <- 150 (satura)", MOTOR_DUTY_LE(), 100);
    MOTOR_FREQ_ESCREVE(2000);
    confere("ip_motor_pwm", "FREQUENCIA <- 2000", MOTOR_FREQ_LE(), 2000);
    MOTOR_FREQ_ESCREVE(MOTOR_FREQ_PADRAO);
#ifdef TESTE_DIRECAO_MOTOR
    MOTOR_DIR_ESCREVE(MOTOR_SUBINDO);
    confere("ip_motor_pwm", "DIRECAO <- 01", MOTOR_DIR_LE(), MOTOR_SUBINDO);
    MOTOR_DIR_ESCREVE(MOTOR_DESCENDO);
    confere("ip_motor_pwm", "DIRECAO <- 10", MOTOR_DIR_LE(), MOTOR_DESCENDO);
#endif
    MOTOR_DIR_ESCREVE(MOTOR_PARADO);
    MOTOR_DUTY_ESCREVE(0);
    confere("ip_motor_pwm", "DUTY <- 0", MOTOR_DUTY_LE(), 0);

    /* --------------------------------------------- ip_botoes (W1C) */
    BOTOES_LIMPA(MASCARA_ANDARES);
    confere("ip_botoes", "CHAMADAS apos W1C 0x1F", BOTOES_LE(), 0);

    /* ---------------------------- IPs somente leitura (valor atual) */
    alt_printf("  [ip_andar]  STATUS = 0x%x\n", ANDAR_LE());
    alt_printf("  [ip_porta]  STATUS = 0x%x\n", PORTA_LE());
    alt_printf("  [ip_fumaca] STATUS = 0x%x  ALARME = 0x%x\n", FUMACA_LE(), FUMACA_ALARME());

    /* ------------------------------------------------ displays HEX e LCD */
    HEX_ESCREVE(0x02);                          /* "02" = marco M2 */
#ifdef LCD_BASE
    {
        static const char l1[] = "M2: Autoteste OK";
        static const char l2[] = "Nios II + 7 IPs ";
        int i;
        for (i = 0; i < 16; i++) {
            LCD_ESCREVE(i, l1[i]);
            LCD_ESCREVE(16 + i, l2[i]);
        }
        alt_printf("  [ip_lcd]    STATUS = 0x%x (ativo @ 0x%x)\n",
                   (unsigned)LCD_PRONTO(), (unsigned)LCD_BASE);
    }
#endif

    alt_putstr("\nRESULTADO: ");
    imprime_dec(testes - falhas);
    alt_putchar('/');
    imprime_dec(testes);
    alt_printf(" testes OK%s\n\n", falhas ? "  <-- VERIFICAR" : "");

    /* ------------------------------------------ monitor a cada 500 ms */
    alt_putstr("Monitor (imprime quando algum sensor/botao muda):\n");
    {
        uint32_t anterior = 0xFFFFFFFFu, atual;
        unsigned n = 0;
        while (CICLOS_MONITOR == 0 || n < CICLOS_MONITOR) {
            uint8_t a = ANDAR_LE(), p = PORTA_LE(), f = FUMACA_LE(), b = BOTOES_LE();
            int andar = andar_de_mascara(a);
            atual = ((uint32_t)a) | ((uint32_t)p << 8) | ((uint32_t)f << 16) | ((uint32_t)b << 24);
            if (atual != anterior) {
                mostra_mascara("andar", a);
                mostra_mascara("portas", p);
                mostra_mascara("fumaca", f);
                mostra_mascara("chamadas", b);
                alt_printf("alarme=%c\n", FUMACA_ALARME() ? '1' : '0');
                anterior = atual;
            }
            /* HEX0 = andar detectado (apaga se nenhum/varios); HEX1 = 0 */
            HEX_ESCREVE(andar >= 0 ? (uint32_t)andar : 0x0Fu);
            usleep(500000);
            n++;
        }
    }
    return 0;
}
