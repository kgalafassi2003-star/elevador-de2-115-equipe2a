/*
 * stub_pc/io.h - Substitui o io.h do HAL para compilar e testar o firmware no
 * PC (gcc), sem o kit. IORD/IOWR chamam um modelo comportamental dos 6 IPs
 * (stub_ips.c), com o mesmo mapa de registradores da especificacao 2A.
 * Uso: gcc -DSTUB_PC -I../stub_pc -I. ... (ver stub_pc/Makefile)
 */
#ifndef STUB_IO_H_
#define STUB_IO_H_
#include <stdint.h>

uint32_t stub_iord(uint32_t base, uint32_t reg);
void     stub_iowr(uint32_t base, uint32_t reg, uint32_t dado);

/* Acesso direto aos "pinos" do modelo, para o teste injetar sensores/botoes */
void     stub_set_entradas(uint8_t andar, uint8_t porta, uint8_t fumaca);
void     stub_pressiona_botao(int andar);
uint8_t  stub_get_travas(void);

#define IORD(base, reg)        stub_iord((uint32_t)(base), (uint32_t)(reg))
#define IOWR(base, reg, dado)  stub_iowr((uint32_t)(base), (uint32_t)(reg), (uint32_t)(dado))

#endif
