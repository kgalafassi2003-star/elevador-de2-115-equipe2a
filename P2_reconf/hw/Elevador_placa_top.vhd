-------------------------------------------------------------------------------
-- Elevador_placa_top.vhd - Controlador 100% na Placa DE2-115 (Sem Maquete / Sem JP5)
-- Projeto: SR OPT028 - Equipe 2A - C:\Users\kauan\Documents\p2_reconfiguraveis\P2_reconf
--
-- Todos os pinos externos do conector JP5 (GPIO) e DB-9 foram substituidos pelas
-- chaves SW e pelos LEDs/HEX/LCD da propria placa DE2-115:
--
-- ENTRADAS (Chaves e Botao KEY0):
--   SW[4..0]   : Chamadas dos andares BTN_T..BTN_4 (subir -> '1' chama; voltar -> '0')
--   SW[9..5]   : Sensores de porta aberta Pt..P4 ('1' = aberta, bloqueia/para)
--   SW[14..10] : Sensores de fumaca Ft..F4 ('1' = fumaca / aciona alarme)
--   SW[16]     : '0' (padrao) = passageiro automatico abre/fecha porta ao chegar;
--                '1' = controle 100% manual das portas pelas chaves SW[9..5]
--   KEY[0]     : Reset global (ativo baixo; retorna cabine virtual ao Terreo)
--
-- SAIDAS VISUAIS (LEDs Verdes, LEDs Vermelhos, HEX e LCD 16x2):
--   LEDG[0]    : Motor FUNCIONANDO (ENABLE = '1')
--   LEDG[1]    : Motor SUBINDO (DIR_A = '1')
--   LEDG[2]    : Motor DESCENDO (DIR_B = '1')
--   LEDG[3]    : Sinal PWM (intensidade varia na rampa 20% -> 50%)
--   LEDG[8..4] : Posicao da cabine nos andares (LEDG4=Terreo .. LEDG8=4.o andar)
--   LEDR[4..0] : Travas das portas Tt..T4 (aceso = TRAVADA '1', apagado = LIBERADA)
--   LEDR[9..5] : Indicador de porta aberta Pt..P4 (manual ou automatica)
--   LEDR[14..10]: Espelho dos sensores de fumaca Ft..F4
--   LEDR[15]   : Motor PARADO / TRAVADO (aceso quando motor desligado)
--   LEDR[16]   : Passageiro automatico ativo (aceso quando SW[16]='0')
--   LEDR[17]   : Alarme global de fumaca (OR em hardware)
--   HEX1..HEX0 : Andar atual em BCD (00..04)
--   LCD 16x2   : Andar, sentido e chamadas/alertas em tempo real
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity Elevador_placa_top is
  port (
    CLOCK_50 : in  std_logic;
    KEY      : in  std_logic_vector(3 downto 0);
    SW       : in  std_logic_vector(17 downto 0);
    GPIO     : out std_logic_vector(23 downto 20); -- 20=PWM, 21=DIR_A, 22=DIR_B, 23=EN
    UART_RXD : in  std_logic;
    UART_TXD : out std_logic;
    HEX0     : out std_logic_vector(6 downto 0);
    HEX1     : out std_logic_vector(6 downto 0);
    LEDR     : out std_logic_vector(17 downto 0);
    LEDG     : out std_logic_vector(8 downto 0);
    LCD_DATA : out std_logic_vector(7 downto 0);
    LCD_RS   : out std_logic;
    LCD_RW   : out std_logic;
    LCD_EN   : out std_logic;
    LCD_ON   : out std_logic
  );
end entity;

architecture rtl of Elevador_placa_top is

  component soc_system is
    port (
      clk_clk         : in  std_logic;
      reset_reset_n   : in  std_logic;
      andar_sensores  : in  std_logic_vector(4 downto 0);
      trava_travas    : out std_logic_vector(4 downto 0);
      porta_sensores  : in  std_logic_vector(4 downto 0);
      fumaca_sensores : in  std_logic_vector(4 downto 0);
      fumaca_alarme   : out std_logic;
      motor_pwm_out   : out std_logic;
      motor_dir_a     : out std_logic;
      motor_dir_b     : out std_logic;
      motor_enable    : out std_logic;
      botoes_btn      : in  std_logic_vector(4 downto 0);
      hex_export      : out std_logic_vector(7 downto 0);
      rs232_RXD       : in  std_logic;
      rs232_TXD       : out std_logic;
      lcd_data        : out std_logic_vector(7 downto 0);
      lcd_rs          : out std_logic;
      lcd_rw          : out std_logic;
      lcd_en          : out std_logic;
      lcd_on          : out std_logic
    );
  end component;

  signal s_andar, s_trava, s_porta, s_fumaca, s_btn : std_logic_vector(4 downto 0);
  signal s_alarme, s_pwm, s_dir_a, s_dir_b, s_enable : std_logic;
  signal s_hex : std_logic_vector(7 downto 0);

  -- Simulador de poco virtual: 1000 unidades por andar (0 = Terreo .. 4000 = 4.o)
  -- A 50% duty, 50.000 ciclos ativos levam 2 ms -> 1 andar a cada 2 s
  signal pos        : integer range -200 to 4200 := 0;
  signal pwm_acc    : unsigned(15 downto 0) := (others => '0');

  -- Passageiro automatico de porta (pulsa P='1' quando destrava e SW[16]='0')
  signal tick_1ms_cnt : unsigned(15 downto 0) := (others => '0');
  signal tick_1ms     : std_logic := '0';
  signal porta_auto   : std_logic_vector(4 downto 0) := (others => '0');
  signal porta_fez    : std_logic_vector(4 downto 0) := (others => '0');
  signal porta_tmr    : unsigned(11 downto 0) := (others => '0');
  signal porta_ativa  : integer range 0 to 4 := 0;
  signal porta_busy   : std_logic := '0';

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

  -- Entradas pelas chaves da DE2-115
  s_btn    <= SW(4 downto 0);
  s_fumaca <= SW(14 downto 10);
  s_porta  <= SW(9 downto 5) or porta_auto;

  -- Sensores de andar A[4..0]: janela [-60 .. +60] em torno de cada andar
  s_andar(0) <= '1' when (pos >= -60  and pos <= 60)   else '0';
  s_andar(1) <= '1' when (pos >= 940  and pos <= 1060) else '0';
  s_andar(2) <= '1' when (pos >= 1940 and pos <= 2060) else '0';
  s_andar(3) <= '1' when (pos >= 2940 and pos <= 3060) else '0';
  s_andar(4) <= '1' when (pos >= 3940 and pos <= 4060) else '0';

  -- Tick de 1 ms (50.000 ciclos @ 50 MHz)
  process (CLOCK_50, KEY(0))
  begin
    if KEY(0) = '0' then
      tick_1ms_cnt <= (others => '0');
      tick_1ms     <= '0';
    elsif rising_edge(CLOCK_50) then
      if tick_1ms_cnt = to_unsigned(49999, 16) then
        tick_1ms_cnt <= (others => '0');
        tick_1ms     <= '1';
      else
        tick_1ms_cnt <= tick_1ms_cnt + 1;
        tick_1ms     <= '0';
      end if;
    end if;
  end process;

  -- Movimento virtual guiado diretamente pelo PWM e direcao do ip_motor_pwm
  process (CLOCK_50, KEY(0))
  begin
    if KEY(0) = '0' then
      pos     <= 0;
      pwm_acc <= (others => '0');
    elsif rising_edge(CLOCK_50) then
      if s_enable = '1' and s_pwm = '1' and (s_dir_a xor s_dir_b) = '1' then
        if pwm_acc >= to_unsigned(49999, 16) then
          pwm_acc <= (others => '0');
          if s_dir_a = '1' and pos < 4150 then
            pos <= pos + 1;
          elsif s_dir_b = '1' and pos > -150 then
            pos <= pos - 1;
          end if;
        else
          pwm_acc <= pwm_acc + 1;
        end if;
      end if;
    end if;
  end process;

  -- Passageiro automatico quando SW[16]='0'
  process (CLOCK_50, KEY(0))
    variable i_unlock : integer;
  begin
    if KEY(0) = '0' then
      porta_auto  <= (others => '0');
      porta_fez   <= (others => '0');
      porta_tmr   <= (others => '0');
      porta_ativa <= 0;
      porta_busy  <= '0';
    elsif rising_edge(CLOCK_50) then
      if SW(16) = '1' then
        porta_auto <= (others => '0');
        porta_busy <= '0';
        porta_tmr  <= (others => '0');
      else
        if s_trava = "11111" then
          porta_fez <= (others => '0');
        end if;

        if porta_busy = '0' then
          porta_auto <= (others => '0');
          if s_alarme = '0' then
            for i_unlock in 0 to 4 loop
              if s_trava(i_unlock) = '0' and porta_fez(i_unlock) = '0' then
                porta_ativa <= i_unlock;
                porta_busy  <= '1';
                porta_tmr   <= (others => '0');
                exit;
              end if;
            end loop;
          end if;
        elsif tick_1ms = '1' then
          porta_tmr <= porta_tmr + 1;
          if porta_tmr >= to_unsigned(300, 12) and porta_tmr < to_unsigned(1200, 12) then
            porta_auto <= (others => '0');
            porta_auto(porta_ativa) <= '1';
          else
            porta_auto <= (others => '0');
          end if;
          if porta_tmr >= to_unsigned(1250, 12) then
            porta_busy <= '0';
            porta_fez(porta_ativa) <= '1';
          end if;
        end if;
      end if;
    end if;
  end process;

  -- Displays 7 segmentos + LEDs da placa DE2-115
  u_hex0 : entity work.bcd7seg port map (bcd => s_hex(3 downto 0), seg => HEX0);
  u_hex1 : entity work.bcd7seg port map (bcd => s_hex(7 downto 4), seg => HEX1);

  LEDR(4 downto 0)   <= s_trava;         -- Travas Tt..T4 (aceso=travada)
  LEDR(9 downto 5)   <= s_porta;         -- Portas abertas Pt..P4
  LEDR(14 downto 10) <= s_fumaca;        -- Sensores de fumaca Ft..F4
  LEDR(15)           <= not s_enable;    -- Motor PARADO / TRAVADO
  LEDR(16)           <= not SW(16);      -- Passageiro automatico ativo
  LEDR(17)           <= s_alarme;        -- Alarme global de fumaca

  LEDG(0) <= s_enable;                   -- Motor FUNCIONANDO
  LEDG(1) <= s_dir_a;                    -- Motor SUBINDO
  LEDG(2) <= s_dir_b;                    -- Motor DESCENDO
  LEDG(3) <= s_pwm;                      -- Intensidade PWM
  LEDG(8 downto 4) <= s_andar;           -- Cabine virtual nos andares (T..4)

  -- Saidas espelhadas no JP5 para medicao no osciloscopio
  GPIO(20) <= s_pwm;                     -- PIN_AF22 (PWM_OUT)
  GPIO(21) <= s_dir_a;                   -- PIN_AD22 (DIR_A)
  GPIO(22) <= s_dir_b;                   -- PIN_AG25 (DIR_B)
  GPIO(23) <= s_enable;                  -- PIN_AD25 (ENABLE)

end architecture;
