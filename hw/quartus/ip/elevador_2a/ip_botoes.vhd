-------------------------------------------------------------------------------
-- ip_botoes.vhd  -  Botoes de Chamada, 1 por pavimento (Especificacao 2A, 5.6)
-- Avalon-MM Slave, enderecamento por palavra, readLatency = 0.
--
--   Offset  Nome      Acesso          Bits   Descricao
--   0x00    CHAMADAS  R/W (W1C)       [4:0]  bit0=Terreo ... bit4=4.o andar.
--                                            '1' = chamada pendente.
--                                            Escrever '1' em um bit limpa a chamada.
--
-- Cadeia por botao: sync_2ff -> debounce (10 ms) -> detector de borda de
-- subida -> pending_latch (memoriza ate o Nios limpar com W1C).
-- Generic ATIVO_BAIXO = true inverte as entradas (botao com pull-up para GND).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity ip_botoes is
  generic (
    DEBOUNCE_CICLOS : positive := 500000;    -- 10 ms @ 50 MHz
    ATIVO_BAIXO     : boolean  := false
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
    botoes     : in  std_logic_vector(4 downto 0)  -- BTN_T, BTN_1..BTN_4
  );
end entity;

architecture rtl of ip_botoes is
  constant ADDR_CHAMADAS : std_logic_vector(1 downto 0) := "00";

  signal botoes_pol : std_logic_vector(4 downto 0);
  signal botoes_s   : std_logic_vector(4 downto 0);
  signal botoes_db  : std_logic_vector(4 downto 0);
  signal botoes_db_d: std_logic_vector(4 downto 0) := (others => '0');
  signal borda      : std_logic_vector(4 downto 0);
  signal clr        : std_logic_vector(4 downto 0);
  signal chamadas   : std_logic_vector(4 downto 0);
begin
  botoes_pol <= not botoes when ATIVO_BAIXO else botoes;

  u_sync : entity work.sync_2ff
    generic map (W => 5)
    port map (clk => clk, d => botoes_pol, q => botoes_s);

  gen_db : for i in 0 to 4 generate
    u_db : entity work.debounce
      generic map (N_CICLOS => DEBOUNCE_CICLOS)
      port map (clk => clk, reset_n => reset_n, x => botoes_s(i), y => botoes_db(i));
  end generate;

  -- detector de borda de subida (1 pulso por pressionamento)
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      botoes_db_d <= (others => '0');
    elsif rising_edge(clk) then
      botoes_db_d <= botoes_db;
    end if;
  end process;
  borda <= botoes_db and not botoes_db_d;

  -- W1C: pulso de limpeza no ciclo da escrita
  clr <= writedata(4 downto 0)
         when (chipselect = '1' and write = '1' and address = ADDR_CHAMADAS)
         else (others => '0');

  u_latch : entity work.pending_latch
    generic map (W => 5)
    port map (clk => clk, reset_n => reset_n, set_pulso => borda,
              clr => clr, q => chamadas);

  process (chipselect, read, address, chamadas)
  begin
    readdata <= (others => '0');
    if chipselect = '1' and read = '1' then
      if address = ADDR_CHAMADAS then
        readdata(4 downto 0) <= chamadas;
      end if;
    end if;
  end process;
end architecture;
