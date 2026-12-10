-------------------------------------------------------------------------------
-- tb_ip_fumaca.vhd - Testbench autoverificavel do ip_fumaca
-- Verifica: STATUS (0x00) para cada sensor Ft..F4, ALARME (0x04) = OR dos
-- sensores, saida 'alarme' do conduit, retorno a 0 quando todos inativos,
-- escrita ignorada e endereco invalido.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ip_fumaca is
end entity;

architecture sim of tb_ip_fumaca is
  constant TCLK : time := 20 ns;
  signal clk        : std_logic := '0';
  signal reset_n    : std_logic := '0';
  signal address    : std_logic_vector(1 downto 0) := "00";
  signal read, write, chipselect : std_logic := '0';
  signal readdata   : std_logic_vector(31 downto 0);
  signal writedata  : std_logic_vector(31 downto 0) := (others => '0');
  signal sensores   : std_logic_vector(4 downto 0) := (others => '0');
  signal alarme     : std_logic;
  signal fim        : boolean := false;
begin
  clk <= not clk after TCLK/2 when not fim else '0';

  dut : entity work.ip_fumaca
    port map (clk => clk, reset_n => reset_n, address => address, read => read,
              write => write, chipselect => chipselect, readdata => readdata,
              writedata => writedata, sensores_fumaca => sensores, alarme => alarme);

  estimulo : process
    variable n_erros : natural := 0;

    procedure confere (cond : in boolean; msg : in string) is
    begin
      if not cond then
        report "ERRO " & msg severity error;
        n_erros := n_erros + 1;
      end if;
    end procedure;

    procedure avalon_read (addr : in std_logic_vector(1 downto 0);
                           esperado : in std_logic_vector(31 downto 0);
                           msg : in string) is
    begin
      wait until falling_edge(clk);
      address <= addr; chipselect <= '1'; read <= '1';
      wait for 1 ns;
      confere(readdata = esperado, msg & ": lido " &
              integer'image(to_integer(unsigned(readdata))));
      wait until rising_edge(clk);
      wait for 1 ns;
      chipselect <= '0'; read <= '0';
    end procedure;

    procedure avalon_write (addr : in std_logic_vector(1 downto 0);
                            dado : in std_logic_vector(31 downto 0)) is
    begin
      wait until falling_edge(clk);
      address <= addr; writedata <= dado; chipselect <= '1'; write <= '1';
      wait until rising_edge(clk);
      wait for 1 ns;
      chipselect <= '0'; write <= '0';
    end procedure;

    procedure espera_sync is
    begin
      for i in 1 to 3 loop wait until rising_edge(clk); end loop;
    end procedure;
  begin
    wait for 3*TCLK;
    reset_n <= '1';
    wait for 2*TCLK;

    -- 1) sem fumaca
    avalon_read("00", x"00000000", "STATUS sem fumaca");
    avalon_read("01", x"00000000", "ALARME sem fumaca");
    confere(alarme = '0', "conduit alarme = 0 sem fumaca");

    -- 2) cada sensor individualmente ativa o ALARME
    for i in 0 to 4 loop
      sensores <= (others => '0');
      sensores(i) <= '1';
      espera_sync;
      avalon_read("00", std_logic_vector(to_unsigned(2**i, 32)),
                  "STATUS sensor " & integer'image(i));
      avalon_read("01", x"00000001", "ALARME sensor " & integer'image(i));
      confere(alarme = '1', "conduit alarme sensor " & integer'image(i));
    end loop;

    -- 3) varios sensores
    sensores <= "10011";
    espera_sync;
    avalon_read("00", x"00000013", "STATUS multiplos");
    avalon_read("01", x"00000001", "ALARME multiplos");

    -- 4) fumaca cessa em todos os pavimentos (condicao de saida do ALARME)
    sensores <= "00000";
    espera_sync;
    avalon_read("00", x"00000000", "STATUS apos fumaca cessar");
    avalon_read("01", x"00000000", "ALARME apos fumaca cessar");
    confere(alarme = '0', "conduit alarme volta a 0");

    -- 5) escrita ignorada (registradores somente leitura)
    sensores <= "00100";
    espera_sync;
    avalon_write("00", x"00000000");
    avalon_write("01", x"00000000");
    avalon_read("00", x"00000004", "STATUS apos escrita (RO)");
    avalon_read("01", x"00000001", "ALARME apos escrita (RO)");

    -- 6) endereco invalido
    avalon_read("10", x"00000000", "endereco 0x08");
    avalon_read("11", x"00000000", "endereco 0x0C");

    wait for TCLK;
    if n_erros = 0 then
      report "tb_ip_fumaca: SUCESSO - todos os testes passaram" severity note;
    else
      report "tb_ip_fumaca: FALHOU com " & integer'image(n_erros) & " erro(s)" severity failure;
    end if;
    fim <= true;
    wait;
  end process;
end architecture;
