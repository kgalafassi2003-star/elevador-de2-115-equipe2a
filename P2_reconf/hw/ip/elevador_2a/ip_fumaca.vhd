-------------------------------------------------------------------------------
-- ip_fumaca.vhd  -  Sensor de Fumaca (Especificacao 2A, secao 5.4)
-- Avalon-MM Slave, enderecamento por palavra, readLatency = 0.
--
--   Offset  Nome    Acesso  Bits   Descricao
--   0x00    STATUS  R       [4:0]  bit0=Ft ... bit4=F4. '1' = fumaca detectada
--   0x04    ALARME  R       [0]    OR de todos os bits de STATUS
--
-- O sinal 'alarme' tambem e exportado no conduit, permitindo sinalizacao
-- direta em hardware (ex.: LED), independente do firmware.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity ip_fumaca is
  port (
    clk             : in  std_logic;
    reset_n         : in  std_logic;
    address         : in  std_logic_vector(1 downto 0);
    read            : in  std_logic;
    write           : in  std_logic;
    chipselect      : in  std_logic;
    readdata        : out std_logic_vector(31 downto 0);
    writedata       : in  std_logic_vector(31 downto 0);
    -- conduit
    sensores_fumaca : in  std_logic_vector(4 downto 0);  -- Ft, F1..F4
    alarme          : out std_logic                      -- OR dos sensores
  );
end entity;

architecture rtl of ip_fumaca is
  constant ADDR_STATUS : std_logic_vector(1 downto 0) := "00";
  constant ADDR_ALARME : std_logic_vector(1 downto 0) := "01";
  signal sensores_s : std_logic_vector(4 downto 0);
  signal alarme_s   : std_logic;
begin
  u_sync : entity work.sync_2ff
    generic map (W => 5)
    port map (clk => clk, d => sensores_fumaca, q => sensores_s);

  -- reducao OR
  alarme_s <= sensores_s(0) or sensores_s(1) or sensores_s(2) or
              sensores_s(3) or sensores_s(4);

  process (chipselect, read, address, sensores_s, alarme_s)
  begin
    readdata <= (others => '0');
    if chipselect = '1' and read = '1' then
      case address is
        when ADDR_STATUS => readdata(4 downto 0) <= sensores_s;
        when ADDR_ALARME => readdata(0)          <= alarme_s;
        when others     => null;
      end case;
    end if;
  end process;

  alarme <= alarme_s;
end architecture;
