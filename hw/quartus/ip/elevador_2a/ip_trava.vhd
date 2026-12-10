-------------------------------------------------------------------------------
-- ip_trava.vhd  -  Trava de Porta (Especificacao 2A, secao 5.2)
-- Avalon-MM Slave, enderecamento por palavra, readLatency = 0.
--
--   Offset  Nome  Acesso  Bits   Descricao
--   0x00    CTRL  R/W     [4:0]  bit0=Tt ... bit4=T4. '1' = trava ativa (porta bloqueada)
--
-- Valor de reset = "11111": apos reset/energizacao TODAS as portas ficam
-- travadas (estado seguro). Cabe ao firmware liberar (T='0') somente com o
-- elevador parado e A='1' no pavimento (RQ-EL-04).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity ip_trava is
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
    travas     : out std_logic_vector(4 downto 0)   -- Tt, T1..T4
  );
end entity;

architecture rtl of ip_trava is
  constant ADDR_CTRL    : std_logic_vector(1 downto 0) := "00";
  constant TRAVA_RESET : std_logic_vector(4 downto 0) := "11111";
  signal reg_ctrl_q : std_logic_vector(4 downto 0) := TRAVA_RESET;
begin
  -- escrita sincrona
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      reg_ctrl_q <= TRAVA_RESET;
    elsif rising_edge(clk) then
      if chipselect = '1' and write = '1' and address = ADDR_CTRL then
        reg_ctrl_q <= writedata(4 downto 0);
      end if;
    end if;
  end process;

  -- leitura combinacional (readLatency = 0)
  process (chipselect, read, address, reg_ctrl_q)
  begin
    readdata <= (others => '0');
    if chipselect = '1' and read = '1' then
      if address = ADDR_CTRL then
        readdata(4 downto 0) <= reg_ctrl_q;
      end if;
    end if;
  end process;

  travas <= reg_ctrl_q;
end architecture;
