-------------------------------------------------------------------------------
-- tb_ip_porta.vhd - Testbench autoverificavel do ip_porta
-- Verifica: leitura de STATUS para cada porta (Pt..P4), varias portas abertas,
-- atraso de sincronizacao, escrita ignorada e enderecos invalidos.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ip_porta is
end entity;

architecture sim of tb_ip_porta is
  constant TCLK : time := 20 ns;
  signal clk        : std_logic := '0';
  signal reset_n    : std_logic := '0';
  signal address    : std_logic_vector(1 downto 0) := "00";
  signal read, write, chipselect : std_logic := '0';
  signal readdata   : std_logic_vector(31 downto 0);
  signal writedata  : std_logic_vector(31 downto 0) := (others => '0');
  signal sensores   : std_logic_vector(4 downto 0) := (others => '0');
  signal fim        : boolean := false;
begin
  clk <= not clk after TCLK/2 when not fim else '0';

  dut : entity work.ip_porta
    port map (clk => clk, reset_n => reset_n, address => address, read => read,
              write => write, chipselect => chipselect, readdata => readdata,
              writedata => writedata, sensores_porta => sensores);

  estimulo : process
    variable n_erros : natural := 0;

    procedure avalon_read (addr : in std_logic_vector(1 downto 0);
                           esperado : in std_logic_vector(31 downto 0);
                           msg : in string) is
    begin
      wait until falling_edge(clk);
      address <= addr; chipselect <= '1'; read <= '1';
      wait for 1 ns;
      if readdata /= esperado then
        report "ERRO " & msg & ": lido " & integer'image(to_integer(unsigned(readdata))) &
               " esperado " & integer'image(to_integer(unsigned(esperado))) severity error;
        n_erros := n_erros + 1;
      end if;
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

    avalon_read("00", x"00000000", "STATUS todas fechadas");

    for i in 0 to 4 loop
      sensores <= (others => '0');
      sensores(i) <= '1';
      espera_sync;
      avalon_read("00", std_logic_vector(to_unsigned(2**i, 32)),
                  "STATUS porta " & integer'image(i));
    end loop;

    -- varias portas abertas (condicao que deve bloquear o motor - RQ-EL-05)
    sensores <= "11111";
    espera_sync;
    avalon_read("00", x"0000001F", "STATUS todas abertas");

    -- atraso de sincronizacao
    sensores <= "00000";
    wait until rising_edge(clk);
    wait for 1 ns;
    avalon_read("00", x"0000001F", "atraso sync");
    espera_sync;
    avalon_read("00", x"00000000", "apos sync");

    -- escrita ignorada e enderecos invalidos
    sensores <= "01010";
    espera_sync;
    avalon_write("00", x"FFFFFFFF");
    avalon_read("00", x"0000000A", "STATUS apos escrita (RO)");
    avalon_read("01", x"00000000", "endereco 0x04");
    avalon_read("10", x"00000000", "endereco 0x08");

    wait for TCLK;
    if n_erros = 0 then
      report "tb_ip_porta: SUCESSO - todos os testes passaram" severity note;
    else
      report "tb_ip_porta: FALHOU com " & integer'image(n_erros) & " erro(s)" severity failure;
    end if;
    fim <= true;
    wait;
  end process;
end architecture;
