-------------------------------------------------------------------------------
-- ip_motor_pwm.vhd  -  Motor DC / Controlador PWM (Especificacao 2A, secao 5.5)
-- Avalon-MM Slave, enderecamento por palavra, readLatency = 0.
--
--   Offset  Nome        Acesso  Bits    Descricao
--   0x00    DUTY_CYCLE  R/W     [6:0]   0..100 %. Escrita > 100 e saturada em 100.
--                                       Valor < 20 e tratado como 0 (RQ-EL-12).
--   0x04    DIRECAO     R/W     [1:0]   00=parado, 01=subindo, 10=descendo.
--                                       00 (ou 11, invalido) desativa o PWM.
--   0x08    FREQUENCIA  R/W     [15:0]  Frequencia do PWM em Hz (reset = 1000).
--                                       Escrever 0 equivale a 1000 Hz.
--
-- Saidas para a ponte H (conduit):
--   pwm_out : PWM com duty efetivo (0 quando parado ou duty < 20 %)
--   dir_a   : '1' quando DIRECAO = 01 (subindo)
--   dir_b   : '1' quando DIRECAO = 10 (descendo)
--   enable  : '1' quando DIRECAO e valida (01 ou 10)
-- dir_a e dir_b nunca ficam em '1' ao mesmo tempo (codigo 11 => parado).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ip_motor_pwm is
  generic (
    F_CLK : positive := 50000000
  );
  port (
    clk        : in  std_logic;
    reset_n    : in  std_logic;
    address    : in  std_logic_vector(1 downto 0);
    read       : in  std_logic;
    write      : in  std_logic;
    chipselect : in  std_logic;
    readdata   : out std_logic_vector(31 downto 0);
    writedata  : in  std_logic_vector(31 downto 0);
    -- conduit
    pwm_out    : out std_logic;
    dir_a      : out std_logic;
    dir_b      : out std_logic;
    enable     : out std_logic
  );
end entity;

architecture rtl of ip_motor_pwm is
  constant ADDR_DUTY : std_logic_vector(1 downto 0) := "00";
  constant ADDR_DIR  : std_logic_vector(1 downto 0) := "01";
  constant ADDR_FREQ : std_logic_vector(1 downto 0) := "10";

  constant DIR_PARADO   : std_logic_vector(1 downto 0) := "00";
  constant DIR_SUBINDO  : std_logic_vector(1 downto 0) := "01";
  constant DIR_DESCENDO : std_logic_vector(1 downto 0) := "10";

  constant DUTY_MIN    : natural := 20;
  constant FREQ_PADRAO : std_logic_vector(15 downto 0) :=
    std_logic_vector(to_unsigned(1000, 16));

  signal reg_duty     : std_logic_vector(6 downto 0)  := (others => '0');
  signal reg_dir      : std_logic_vector(1 downto 0)  := DIR_PARADO;
  signal reg_freq     : std_logic_vector(15 downto 0) := FREQ_PADRAO;
  signal dir_valida   : std_logic;
  signal duty_efetivo : std_logic_vector(6 downto 0);
  signal raw_pwm      : std_logic;
begin
  dir_valida <= '1' when reg_dir = DIR_SUBINDO or reg_dir = DIR_DESCENDO else '0';

  -- RQ-EL-12: duty < 20 % durante o movimento => 0 % ; parado => 0 %
  process (reg_duty, dir_valida)
  begin
    if dir_valida = '0' or to_integer(unsigned(reg_duty)) < DUTY_MIN then
      duty_efetivo <= (others => '0');
    else
      duty_efetivo <= reg_duty;
    end if;
  end process;

  u_pwm : entity work.pwm
    generic map (F_CLK => F_CLK)
    port map (clk => clk, reset_n => reset_n, freq => reg_freq,
              duty => duty_efetivo, pwm_out => raw_pwm);

  pwm_out <= raw_pwm and dir_valida;
  dir_a   <= '1' when reg_dir = DIR_SUBINDO  else '0';
  dir_b   <= '1' when reg_dir = DIR_DESCENDO else '0';
  enable  <= dir_valida;

  -- escrita sincrona
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      reg_duty <= (others => '0');
      reg_dir  <= DIR_PARADO;
      reg_freq <= FREQ_PADRAO;
    elsif rising_edge(clk) then
      if chipselect = '1' and write = '1' then
        case address is
          when ADDR_DUTY =>
            if unsigned(writedata(31 downto 0)) > 100 then
              reg_duty <= std_logic_vector(to_unsigned(100, 7));
            else
              reg_duty <= writedata(6 downto 0);
            end if;
          when ADDR_DIR  => reg_dir  <= writedata(1 downto 0);
          when ADDR_FREQ => reg_freq <= writedata(15 downto 0);
          when others   => null;
        end case;
      end if;
    end if;
  end process;

  -- leitura combinacional (readLatency = 0)
  process (chipselect, read, address, reg_duty, reg_dir, reg_freq)
  begin
    readdata <= (others => '0');
    if chipselect = '1' and read = '1' then
      case address is
        when ADDR_DUTY => readdata(6 downto 0)  <= reg_duty;
        when ADDR_DIR  => readdata(1 downto 0)  <= reg_dir;
        when ADDR_FREQ => readdata(15 downto 0) <= reg_freq;
        when others   => null;
      end case;
    end if;
  end process;
end architecture;
