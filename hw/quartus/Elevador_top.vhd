-------------------------------------------------------------------------------
-- Elevador_top.vhd - Top-level do Controlador de Elevador no DE2-115
-- Projeto: SR OPT028 - Equipe 2A - Variante 2A (Motor DC/PWM + 1 botao/andar)
--
-- Instancia o SoC gerado pelo Platform Designer (soc_system) e liga os
-- conduits dos 7 IPs aos pinos do conector de expansao GPIO (40 pinos).
--
-- MAPEAMENTO GPIO (ver docs/M2_SoftCore.md, secao "Pinagem"):
--   O DE2-115 possui UM conector de expansao de 40 pinos (GPIO[35..0]).
--   Os nomes JP1/JP2 da especificacao foram concentrados nele:
--     At..A4  -> GPIO[0,2,4,6,8]      (IN)   Tt..T4  -> GPIO[1,3,5,7,9]   (OUT)
--     Pt..P4  -> GPIO[10,12,14,16,18] (IN)   Ft..F4  -> GPIO[11,13,15,17,19] (IN)
--     PWM_OUT -> GPIO[20]  DIR_A -> GPIO[21]  DIR_B -> GPIO[22]  ENABLE -> GPIO[23]
--     BTN_T..BTN_4 -> GPIO[24..28] (IN)      GPIO[29..35] livres (alta impedancia)
--   Para mudar o mapeamento basta alterar as constantes abaixo.
--
-- Sinais de depuracao na placa (uteis no M2/M3, sem hardware externo):
--   LEDR[4..0] = travas Tt..T4     LEDR[17] = alarme de fumaca
--   LEDG[0] = ENABLE  LEDG[1] = DIR_A  LEDG[2] = DIR_B  LEDG[3] = PWM_OUT
--   HEX1..HEX0 = pavimento atual em BCD, escrito pelo Nios no pio_hex
--   LCD 16x2   = linha 1: andar e sentido; linha 2: chamadas ou alarme (ip_lcd)
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity Elevador_top is
  port (
    CLOCK_50 : in    std_logic;
    KEY      : in    std_logic_vector(3 downto 0);   -- KEY0 = reset (ativo baixo)
    GPIO     : inout std_logic_vector(35 downto 0);
    UART_RXD : in    std_logic;
    UART_TXD : out   std_logic;
    HEX0     : out   std_logic_vector(6 downto 0);
    HEX1     : out   std_logic_vector(6 downto 0);
    LEDR     : out   std_logic_vector(17 downto 0);
    LEDG     : out   std_logic_vector(8 downto 0);
    LCD_DATA : out   std_logic_vector(7 downto 0);
    LCD_RS   : out   std_logic;
    LCD_RW   : out   std_logic;
    LCD_EN   : out   std_logic;
    LCD_ON   : out   std_logic
  );
end entity;

architecture estrutural of Elevador_top is

  -- Componente gerado pelo Platform Designer.
  -- Confira com soc_system/soc_system.cmp (ou Generate > Show Instantiation
  -- Template) apos gerar o HDL; os nomes seguem <export>_<papel>.
  component soc_system is
    port (
      clk_clk              : in  std_logic;
      reset_reset_n        : in  std_logic;
      andar_sensores       : in  std_logic_vector(4 downto 0);
      trava_travas         : out std_logic_vector(4 downto 0);
      porta_sensores       : in  std_logic_vector(4 downto 0);
      fumaca_sensores      : in  std_logic_vector(4 downto 0);
      fumaca_alarme        : out std_logic;
      motor_pwm_out        : out std_logic;
      motor_dir_a          : out std_logic;
      motor_dir_b          : out std_logic;
      motor_enable         : out std_logic;
      botoes_btn           : in  std_logic_vector(4 downto 0);
      hex_export           : out std_logic_vector(7 downto 0);
      rs232_RXD            : in  std_logic;
      rs232_TXD            : out std_logic;
      lcd_data             : out std_logic_vector(7 downto 0);
      lcd_rs               : out std_logic;
      lcd_rw               : out std_logic;
      lcd_en               : out std_logic;
      lcd_on               : out std_logic
    );
  end component;

  -- indices dos pinos GPIO por pavimento (0 = Terreo ... 4 = 4.o andar)
  type idx5_t is array (0 to 4) of natural range 0 to 35;
  constant GPIO_A   : idx5_t := (0, 2, 4, 6, 8);
  constant GPIO_T   : idx5_t := (1, 3, 5, 7, 9);
  constant GPIO_P   : idx5_t := (10, 12, 14, 16, 18);
  constant GPIO_F   : idx5_t := (11, 13, 15, 17, 19);
  constant GPIO_BTN : idx5_t := (24, 25, 26, 27, 28);
  constant GPIO_PWM    : natural := 20;
  constant GPIO_DIR_A  : natural := 21;
  constant GPIO_DIR_B  : natural := 22;
  constant GPIO_ENABLE : natural := 23;

  signal s_andar, s_trava, s_porta, s_fumaca, s_btn : std_logic_vector(4 downto 0);
  signal s_alarme, s_pwm, s_dir_a, s_dir_b, s_enable : std_logic;
  signal s_hex : std_logic_vector(7 downto 0);
begin

  u_soc : soc_system
    port map (
      clk_clk         => CLOCK_50,
      reset_reset_n   => KEY(0),
      andar_sensores  => s_andar,
      trava_travas    => s_trava,
      porta_sensores  => s_porta,
      fumaca_sensores => s_fumaca,
      fumaca_alarme   => s_alarme,
      motor_pwm_out   => s_pwm,
      motor_dir_a     => s_dir_a,
      motor_dir_b     => s_dir_b,
      motor_enable    => s_enable,
      botoes_btn      => s_btn,
      hex_export      => s_hex,
      rs232_RXD       => UART_RXD,
      rs232_TXD       => UART_TXD,
      lcd_data        => LCD_DATA,
      lcd_rs          => LCD_RS,
      lcd_rw          => LCD_RW,
      lcd_en          => LCD_EN,
      lcd_on          => LCD_ON
    );

  -- --------------------------------------------------------- GPIO (40 pinos)
  process (s_trava, s_pwm, s_dir_a, s_dir_b, s_enable)
  begin
    GPIO <= (others => 'Z');                         -- entradas e pinos livres
    for i in 0 to 4 loop
      GPIO(GPIO_T(i)) <= s_trava(i);                 -- saidas: travas
    end loop;
    GPIO(GPIO_PWM)    <= s_pwm;
    GPIO(GPIO_DIR_A)  <= s_dir_a;
    GPIO(GPIO_DIR_B)  <= s_dir_b;
    GPIO(GPIO_ENABLE) <= s_enable;
  end process;

  gen_in : for i in 0 to 4 generate
    s_andar(i)  <= GPIO(GPIO_A(i));
    s_porta(i)  <= GPIO(GPIO_P(i));
    s_fumaca(i) <= GPIO(GPIO_F(i));
    s_btn(i)    <= GPIO(GPIO_BTN(i));
  end generate;

  -- ----------------------------------------------------------- IHM / debug
  u_hex0 : entity work.bcd7seg port map (bcd => s_hex(3 downto 0), seg => HEX0);
  u_hex1 : entity work.bcd7seg port map (bcd => s_hex(7 downto 4), seg => HEX1);

  LEDR(4 downto 0)  <= s_trava;
  LEDR(16 downto 5) <= (others => '0');
  LEDR(17)          <= s_alarme;

  LEDG(0) <= s_enable;
  LEDG(1) <= s_dir_a;
  LEDG(2) <= s_dir_b;
  LEDG(3) <= s_pwm;
  LEDG(8 downto 4) <= (others => '0');

end architecture;
