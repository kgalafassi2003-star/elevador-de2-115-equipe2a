#!/usr/bin/env bash
# =============================================================================
# build_hw.sh - Fluxo completo de hardware por linha de comando (Quartus 18.1)
# Executar no "Nios II 18.1 Command Shell", dentro de hw/quartus:
#     ./build_hw.sh            # gera SoC, cria projeto e compila
#     ./build_hw.sh program    # idem + grava o .sof no DE2-115 via USB-Blaster
#
# Equivalente ao fluxo pela interface grafica descrito em docs/M2_SoftCore.md.
# =============================================================================
set -e
cd "$(dirname "$0")"
SEARCH='ip/**/*,$'

echo ">> 1/4 Montando soc_system.qsys (qsys-script)"
qsys-script --script=soc_system.tcl --search-path="$SEARCH"

echo ">> 2/4 Gerando HDL do SoC (VHDL) + soc_system.sopcinfo"
qsys-generate soc_system.qsys --synthesis=VHDL --output-directory=soc_system \
              --search-path="$SEARCH" --family="Cyclone IV E" --part=EP4CE115F29C7

echo ">> 3/4 Criando/atualizando o projeto Quartus"
quartus_sh -t criar_projeto.tcl

echo ">> 4/4 Compilando (Analysis & Synthesis, Fitter, Assembler, TimeQuest)"
quartus_sh --flow compile elevador_de2_115

if [ "$1" = "program" ]; then
  echo ">> Gravando output_files/elevador_de2_115.sof"
  quartus_pgm -m jtag -o "p;output_files/elevador_de2_115.sof"
fi

echo "OK. Arquivos: output_files/elevador_de2_115.sof e soc_system.sopcinfo"
