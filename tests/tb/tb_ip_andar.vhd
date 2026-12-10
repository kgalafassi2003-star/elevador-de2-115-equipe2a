-------------------------------------------------------------------------------
-- tb_ip_andar.vhd - Testbench autoverificavel do ip_andar
-- Verifica: reset, leitura de STATUS para cada pavimento (one-hot e
-- multiplos bits), atraso de sincronizacao (2 FF), endereco invalido = 0,
-- leitura sem chipselect = 0 e escrita ignorada (registrador somente leitura).
-- ModelSim: vsim work.tb_ip_andar ; add wave -r /* ; run -all
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ip_andar is
end entity;

architecture sim of tb_ip_andar is
  constant TCLK : time := 20 ns;              -- 50 MHz
  signal clk        : std_logic := '0';
  signal reset_n    : std_logic := '0';
  signal address    : std_logic_vector(1 downto 0) := "00";
  signal read, write, chipselect : std_logic := '0';
  signal readdata   : std_logic_vector(31 downto 0);
  signal writedata  : std_logic_vector(31 downto 0) := (others => '0');
  signal sensores   : std_logic_vector(4 downto 0) := (others => '0');
  signal fim        : boolean := false;
  signal erros      : natural := 0;
begin
  clk <= not clk after TCLK/2 when not fim else '0';

  dut : entity work.ip_andar
    port map (clk => clk, reset_n => reset_n, address => address, read => read,
              write => write, chipselect => chipselect, readdata => readdata,
              writedata => writedata, sensores_andar => sensores);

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

    procedure espera_sync is                 -- 2 FF + margem
    begin
      for i in 1 to 3 loop wait until rising_edge(clk); end loop;
    end procedure;
  begin
    wait for 3*TCLK;
    reset_n <= '1';
    wait for 2*TCLK;

    -- 1) sem sensores ativos
    avalon_read("00", x"00000000", "STATUS inicial");

    -- 2) cada pavimento individualmente (At..A4)
    for i in 0 to 4 loop
      sensores <= (others => '0');
      sensores(i) <= '1';
      espera_sync;
      avalon_read("00", std_logic_vector(to_unsigned(2**i, 32)),
                  "STATUS andar " & integer'image(i));
    end loop;

    -- 3) atraso de sincronizacao: logo apos a mudanca o valor antigo permanece
    sensores <= "00001";
    wait until rising_edge(clk);
    wait for 1 ns;
    avalon_read("00", x"00000010", "atraso sync (valor antigo A4)");
    espera_sync;
    avalon_read("00", x"00000001", "apos sync (At)");

    -- 4) multiplos bits (falha de sensor) devem ser vistos pelo firmware
    sensores <= "10101";
    espera_sync;
    avalon_read("00", x"00000015", "STATUS multiplos bits");

    -- 5) escrita ignorada
    avalon_write("00", x"FFFFFFFF");
    avalon_read("00", x"00000015", "STATUS apos escrita (RO)");

    -- 6) enderecos invalidos e leitura sem chipselect
    avalon_read("01", x"00000000", "endereco 0x04");
    avalon_read("11", x"00000000", "endereco 0x0C");
    wait until falling_edge(clk);
    address <= "00"; read <= '1'; chipselect <= '0';
    wait for 1 ns;
    if readdata /= x"00000000" then
      report "ERRO leitura sem chipselect" severity error;
      n_erros := n_erros + 1;
    end if;
    read <= '0';

    erros <= n_erros;
    wait for TCLK;
    if n_erros = 0 then
      report "tb_ip_andar: SUCESSO - todos os testes passaram" severity note;
    else
      report "tb_ip_andar: FALHOU com " & integer'image(n_erros) & " erro(s)" severity failure;
    end if;
    fim <= true;
    wait;
  end process;
end architecture;
