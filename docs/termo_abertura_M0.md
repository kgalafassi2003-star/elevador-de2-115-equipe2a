# UNIVERSIDADE TECNOLÓGICA FEDERAL DO PARANÁ
## Câmpus Campo Mourão — Departamento de Engenharia Elétrica e Eletrônica
### SR OPT028 — Sistemas Reconfiguráveis · 2026-2
### TERMO DE ABERTURA DO PROJETO (Marco M0)
**Controlador de Elevador com Nios II no DE2-115 — Equipe 2A**

---

### 1. IDENTIFICAÇÃO DO PROJETO
- **Projeto:** Avaliação 02 — Controlador de elevador de 5 pavimentos com Nios II no kit DE2-115
- **Disciplina:** SR OPT028 — Sistemas Reconfiguráveis (7.º período, Engenharia Eletrônica)
- **Professor:** Márcio Roberto Cunha
- **Equipe / Variante:** Equipe 2A — motor DC com PWM e 1 botão de chamada por andar
- **Integrantes:**
  - Kauan Alexsandro Galafassi (RA 2458632) — Dev HW (Hardware Designer)
  - Ezequiel de Carvalho Luz (RA 1711130) — Dev SW (Software Engineer)
- **Entrega final:** 04/12/2026, 23h59

---

### 2. CONTEXTO E OBJETIVO
O projeto integra IPs customizados em VHDL com interface Avalon MM, o processador softcore Nios II e a integração SoC no Platform Designer. O objetivo geral é projetar, implementar e validar no kit DE2-115 (Cyclone IV EP4CE115F29C7, 50 MHz) um controlador de elevador para um edifício de cinco pavimentos (Térreo e 1.º ao 4.º andar), com firmware em C executando no Nios II e telemetria pela UART para o gêmeo digital.

---

### 3. DIVISÃO DE PAPÉIS
- **Dev HW (Hardware Designer) — Kauan:** IPs VHDL com interface Avalon MM Slave (ip_andar, ip_trava, ip_porta, ip_fumaca, ip_motor_pwm, ip_botoes); testbenches e simulações no ModelSim; integração do SoC no Platform Designer; pinagem e síntese no Quartus Prime 18.1.
- **Dev SW (Software Engineer) — Ezequiel:** FSM do elevador em C99 no Nios II, acessando os IPs por MMIO; algoritmo de fila de chamadas SCAN; rampa de PWM; telemetria UART 9600 baud (4 bytes); exibição em HEX0-HEX1 e LCD 16x2.
- **Co-responsabilidade (Ambos):** Demonstração no kit com arguição oral, relatório técnico (ABNT), atas, stand-ups e organização do repositório Git.