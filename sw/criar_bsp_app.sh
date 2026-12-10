#!/usr/bin/env bash
# =============================================================================
# criar_bsp_app.sh - Gera o BSP (HAL), o Makefile e compila o firmware.
# Executar no "Nios II 18.1 Command Shell", dentro da pasta sw/:
#     ./criar_bsp_app.sh              # firmware final -> app/elevador.elf
#     ./criar_bsp_app.sh run          # idem + descarrega e abre o terminal
#     ./criar_bsp_app.sh hello        # autoteste do M2 -> hello_m2/hello_m2.elf
#     ./criar_bsp_app.sh hello run
# Pre-requisito: SoC gerado (soc_system.sopcinfo) e .sof gravado no DE2-115.
# Outro .sopcinfo:  SOPC=caminho/soc_system.sopcinfo ./criar_bsp_app.sh
# =============================================================================
set -e
cd "$(dirname "$0")"

APP=app; ELF=elevador.elf
if [ "$1" = "hello" ]; then
  APP=hello_m2; ELF=hello_m2.elf; shift
fi

if [ -z "$SOPC" ]; then
  for c in ../hw/quartus/soc_system.sopcinfo ../hw/quartus/soc_system/soc_system.sopcinfo; do
    [ -f "$c" ] && SOPC="$c" && break
  done
fi
[ -f "$SOPC" ] || { echo "ERRO: soc_system.sopcinfo nao encontrado. Gere o hardware antes."; exit 1; }
echo ">> Usando $SOPC"

echo ">> 1/3 Gerando BSP (HAL) em sw/bsp"
nios2-bsp hal bsp "$SOPC" \
  --cpu-name nios2_gen2_0 \
  --set hal.enable_small_c_library true \
  --set hal.enable_reduced_device_drivers true \
  --set hal.stdin  jtag_uart_0 \
  --set hal.stdout jtag_uart_0 \
  --set hal.stderr jtag_uart_0 \
  --set hal.sys_clk_timer timer_0

echo ">> 2/3 Gerando Makefile em sw/$APP"
( cd "$APP" && nios2-app-generate-makefile \
    --bsp-dir ../bsp \
    --elf-name "$ELF" \
    --src-dir . )

echo ">> 3/3 Compilando"
make -C "$APP"

if [ "$1" = "run" ]; then
  nios2-download -g "$APP/$ELF"
  nios2-terminal
fi
echo "OK: sw/$APP/$ELF"
