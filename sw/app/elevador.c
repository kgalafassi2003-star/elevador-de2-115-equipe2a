/*
 * elevador.c - FSM do controlador de elevador (C99, sem acesso a hardware)
 * SR OPT028 - UTFPR 2026-2 - Equipe 2A (Motor DC/PWM + 1 botao por andar)
 *
 * Requisitos tratados aqui: RQ-EL-01, 03, 04, 05, 06, 07*, 08*, 09*, 12, 13
 * (* o texto do LCD e o pacote sao montados aqui; a escrita e feita em main.c)
 */
#include <string.h>
#include "elevador.h"

#define MASCARA   0x1Fu
#define N_PAV     5

static uint8_t bit(int i)
{
    return (uint8_t)(1u << i);
}

int elevador_andar_de_mascara(uint8_t m)
{
    switch (m & MASCARA) {
        case 0x01: return 0;
        case 0x02: return 1;
        case 0x04: return 2;
        case 0x08: return 3;
        case 0x10: return 4;
        default:   return -1;        /* entre andares ou falha de sensor */
    }
}

static int no_andar(const entradas_t *in, int andar)
{
    return andar >= 0 && (in->andar & MASCARA) == bit(andar);
}

static int sensor_em_falha(const entradas_t *in)
{
    uint8_t m = in->andar & MASCARA;
    return (m & (uint8_t)(m - 1u)) != 0;          /* mais de um bit ativo */
}

static void muda(elevador_t *e, estado_t s, uint32_t agora)
{
    e->estado = s;
    e->t_estado = agora;
    e->janela_estavel = 0;
    e->janela_fechada = 0;
}

static void para_motor(elevador_t *e, uint32_t agora)
{
    if (e->duty != 0) {
        e->duty = 0;
        e->t_parado = agora;
    }
}

/* Inicia um deslocamento: o motor parte da rampa em ACELERANDO */
static void parte(elevador_t *e, uint8_t direcao, int destino, uint8_t alvo,
                  uint32_t agora)
{
    e->direcao = direcao;
    e->destino = (int8_t)destino;
    e->duty_alvo = alvo;
    e->duty = 0;
    e->referenciando = (uint8_t)(destino < 0);
    if (alvo == DUTY_NOMINAL)
        e->sentido_scan = (direcao == DIR_SUBINDO) ? 1 : -1;
    muda(e, EST_ACELERANDO, agora);
}

static uint8_t sentido_oposto(uint8_t d)
{
    return (d == DIR_SUBINDO) ? DIR_DESCENDO : DIR_SUBINDO;
}

/* Sentido usado para procurar um pavimento quando a posicao e incerta */
static uint8_t sentido_de_busca(const elevador_t *e)
{
    return (e->posicao_conhecida && e->andar_atual == 0) ? DIR_SUBINDO
                                                         : DIR_DESCENDO;
}

static void rampa_sobe(elevador_t *e, uint32_t agora)
{
    if (e->duty == 0) {
        /* RQ-EL-14(c): duty=0 e DIRECAO=00 por >= 500 ms antes de partir/inverter */
        if (agora - e->t_parado < PAUSA_HBRIDGE_MS)
            return;
        /* Primeiro degrau (<= 10 pp, >= 100 ms se houve rampa recente) */
        if (agora - e->t_rampa < ACEL_PERIODO_MS && e->t_rampa != 0)
            return;
        e->duty = ACEL_PASSO;
        e->t_rampa = agora;
    } else if (agora - e->t_rampa >= ACEL_PERIODO_MS) {
        e->t_rampa = agora;
        e->duty = (uint8_t)(e->duty + ACEL_PASSO);
    }
    if (e->duty > e->duty_alvo)
        e->duty = e->duty_alvo;
}

static void rampa_desce(elevador_t *e, uint32_t agora)
{
    if (e->duty == 0 || agora - e->t_rampa < DESACEL_PERIODO_MS)
        return;
    e->t_rampa = agora;
    if (e->duty > DESACEL_PASSO)
        e->duty = (uint8_t)(e->duty - DESACEL_PASSO);
    else
        para_motor(e, agora);
}

static void inicia_desaceleracao(elevador_t *e, uint32_t agora)
{
    if (e->duty == 0)
        e->t_parado = agora;
    if (agora - e->t_rampa > DESACEL_PERIODO_MS)
        e->t_rampa = agora - DESACEL_PERIODO_MS; /* 1.o degrau imediato se ja passou >= 105 ms */
    muda(e, EST_DESACELERANDO, agora);
}

int elevador_scan(uint8_t pendentes, int andar, int8_t *sentido)
{
    int volta, i;

    if ((pendentes & MASCARA) == 0)
        return -1;
    if (pendentes & bit(andar))
        return andar;
    for (volta = 0; volta < 2; volta++) {
        if (*sentido >= 0) {
            for (i = andar + 1; i < N_PAV; i++)
                if (pendentes & bit(i)) return i;
        } else {
            for (i = andar - 1; i >= 0; i--)
                if (pendentes & bit(i)) return i;
        }
        *sentido = (*sentido >= 0) ? -1 : 1;      /* inverte o sentido */
    }
    return -1;
}

/* SCAN durante o movimento: atende uma chamada nova que esteja no caminho */
static void atende_no_caminho(elevador_t *e)
{
    int i;

    if (e->destino < 0 || e->duty_alvo != DUTY_NOMINAL)
        return;
    if (e->direcao == DIR_SUBINDO) {
        for (i = e->andar_atual + 1; i < e->destino; i++)
            if (e->pendentes & bit(i)) { e->destino = (int8_t)i; return; }
    } else {
        for (i = e->andar_atual - 1; i > e->destino; i--)
            if (e->pendentes & bit(i)) { e->destino = (int8_t)i; return; }
    }
}

/* ------------------------------------------------------------------ estados */
static void st_idle(elevador_t *e, const entradas_t *in, uint32_t agora)
{
    int a = elevador_andar_de_mascara(in->andar);

    para_motor(e, agora);
    e->direcao = DIR_PARADO;
    if (a >= 0 && (in->porta & bit(a)))
        muda(e, EST_PORTA_ABERTA, agora);
    else if (e->pendentes)
        muda(e, EST_CALCULANDO, agora);
}

static void st_calculando(elevador_t *e, const entradas_t *in, uint32_t agora)
{
    int a = elevador_andar_de_mascara(in->andar);
    int d;

    if (e->pendentes == 0) {
        muda(e, EST_IDLE, agora);
        return;
    }
    if (a >= 0 && (e->pendentes & bit(a))) {      /* chamada no proprio andar */
        e->pendentes &= (uint8_t)~bit(a);
        muda(e, EST_ABRINDO, agora);
        return;
    }
    if (in->porta || sensor_em_falha(in))         /* RQ-EL-05: aguarda */
        return;
    if (a < 0) {                                  /* entre andares */
        if (e->posicao_conhecida) {
            int pos = 2 * (int)e->andar_atual + (int)e->lado;
            int ref_andar = (int)e->andar_atual;
            d = elevador_scan(e->pendentes, ref_andar, &e->sentido_scan);
            if (d < 0) {
                muda(e, EST_IDLE, agora);
            } else if (2 * d == pos) {
                parte(e, (e->lado > 0) ? DIR_DESCENDO : DIR_SUBINDO, d, DUTY_APROXIMACAO, agora);
            } else {
                parte(e, (2 * d > pos) ? DIR_SUBINDO : DIR_DESCENDO, d, DUTY_NOMINAL, agora);
            }
        } else {
            parte(e, sentido_de_busca(e), -1, DUTY_APROXIMACAO, agora);
        }
        return;
    }
    d = elevador_scan(e->pendentes, a, &e->sentido_scan);
    if (d < 0)
        muda(e, EST_IDLE, agora);
    else
        parte(e, (d > a) ? DIR_SUBINDO : DIR_DESCENDO, d, DUTY_NOMINAL, agora);
}

/* ACELERANDO e MOVENDO */
static void st_em_movimento(elevador_t *e, const entradas_t *in, uint32_t agora)
{
    int a = elevador_andar_de_mascara(in->andar);

    if (e->destino < 0 && a >= 0)                 /* referencia: 1.o sensor */
        e->destino = (int8_t)a;
    /* fim de curso: nunca passar do 4.o andar nem do Terreo */
    if ((e->direcao == DIR_SUBINDO && (a == N_PAV - 1 ||
         (e->posicao_conhecida && e->andar_atual == N_PAV - 1 && e->lado > 0))) ||
        (e->direcao == DIR_DESCENDO && (a == 0 ||
         (e->posicao_conhecida && e->andar_atual == 0 && e->lado < 0)))) {
        e->destino = (int8_t)e->andar_atual;
        inicia_desaceleracao(e, agora);
        return;
    }

    if (no_andar(in, e->destino)) {               /* RQ-EL-03 */
        inicia_desaceleracao(e, agora);
        return;
    }
    if (in->porta) {                              /* RQ-EL-05: interrompe */
        para_motor(e, agora);
        if (e->estado == EST_MOVENDO)
            muda(e, EST_ACELERANDO, agora);       /* retoma com nova rampa */
        return;
    }
    atende_no_caminho(e);
    if (e->estado == EST_ACELERANDO) {
        rampa_sobe(e, agora);
        if (e->duty >= e->duty_alvo)
            muda(e, EST_MOVENDO, agora);
    }
}

static void st_desacelerando(elevador_t *e, const entradas_t *in, uint32_t agora)
{
    if (in->porta)
        para_motor(e, agora);
    else
        rampa_desce(e, agora);
    if (e->duty != 0)
        return;

    if (no_andar(in, e->destino)) {
        if (!e->janela_estavel) {
            e->janela_estavel = 1;
            e->t_estavel = agora;
        } else if (agora - e->t_estavel >= SENSOR_ESTAVEL_MS) {
            uint8_t chamado = e->pendentes & bit(e->destino);
            e->pendentes &= (uint8_t)~bit(e->destino);
            e->direcao = DIR_PARADO;
            if (e->referenciando && !chamado)
                muda(e, EST_IDLE, agora);         /* so recuperou a posicao */
            else
                muda(e, EST_ABRINDO, agora);
        }
    } else {
        e->janela_estavel = 0;
        if (!in->porta && agora - e->t_parado >= REPOSICIONA_MS) {
            uint8_t ref = e->referenciando;       /* passou do sensor: volta */
            parte(e, sentido_oposto(e->direcao), e->destino,
                  DUTY_APROXIMACAO, agora);
            e->referenciando = ref;
        }
    }
}

static void st_abrindo(elevador_t *e, const entradas_t *in, uint32_t agora)
{
    e->pendentes &= (uint8_t)~bit(e->andar_atual);
    if (in->porta & bit(e->andar_atual))
        muda(e, EST_PORTA_ABERTA, agora);
}

static void st_porta_aberta(elevador_t *e, const entradas_t *in, uint32_t agora)
{
    if (e->pendentes & bit(e->andar_atual)) {     /* rechamada: reinicia 2 s */
        e->pendentes &= (uint8_t)~bit(e->andar_atual);
        e->janela_fechada = 0;
    }
    if (in->porta) {
        e->janela_fechada = 0;
    } else if (!e->janela_fechada) {
        e->janela_fechada = 1;
        e->t_fechada = agora;
    } else if (agora - e->t_fechada >= PORTA_FECHADA_MS) {
        muda(e, EST_FECHANDO, agora);
    }
}

static void st_fechando(elevador_t *e, const entradas_t *in, uint32_t agora)
{
    if (no_andar(in, e->andar_atual) &&
        ((in->porta | e->pendentes) & bit(e->andar_atual))) {
        muda(e, EST_ABRINDO, agora);              /* reabriu ou rechamou */
        return;
    }
    if (in->porta)
        e->t_estado = agora;                      /* exige T='1' e P='0' */
    else if (agora - e->t_estado >= TRAVAMENTO_MS)
        muda(e, e->pendentes ? EST_CALCULANDO : EST_IDLE, agora);
}

/* RQ-EL-06: entrada no alarme, a partir de qualquer estado */
static void entra_alarme(elevador_t *e, const entradas_t *in, uint32_t agora)
{
    int a = elevador_andar_de_mascara(in->andar);

    e->pendentes = 0;
    e->alarme_parando = 0;
    e->referenciando = 0;
    e->duty_alvo = DUTY_APROXIMACAO;
    if (a >= 0) {
        e->destino = (int8_t)a;                   /* pavimento mais proximo */
        if (agora - e->t_rampa > DESACEL_PERIODO_MS)
            e->t_rampa = agora - DESACEL_PERIODO_MS;
        if (e->duty == 0)
            e->t_parado = agora;
    } else if (e->estado == EST_DESACELERANDO && e->destino >= 0) {
        /* Ja desacelerando para um pavimento: continua parando sem re-acelerar */
        if (agora - e->t_rampa > DESACEL_PERIODO_MS)
            e->t_rampa = agora - DESACEL_PERIODO_MS;
    } else if (e->posicao_conhecida &&
               ((e->direcao == DIR_DESCENDO && e->andar_atual == 0 && e->lado <= 0) ||
                (e->direcao == DIR_SUBINDO && e->andar_atual == N_PAV - 1 && e->lado >= 0))) {
        /* Fim de curso atingido fora do sensor: para e reposiciona de volta */
        e->destino = (int8_t)e->andar_atual;
        if (agora - e->t_rampa > DESACEL_PERIODO_MS)
            e->t_rampa = agora - DESACEL_PERIODO_MS;
    } else {
        e->destino = -1;                          /* segue ate o proximo */
        if (e->direcao == DIR_PARADO)
            e->direcao = sentido_de_busca(e);
    }
    if (a >= 0 && e->duty == 0 && e->estado != EST_DESACELERANDO) {
        e->direcao = DIR_PARADO;                  /* ja estava parado no andar: */
        muda(e, EST_ALARME, agora);               /* libera sem retravar        */
        e->alarme_parando = 1;
        return;
    }
    muda(e, EST_ALARME, agora);
}

static void st_alarme(elevador_t *e, const entradas_t *in, uint32_t agora)
{
    int a = elevador_andar_de_mascara(in->andar);

    e->pendentes = 0;                             /* nao atende chamadas */

    if (e->alarme_parando) {                      /* parado no pavimento */
        if (!in->fumaca) {
            e->alarme_parando = 0;
            muda(e, EST_IDLE, agora);             /* F='0' em todos */
        }
        return;
    }

    if (e->destino < 0) {                         /* (a) ate o pavimento */
        if (a >= 0) {
            e->destino = (int8_t)a;
            if (agora - e->t_rampa > DESACEL_PERIODO_MS)
                e->t_rampa = agora - DESACEL_PERIODO_MS;
        } else if (in->porta || sensor_em_falha(in)) {
            para_motor(e, agora);                 /* RQ-EL-05 tem prioridade */
        } else if (e->duty > DUTY_APROXIMACAO) {
            rampa_desce(e, agora);
        } else {
            rampa_sobe(e, agora);
        }
        return;
    }

    if (in->porta)                                /* (b) parar */
        para_motor(e, agora);
    else
        rampa_desce(e, agora);
    if (e->duty != 0)
        return;

    if (no_andar(in, e->destino)) {
        if (!e->janela_estavel) {
            e->janela_estavel = 1;
            e->t_estavel = agora;
        } else if (agora - e->t_estavel >= SENSOR_ESTAVEL_MS) {
            e->alarme_parando = 1;                /* (c) libera a trava */
            e->direcao = DIR_PARADO;
        }
    } else {
        e->janela_estavel = 0;
        if (!in->porta && agora - e->t_parado >= REPOSICIONA_MS) {
            e->direcao = (e->direcao == DIR_PARADO) ? sentido_de_busca(e)
                                                    : sentido_oposto(e->direcao);
            e->destino = -1;                      /* passou do sensor: volta */
        }
    }
}

/* ------------------------------------------------------------- interface */
void elevador_init(elevador_t *e, uint32_t agora_ms)
{
    memset(e, 0, sizeof *e);
    e->estado = EST_IDLE;
    e->destino = -1;
    e->sentido_scan = 1;
    e->t_estado = agora_ms;
    e->t_parado = agora_ms;
}

void elevador_passo(elevador_t *e, const entradas_t *in, uint32_t agora_ms,
                    saidas_t *out)
{
    int a = elevador_andar_de_mascara(in->andar);

    if (a >= 0) {                                 /* RQ-EL-02 */
        e->andar_atual = (uint8_t)a;
        e->lado = 0;
        e->posicao_conhecida = 1;
    } else if (e->lado == 0 && e->direcao != DIR_PARADO) {
        e->lado = (e->direcao == DIR_SUBINDO) ? 1 : -1;
    }

    if ((in->fumaca & MASCARA) && e->estado != EST_ALARME)
        entra_alarme(e, in, agora_ms);

    /* chamadas: memoriza na fila e limpa no ip_botoes (W1C) */
    out->limpa_botoes = in->botoes & MASCARA;
    if (e->estado != EST_ALARME)
        e->pendentes |= out->limpa_botoes;

    switch (e->estado) {
        case EST_IDLE:          st_idle(e, in, agora_ms);         break;
        case EST_CALCULANDO:    st_calculando(e, in, agora_ms);   break;
        case EST_ACELERANDO:
        case EST_MOVENDO:       st_em_movimento(e, in, agora_ms); break;
        case EST_DESACELERANDO: st_desacelerando(e, in, agora_ms);break;
        case EST_ABRINDO:       st_abrindo(e, in, agora_ms);      break;
        case EST_PORTA_ABERTA:  st_porta_aberta(e, in, agora_ms); break;
        case EST_FECHANDO:      st_fechando(e, in, agora_ms);     break;
        case EST_ALARME:        st_alarme(e, in, agora_ms);       break;
        default:                muda(e, EST_IDLE, agora_ms);      break;
    }

    /* ---------------- camada de seguranca, aplicada a todos os estados */
    if (in->porta & MASCARA)                      /* RQ-EL-05 */
        para_motor(e, agora_ms);

    out->duty = e->duty;
    out->direcao = e->duty ? e->direcao : DIR_PARADO;

    out->travas = MASCARA;                        /* RQ-EL-04 */
    if ((e->estado == EST_ABRINDO || e->estado == EST_PORTA_ABERTA ||
         (e->estado == EST_ALARME && e->alarme_parando)) &&
        e->duty == 0 && no_andar(in, e->andar_atual))
        out->travas = (uint8_t)(MASCARA & ~bit(e->andar_atual));
}

/* --------------------------------------------------- telemetria e LCD */
static int movimento_bloqueado(const elevador_t *e, const entradas_t *in)
{
    if (!(in->porta & MASCARA))
        return 0;
    switch (e->estado) {
        case EST_CALCULANDO:
        case EST_ACELERANDO:
        case EST_MOVENDO:       return 1;
        case EST_DESACELERANDO: return !no_andar(in, e->destino);
        case EST_FECHANDO:      return e->pendentes != 0;
        default:                return 0;
    }
}

void elevador_pacote(const elevador_t *e, const entradas_t *in,
                     const saidas_t *out, uint8_t pkt[4])
{
    /* Bit 7 de Byte 3 sinaliza apenas alarme de fumaca (RQ-EL-06 / Gemeo Digital);
     * porta aberta ja e reportada de forma independente em pkt[2] (portas_bitmask). */
    int alarme = (in->fumaca & MASCARA) || e->estado == EST_ALARME;

    pkt[0] = e->andar_atual;
    pkt[1] = out->direcao;                        /* 0, 1 ou 2 */
    pkt[2] = in->porta & MASCARA;
    pkt[3] = (uint8_t)((in->fumaca & MASCARA) | (alarme ? 0x80u : 0u));
}

static void poe(char linha[17], int coluna, const char *s)
{
    while (*s && coluna < 16)
        linha[coluna++] = *s++;
}

static void poe_mascara(char linha[17], int coluna, uint8_t m)
{
    static const char nome[N_PAV] = {'T', '1', '2', '3', '4'};
    int i;

    for (i = 0; i < N_PAV; i++)
        linha[coluna + i] = (m & bit(i)) ? nome[i] : '-';
}

void elevador_lcd(const elevador_t *e, const entradas_t *in,
                  const saidas_t *out, char l1[17], char l2[17])
{
    memset(l1, ' ', 16); l1[16] = '\0';
    memset(l2, ' ', 16); l2[16] = '\0';

    poe(l1, 0, "Andar:");
    l1[6] = e->posicao_conhecida ? (char)('0' + e->andar_atual) : '?';
    poe(l1, 8, out->direcao == DIR_SUBINDO  ? "SUBINDO" :
               out->direcao == DIR_DESCENDO ? "DESCENDO" : "PARADO");

    if (in->fumaca & MASCARA) {
        poe(l2, 0, "FUMACA! F:");
        poe_mascara(l2, 10, in->fumaca);
    } else if (e->estado == EST_ALARME) {
        poe(l2, 0, "ALARME: PARANDO");
    } else if (movimento_bloqueado(e, in)) {
        poe(l2, 0, "BLOQ PORTA:");
        poe_mascara(l2, 11, in->porta);
    } else if (e->pendentes) {
        poe(l2, 0, "Chamadas: ");
        poe_mascara(l2, 10, e->pendentes);
    } else {
        poe(l2, 0, "Sem chamadas");
    }
}

const char *elevador_nome_estado(estado_t s)
{
    static const char *const nomes[] = {
        "IDLE", "CALCULANDO", "ACELERANDO", "MOVENDO", "DESACELERANDO",
        "ABRINDO", "PORTA_ABERTA", "FECHANDO", "ALARME"
    };
    return (s <= EST_ALARME) ? nomes[s] : "?";
}
