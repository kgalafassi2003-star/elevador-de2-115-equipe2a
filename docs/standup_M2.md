# Stand-up de progresso — Marco M2 (SoftCore)

**Equipe 2A — Variante 2A (Motor DC/PWM + 1 botão por andar)**
Kauan Alexsandro Galafassi (Dev HW) · Ezequiel de Carvalho Luz (Dev SW)

**O que fizemos desde o M1**

- [HW — Kauan] Concluímos os 6 IPs VHDL com interface Avalon-MM Slave: ip_andar, ip_trava, ip_porta, ip_fumaca, ip_motor_pwm e ip_botoes. Eles se apoiam nos blocos sync_2ff, debounce (10 ms), pending_latch (W1C) e pwm (frequência programável).
- [HW — Kauan] Escrevemos um testbench autoverificável por IP, e os 6 passam. No ip_motor_pwm medimos o duty (corte abaixo de 20 %) e o período a 1 kHz e a 10 kHz.
- [HW — Kauan] Montamos o SoC no Platform Designer: Nios II/e, RAM on-chip de 64 KB, JTAG UART, RS-232 a 9600 8N1, timer, sysid, PIO dos displays e os 6 IPs. Todos os IPs estão integrados, acima do mínimo de 2 exigido no M2.
- [HW — Kauan] Fizemos o top-level, a pinagem e a compilação no Quartus 18.1 e gravamos o .sof no DE2-115.
- [SW — Ezequiel] Criamos o ips_regs.h com o mapa MMIO e geramos o BSP HAL a partir do .sopcinfo.
- [SW — Ezequiel] O Hello World roda no Nios II via JTAG, com autoteste de leitura e escrita dos registradores (11/11 OK).
- [SW — Ezequiel] Criamos stubs dos IPs para desenvolver o firmware no PC.

**O que faremos até o M3**

- Implementar a FSM parcial em C: detectar o pavimento, mover entre 2 andares e abrir/fechar a porta.
- Implementar a telemetria de 4 bytes pela UART RS-232 e validá-la no terminal serial e no Gêmeo Digital.
- Ligar os sensores e atuadores externos ao GPIO e validar a pinagem.

**Impedimentos / riscos**

- O DE2-115 tem um único conector GPIO de 40 pinos, e a especificação cita JP1 e JP2. Concentramos os 29 sinais no conector único, como permite a especificação, e vamos documentar no relatório.
- Os pinos da UART do guia (B25/B22) divergem do manual do DE2-115 (G9/G12). Usamos os do manual e vamos confirmar na bancada.
