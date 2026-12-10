-------------------------------------------------------------------------------
-- pwm.vhd
-- Modulador PWM com frequencia programavel em Hz e duty cycle em % (0..100).
--
-- Gera um pulso de habilitacao (tick) a 100 x f_pwm Hz por acumulador de fase
-- (divisor fracionario): a cada ciclo de clk soma-se INC = 100*f_pwm ao
-- acumulador; quando ele ultrapassa F_CLK, emite-se um tick e subtrai-se F_CLK.
-- Assim nao e preciso dividir F_CLK/f_pwm em hardware e a frequencia media e
-- exata para qualquer f_pwm de 1 Hz a 65 535 Hz.
--
-- Um contador de 0 a 99 avanca a cada tick (100 passos por periodo PWM):
--   pwm_out = '1' enquanto contador < duty
--   duty = 0   -> sempre '0'   |   duty >= 100 -> sempre '1'
--
-- freq = 0 e tratado como 1000 Hz (valor padrao recomendado na especificacao).
-- O uso de tick (clock enable) evita criar novo dominio de clock (Aula 01/04).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pwm is
  generic (
    F_CLK : positive := 50000000             -- frequencia de clk em Hz
  );
  port (
    clk     : in  std_logic;
    reset_n : in  std_logic;
    freq    : in  std_logic_vector(15 downto 0); -- frequencia PWM em Hz
    duty    : in  std_logic_vector(6 downto 0);  -- duty cycle em %
    pwm_out : out std_logic
  );
end entity;

architecture rtl of pwm is
  constant FREQ_PADRAO : natural := 1000;
  -- 100 * 65535 + 50e6 < 2^27
  signal acc   : unsigned(26 downto 0) := (others => '0');
  signal inc   : unsigned(26 downto 0);
  signal tick  : std_logic := '0';
  signal passo : unsigned(6 downto 0) := (others => '0');  -- 0..99
  signal duty_sat : unsigned(6 downto 0);
begin
  -- incremento do acumulador = 100 * f_pwm
  process (freq)
    variable f : natural;
  begin
    f := to_integer(unsigned(freq));
    if f = 0 then
      f := FREQ_PADRAO;
    end if;
    inc <= to_unsigned(f * 100, inc'length);
  end process;

  -- duty saturado em 100 %
  duty_sat <= to_unsigned(100, 7) when unsigned(duty) > 100 else unsigned(duty);

  -- acumulador de fase -> tick a 100*f_pwm Hz
  process (clk, reset_n)
    variable soma : unsigned(26 downto 0);
  begin
    if reset_n = '0' then
      acc  <= (others => '0');
      tick <= '0';
    elsif rising_edge(clk) then
      soma := acc + inc;
      if soma >= to_unsigned(F_CLK, soma'length) then
        acc  <= soma - to_unsigned(F_CLK, soma'length);
        tick <= '1';
      else
        acc  <= soma;
        tick <= '0';
      end if;
    end if;
  end process;

  -- contador de passos 0..99 e comparador registrado
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      passo   <= (others => '0');
      pwm_out <= '0';
    elsif rising_edge(clk) then
      if tick = '1' then
        if passo = 99 then
          passo <= (others => '0');
        else
          passo <= passo + 1;
        end if;
      end if;

      if passo < duty_sat then
        pwm_out <= '1';
      else
        pwm_out <= '0';
      end if;
    end if;
  end process;
end architecture;
