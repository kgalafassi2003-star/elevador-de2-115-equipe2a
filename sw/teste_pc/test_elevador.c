/*
 * test_elevador.c - Testes da FSM no PC com um modelo simples do poco.
 * Compilar e rodar (gcc):   make        (ou ver Makefile)
 *
 * O modelo move o carro conforme duty/direcao, gera os sensores A, e um
 * "passageiro" abre e fecha a porta quando a trava e liberada. As regras de
 * seguranca (RQ-EL-04, 05, 06, 12) sao conferidas em TODOS os passos de 1 ms.
 */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "elevador.h"

static elevador_t e;
static entradas_t in;
static saidas_t   out;
static uint32_t   t;
static double     pos;              /* posicao do carro em pavimentos (0..4) */
static double     janela;           /* meia largura do sensor de andar       */
static int        passageiro = 1;   /* abre/fecha a porta automaticamente    */
static uint8_t    porta_manual, porta_auto;
static int        t_porta = -1;
static uint8_t    ant_duty, ant_dir;
static uint32_t   t_ultimo_degrau, t_parado_desde;
static int        falhas, verificacoes;
static int        paradas[512], n_paradas;
static uint32_t   passos_violados;

#define CONFERE(c, ...) do { verificacoes++; if (!(c)) { falhas++; \
    printf("  FALHOU (t=%u ms, linha %d): ", (unsigned)t, __LINE__); \
    printf(__VA_ARGS__); printf("\n"); } } while (0)

static void violacao(const char *regra)
{
    if (passos_violados++ < 10)
        printf("  VIOLACAO %s em t=%u ms (estado %s, pos %.3f)\n", regra,
               (unsigned)t, elevador_nome_estado(e.estado), pos);
}

static uint8_t sensor_de(double p)
{
    int i;
    for (i = 0; i < 5; i++)
        if (fabs(p - i) <= janela)
            return (uint8_t)(1u << i);
    return 0;
}

static void reinicia(double p0)
{
    elevador_init(&e, 0);
    memset(&in, 0, sizeof in);
    memset(&out, 0, sizeof out);
    out.travas = 0x1F;
    t = 0; pos = p0; janela = 0.05;
    ant_duty = 0; ant_dir = DIR_PARADO;
    t_ultimo_degrau = 0; t_parado_desde = 0;
    passageiro = 1; porta_manual = porta_auto = 0; t_porta = -1; n_paradas = 0;
}

static void passo(void)
{
    estado_t antes = e.estado;
    int i, emergencia;

    t++;
    in.andar = sensor_de(pos);
    in.porta = porta_manual | porta_auto;
    emergencia = (in.porta != 0);
    elevador_passo(&e, &in, t, &out);
    in.botoes &= (uint8_t)~out.limpa_botoes;

    if (e.estado == EST_ABRINDO && antes != EST_ABRINDO && n_paradas < 512)
        paradas[n_paradas++] = e.andar_atual;

    /* ------------------------------------------- invariantes de seguranca */
    if (in.porta && out.duty)                     violacao("RQ-EL-05");
    if (e.estado == EST_MOVENDO && out.duty < 20) violacao("RQ-EL-12 cruzeiro < 20");
    if ((out.duty == 0) != (out.direcao == 0))    violacao("RQ-EL-12 direcao");
    if (out.direcao == 3)                         violacao("direcao 11");
    for (i = 0; i < 5; i++)
        if (!(out.travas & (1u << i)) && (out.duty || in.andar != (1u << i)))
            violacao("RQ-EL-04");
    if (e.estado == EST_ALARME && e.pendentes)    violacao("RQ-EL-06 fila");

    /* --------------------------------------- RQ-EL-14 (Errata E2) rampa PWM */
    if (out.duty != ant_duty) {
        int diff = (int)out.duty - (int)ant_duty;
        if (diff < 0) diff = -diff;
        if (!emergencia && diff > 10)
            violacao("RQ-EL-14 degrau > 10 pp");
        if (!emergencia && ant_duty > 0 && (t - t_ultimo_degrau) < 100u)
            violacao("RQ-EL-14 periodo < 100 ms");
        if (out.duty > 0 && !emergencia)
            t_ultimo_degrau = t;
    }
    if (ant_dir == DIR_PARADO && out.direcao != DIR_PARADO) {
        if ((t - t_parado_desde) < 500u)
            violacao("RQ-EL-14(c) ponte H < 500 ms");
    }
    if (out.duty == 0 && out.direcao == DIR_PARADO) {
        if (ant_duty != 0 || ant_dir != DIR_PARADO)
            t_parado_desde = t;
    }
    ant_duty = out.duty;
    ant_dir  = out.direcao;

    /* ------------------------------------------------------ poco e porta */
    if (out.duty >= 20) {
        double v = out.duty / 100.0 / 2000.0;     /* 1 andar em 2 s a 100 % */
        pos += (out.direcao == DIR_SUBINDO) ? v : -v;
    }
    if (pos < -0.2 || pos > 4.2)                  violacao("fim de curso");

    if (passageiro) {
        if (t_porta < 0 && e.estado == EST_ABRINDO && out.travas != 0x1F)
            t_porta = 0;
        if (t_porta >= 0) {
            t_porta++;
            if (t_porta == 300)  porta_auto = (uint8_t)(1u << e.andar_atual);
            if (t_porta == 1300) { porta_auto = 0; t_porta = -1; }
        }
    }
}

static void roda(int ms) { while (ms-- > 0) passo(); }

static int roda_ate(estado_t s, int max_ms)
{
    while (max_ms-- > 0) { passo(); if (e.estado == s) return 1; }
    return 0;
}

static int ocioso(int max_ms)
{
    while (max_ms-- > 0) {
        passo();
        if (e.estado == EST_IDLE && !e.pendentes && !in.botoes) return 1;
    }
    return 0;
}

static void chama(int andar) { in.botoes |= (uint8_t)(1u << andar); }

static void t_viagem_simples(void)
{
    estado_t seq[32]; int n = 0; estado_t ant;
    const estado_t esperado[] = { EST_CALCULANDO, EST_ACELERANDO, EST_MOVENDO,
        EST_DESACELERANDO, EST_ABRINDO, EST_PORTA_ABERTA, EST_FECHANDO, EST_IDLE };
    uint32_t t_fecha = 0, t_trava = 0; int i;

    printf("1. Viagem Terreo -> 3 (sequencia de estados da secao 6.1)\n");
    reinicia(0.0); roda(10);
    CONFERE(out.travas == 0x1F && out.duty == 0, "repouso: travado e parado");
    chama(3); ant = e.estado;
    for (i = 0; i < 30000; i++) {
        uint8_t porta_antes = in.porta;
        passo();
        if (porta_antes && !(porta_manual | porta_auto)) t_fecha = t;
        if (e.estado != ant) {
            if (e.estado == EST_FECHANDO) t_trava = t;
            if (n < 32) seq[n++] = e.estado;
            ant = e.estado;
            if (ant == EST_IDLE) break;
        }
    }
    CONFERE(n == 8, "numero de transicoes = %d", n);
    for (i = 0; i < 8 && i < n; i++)
        CONFERE(seq[i] == esperado[i], "transicao %d = %s", i, elevador_nome_estado(seq[i]));
    CONFERE(e.andar_atual == 3 && fabs(pos - 3) <= janela, "parou no 3 (pos %.3f)", pos);
    CONFERE(t_trava - t_fecha >= 2000, "porta fechada por %u ms", (unsigned)(t_trava - t_fecha));
    CONFERE(out.travas == 0x1F, "travado no fim");
}

static void t_scan(void)
{
    printf("2. Fila SCAN (RQ-EL-13)\n");
    reinicia(0.0); chama(4); CONFERE(roda_ate(EST_MOVENDO, 3000), "partiu");
    chama(2);
    CONFERE(ocioso(60000), "terminou");
    CONFERE(n_paradas == 2 && paradas[0] == 2 && paradas[1] == 4, "ordem 2,4");

    reinicia(2.0); roda(5); chama(3); CONFERE(roda_ate(EST_MOVENDO, 3000), "partiu");
    chama(0); chama(4); chama(1);
    CONFERE(ocioso(90000), "terminou");
    CONFERE(n_paradas == 4 && paradas[0] == 3 && paradas[1] == 4 &&
            paradas[2] == 1 && paradas[3] == 0, "ordem 3,4,1,0 (%d paradas)", n_paradas);

    reinicia(0.0); roda(5); chama(0);
    CONFERE(roda_ate(EST_ABRINDO, 100) && out.duty == 0, "chamada no proprio andar abre");
}

static void t_portas(void)
{
    double p;
    printf("3. Porta aberta impede e interrompe o movimento (RQ-EL-05)\n");
    reinicia(0.0); passageiro = 0; porta_manual = 1u << 4; chama(2); roda(3000);
    CONFERE(out.duty == 0 && fabs(pos) < 1e-9, "nao partiu com P4=1");
    CONFERE(e.estado == EST_CALCULANDO, "aguardando em CALCULANDO");
    porta_manual = 0; passageiro = 1;
    CONFERE(roda_ate(EST_MOVENDO, 3000), "partiu apos fechar");
    roda(700); porta_manual = 1u << 0; passo(); p = pos; roda(3000);
    CONFERE(out.duty == 0 && fabs(pos - p) < 1e-9, "parou no meio do caminho");
    porta_manual = 0;
    CONFERE(ocioso(30000) && e.andar_atual == 2, "retomou e chegou ao 2");
}

static void t_fumaca_movimento(void)
{
    printf("4. Fumaca durante o movimento (RQ-EL-06)\n");
    reinicia(0.0); chama(4); CONFERE(roda_ate(EST_MOVENDO, 3000), "partiu");
    while (pos < 1.4) passo();
    in.fumaca = 1u << 3; passo();
    CONFERE(e.estado == EST_ALARME && out.duty > 0 && out.direcao == DIR_SUBINDO,
            "completa o deslocamento no mesmo sentido");
    roda(6000);
    CONFERE(out.duty == 0 && fabs(pos - 2) <= janela, "parou no 2 (pos %.3f)", pos);
    CONFERE(out.travas == (0x1F & ~(1u << 2)), "liberou T2 (travas 0x%02x)", out.travas);
    chama(0); chama(4); roda(8000);
    CONFERE(out.duty == 0 && e.estado == EST_ALARME && !e.pendentes, "ignora chamadas");
    in.fumaca = 1u << 0; roda(500); CONFERE(e.estado == EST_ALARME, "outro sensor mantem");
    in.fumaca = 0; roda(10);
    CONFERE(e.estado == EST_IDLE && out.travas == 0x1F && out.duty == 0, "volta a IDLE");
    chama(4); CONFERE(ocioso(30000) && e.andar_atual == 4, "atende apos o alarme");
}

static void t_fumaca_parado(void)
{
    printf("5. Fumaca com o elevador parado, partindo e com porta aberta\n");
    reinicia(1.0); roda(5); in.fumaca = 1; roda(1000);
    CONFERE(out.duty == 0 && out.travas == (0x1F & ~(1u << 1)), "libera T1 sem mover");
    CONFERE(fabs(pos - 1) < 1e-9, "nao se moveu");
    in.fumaca = 0; roda(10); CONFERE(e.estado == EST_IDLE, "IDLE");

    reinicia(1.0); roda(5); chama(4); CONFERE(roda_ate(EST_ACELERANDO, 100), "partindo");
    roda(10); in.fumaca = 2; roda(3000);
    CONFERE(out.duty == 0 && fabs(pos - 1) <= janela, "fica no 1 (pos %.3f)", pos);

    reinicia(2.0); passageiro = 0; porta_manual = 1u << 2; roda(10); in.fumaca = 4; passo();
    CONFERE(out.travas == (0x1F & ~(1u << 2)), "nao retrava a porta aberta ao entrar no alarme");
    roda(1000);
    CONFERE(out.duty == 0 && out.travas == (0x1F & ~(1u << 2)), "mantem T2 liberada");
    porta_manual = 0; in.fumaca = 0; roda(10000);
    CONFERE(e.estado == EST_IDLE && out.travas == 0x1F, "fecha e volta a IDLE");
}

static void t_ultrapassagem_e_referencia(void)
{
    printf("6. Ultrapassagem do sensor e referencia entre andares (RQ-EL-03)\n");
    reinicia(0.0); janela = 0.004; chama(2);
    CONFERE(ocioso(60000), "terminou");
    CONFERE(fabs(pos - 2) <= janela, "reposicionou sobre o sensor (pos %.4f)", pos);

    reinicia(2.5); chama(4); CONFERE(ocioso(60000), "terminou");
    CONFERE(e.andar_atual == 4, "referenciou e chegou ao 4 (andar %d)", e.andar_atual);

    reinicia(1.5); in.fumaca = 1; roda(8000);
    CONFERE(e.estado == EST_ALARME && out.duty == 0 && sensor_de(pos), "alarme leva a um andar");
}

static void t_telemetria_lcd(void)
{
    uint8_t p[4]; char l1[17], l2[17];
    printf("7. Pacote da secao 7 (RQ-EL-09) e texto do LCD (RQ-EL-08)\n");
    reinicia(0.0); chama(4); CONFERE(roda_ate(EST_MOVENDO, 3000), "partiu");
    elevador_pacote(&e, &in, &out, p);
    CONFERE(p[0] == 0 && p[1] == 1 && p[2] == 0 && p[3] == 0, "%02x %02x %02x %02x", p[0], p[1], p[2], p[3]);
    elevador_lcd(&e, &in, &out, l1, l2);
    CONFERE(!strcmp(l1, "Andar:0 SUBINDO "), "l1='%s'", l1);
    CONFERE(!strcmp(l2, "Chamadas: ----4 "), "l2='%s'", l2);
    porta_manual = 0x05; passo(); elevador_pacote(&e, &in, &out, p);
    CONFERE(p[1] == 0 && p[2] == 0x05 && p[3] == 0x00, "bloqueio sem falsa fumaca: %02x %02x %02x", p[1], p[2], p[3]);
    elevador_lcd(&e, &in, &out, l1, l2);
    CONFERE(!strcmp(l2, "BLOQ PORTA:T-2--"), "l2='%s'", l2);
    porta_manual = 0; in.fumaca = 0x12; passo(); elevador_pacote(&e, &in, &out, p);
    CONFERE(p[3] == (0x80 | 0x12), "byte3=%02x", p[3]);
    elevador_lcd(&e, &in, &out, l1, l2);
    CONFERE(!strcmp(l2, "FUMACA! F:-1--4 "), "l2='%s'", l2);
    reinicia(4.0); chama(0); CONFERE(roda_ate(EST_MOVENDO, 3000), "descendo");
    elevador_lcd(&e, &in, &out, l1, l2);
    CONFERE(!strcmp(l1, "Andar:4 DESCENDO"), "l1='%s'", l1);
}

static void t_aleatorio(void)
{
    int s, i, ok = 1;
    printf("8. 200 sequencias aleatorias de chamadas, portas e fumaca\n");
    for (s = 1; s <= 200; s++) {
        srand((unsigned)s);
        reinicia((rand() % 4001) / 1000.0);
        for (i = 0; i < 40000; i++) {
            if (rand() % 900 == 0)   chama(rand() % 5);
            if (rand() % 4000 == 0)  porta_manual = (uint8_t)(1u << (rand() % 5));
            if (rand() % 700 == 0)   porta_manual = 0;
            if (rand() % 12000 == 0) in.fumaca = (uint8_t)(1u << (rand() % 5));
            if (rand() % 2000 == 0)  in.fumaca = 0;
            passo();
        }
        porta_manual = 0; in.fumaca = 0;
        if (!ocioso(120000)) {
            ok = 0;
            printf("  semente %d travou em %s (pos %.3f)\n", s, elevador_nome_estado(e.estado), pos);
        }
    }
    CONFERE(ok, "todas as chamadas devem ser atendidas depois das perturbacoes");
}

int main(void)
{
    t_viagem_simples();
    t_scan();
    t_portas();
    t_fumaca_movimento();
    t_fumaca_parado();
    t_ultrapassagem_e_referencia();
    t_telemetria_lcd();
    t_aleatorio();
    CONFERE(passos_violados == 0, "%u violacoes de seguranca", (unsigned)passos_violados);
    printf("-----------------------------------------\n");
    printf("%d verificacoes, %d falha(s)\n", verificacoes, falhas);
    return falhas ? 1 : 0;
}
