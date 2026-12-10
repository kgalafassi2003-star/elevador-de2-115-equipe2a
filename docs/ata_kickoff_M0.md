# ATA DE REUNIÃO DE KICKOFF (Marco M0)
**Disciplina:** SR OPT028 — Sistemas Reconfiguráveis (UTFPR)  
**Data:** 03/11/2026  
**Participantes:** Kauan Alexsandro Galafassi, Ezequiel de Carvalho Luz  

### Pautas Tratadas:
1. **Definição da Variante:** Confirmada Variante 2A (Motor DC com PWM, 2 bits de direção e 1 botão por andar).
2. **Divisão de Responsabilidades:** Kauan assumiu a liderança de Dev HW (IPs VHDL, ModelSim e Platform Designer) e Ezequiel assumiu Dev SW (Nios II Eclipse, FSM em C, algoritmo SCAN e telemetria UART).
3. **Padrão de Ferramentas:** Alinhado uso do Intel Quartus Prime 18.1, Platform Designer 18.1, Nios II Eclipse 18.1 e ModelSim 10.5b.
4. **Próximos Passos (Marco M1):** Desenvolver e simular os primeiros IPs (ip_andar e ip_motor_pwm) e estruturar o header de registradores ips_regs.h.