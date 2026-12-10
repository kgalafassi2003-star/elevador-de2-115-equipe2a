#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# run_ghdl.sh - Regressao rapida de todos os testbenches com GHDL (opcional,
# fora do laboratorio). A evidencia oficial continua sendo o ModelSim (sim.do).
# Uso:  cd tests && ./run_ghdl.sh
# ---------------------------------------------------------------------------
set -e
IP=../hw/quartus/ip/elevador_2a
W=work_ghdl
mkdir -p $W
OPT="--std=93c --workdir=$W"

for f in sync_2ff debounce pending_latch pwm bcd7seg \
         ip_andar ip_trava ip_porta ip_fumaca ip_motor_pwm ip_botoes ip_lcd; do
  ghdl -a $OPT $IP/$f.vhd
done

FALHAS=0
for tb in tb_ip_andar tb_ip_trava tb_ip_porta tb_ip_fumaca tb_ip_motor_pwm tb_ip_botoes tb_ip_lcd; do
  ghdl -a $OPT tb/$tb.vhd
  ghdl -e $OPT $tb
  if ! ghdl -r $OPT $tb --vcd=$W/$tb.vcd > $W/$tb.log 2>&1; then FALHAS=$((FALHAS+1)); fi
  grep -E "SUCESSO|ERRO|FALHOU" $W/$tb.log || true
done

echo "-----------------------------------------"
if [ $FALHAS -eq 0 ]; then echo "Todos os testbenches passaram."; else echo "$FALHAS testbench(es) falharam."; exit 1; fi
