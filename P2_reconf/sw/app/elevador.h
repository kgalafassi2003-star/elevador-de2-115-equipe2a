/*
 * elevador.h - Logica do controlador (FSM da secao 6 da especificacao 2A)
 * SR OPT028 - UTFPR 2026-2 - Equipe 2A (Motor DC/PWM + 1 botao por andar)
 *
 * Este modulo e C99 puro, sem acesso a hardware: recebe as leituras dos
 * sensores e o tempo em ms e devolve o que deve ser escrito nos atuadores.
 * Assim a mesma FSM roda no Nios II (main.c) e no PC (sw/teste_pc).
 * Nenhuma funcao bloqueia: nao ha delays dentro da FSM.
 */
#ifndef ELEVADOR_H_
#define ELEVADOR_H_

#include <stdint.h>

/* ------------------------------------------------------ parametros de ajuste */
#define DUTY_MINIMO            20u   /* RQ-EL-12: valor nominal minimo (>= 20) */
#define DUTY_NOMINAL           40u   /* velocidade de cruzeiro (para no sensor) */
#define DUTY_APROXIMACAO       30u   /* alarme, reposicionamento e referencia  */
#define ACEL_PASSO             10u   /* RQ-EL-14(a): <= 10 pp por degrau       */
#define ACEL_PERIODO_MS       110u   /* RQ-EL-14(a): >= 100 ms entre degraus   */
#define DESACEL_PASSO          10u   /* RQ-EL-14(b): <= 10 pp por degrau       */
#define DESACEL_PERIODO_MS    110u   /* RQ-EL-14(b): >= 100 ms entre degraus   */
#define PAUSA_HBRIDGE_MS      500u   /* RQ-EL-14(c): duty=0 e DIR=00 >= 500 ms */
#define SENSOR_ESTAVEL_MS     200u   /* A='1' continuo antes de liberar porta  */
#define REPOSICIONA_MS        500u   /* parado fora do sensor: >= 500 ms ponte */
#define PORTA_FECHADA_MS     2000u   /* spec 6.1: P='0' por >= 2 s             */
#define TRAVAMENTO_MS         200u   /* tempo para a trava atuar               */

/* Codigos do registrador DIRECAO do ip_motor_pwm (RQ-EL-12) */
#define DIR_PARADO            0x00u
#define DIR_SUBINDO           0x01u
#define DIR_DESCENDO          0x02u

/* Estados exatamente como na secao 6.1 da especificacao */
typedef enum {
    EST_IDLE = 0,
    EST_CALCULANDO,
    EST_ACELERANDO,
    EST_MOVENDO,
    EST_DESACELERANDO,
    EST_ABRINDO,
    EST_PORTA_ABERTA,
    EST_FECHANDO,
    EST_ALARME
} estado_t;

typedef struct {
    uint8_t andar;       /* ip_andar  STATUS  [4:0] */
    uint8_t porta;       /* ip_porta  STATUS  [4:0] */
    uint8_t fumaca;      /* ip_fumaca STATUS  [4:0] */
    uint8_t botoes;      /* ip_botoes CHAMADAS[4:0] */
} entradas_t;

typedef struct {
    uint8_t duty;        /* ip_motor_pwm DUTY_CYCLE        */
    uint8_t direcao;     /* ip_motor_pwm DIRECAO 00/01/10  */
    uint8_t travas;      /* ip_trava CTRL ('1' = travada)  */
    uint8_t limpa_botoes;/* ip_botoes W1C                  */
} saidas_t;

typedef struct {
    estado_t estado;
    uint8_t  andar_atual;      /* ultimo pavimento detectado, 0..4          */
    int8_t   lado;             /* 0=no andar, +1=acima, -1=abaixo           */
    uint8_t  posicao_conhecida;
    int8_t   destino;          /* 0..4; -1 = primeiro sensor encontrado     */
    int8_t   sentido_scan;     /* +1 subindo, -1 descendo                   */
    uint8_t  direcao;          /* DIR_PARADO / DIR_SUBINDO / DIR_DESCENDO   */
    uint8_t  duty;
    uint8_t  duty_alvo;
    uint8_t  pendentes;        /* fila de chamadas (bitmask)                */
    uint8_t  alarme_parando;   /* no ALARME: ja alcancou um pavimento       */
    uint8_t  referenciando;    /* procurando um pavimento (posicao incerta) */
    uint8_t  janela_estavel;   /* t_estavel valido                          */
    uint8_t  janela_fechada;   /* t_fechada valido                          */
    uint32_t t_estado;         /* instante de entrada no estado             */
    uint32_t t_rampa;
    uint32_t t_parado;         /* instante em que o duty chegou a zero      */
    uint32_t t_estavel;        /* inicio da janela com A='1'                */
    uint32_t t_fechada;        /* inicio da janela com todas as portas P=0  */
} elevador_t;

void elevador_init(elevador_t *e, uint32_t agora_ms);
void elevador_passo(elevador_t *e, const entradas_t *in, uint32_t agora_ms,
                    saidas_t *out);

/* Converte o bitmask de ip_andar em 0..4; -1 se nenhum ou mais de um sensor */
int  elevador_andar_de_mascara(uint8_t m);

/* RQ-EL-13: proximo destino pelo algoritmo SCAN (variante LOOK) */
int  elevador_scan(uint8_t pendentes, int andar, int8_t *sentido);

/* RQ-EL-09: monta o pacote de 4 bytes da secao 7 */
void elevador_pacote(const elevador_t *e, const entradas_t *in,
                     const saidas_t *out, uint8_t pkt[4]);

/* RQ-EL-08: texto das duas linhas do LCD (16 caracteres + '\0') */
void elevador_lcd(const elevador_t *e, const entradas_t *in,
                  const saidas_t *out, char l1[17], char l2[17]);

const char *elevador_nome_estado(estado_t s);

#endif /* ELEVADOR_H_ */
