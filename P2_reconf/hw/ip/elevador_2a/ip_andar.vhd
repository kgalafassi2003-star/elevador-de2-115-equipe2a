-------------------------------------------------------------------------------
-- ip_andar.vhd  -  Sensor de Andar (Especificacao 2A, secao 5.1)
-- Avalon-MM Slave, enderecamento por palavra, readLatency = 0.
--
--   Offset  Nome    Acesso  Bits   Descricao
--   0x00    STATUS  R       [4:0]  bit0=At, bit1=A1 ... bit4=A4 ('1' = elevador no pavimento)
--
-- Entradas externas sincronizadas por sync_2ff (2 FF).
-- Escritas sao ignoradas (registrador somente leitura).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity ip_andar is
  port (
    clk            : in  std_logic;
    reset_n        : in  std_logic;
    address        : in  std_logic_vector(1 downto 0);
    read           : in  std_logic;
    write          : in  std_logic;
    chipselect     : in  std_logic;
    readdata       : out std_logic_vector(31 downto 0);
    writedata      : in  std_logic_vector(31 downto 0);
    -- conduit
    sensores_andar : in  std_logic_vector(4 downto 0)   -- At, A1..A4
  );
end entity;

architecture rtl of ip_andar is
  constant ADDR_STATUS : std_logic_vector(1 downto 0) := "00";
  signal sensores_s : std_logic_vector(4 downto 0);
begin
  u_sync : entity work.sync_2ff
    generic map (W => 5)
    port map (clk => clk, d => sensores_andar, q => sensores_s);

  -- leitura combinacional (readLatency = 0)
  process (chipselect, read, address, sensores_s)
  begin
    readdata <= (others => '0');
    if chipselect = '1' and read = '1' then
      if address = ADDR_STATUS then
        readdata(4 downto 0) <= sensores_s;
      end if;
    end if;
  end process;
end architecture;
