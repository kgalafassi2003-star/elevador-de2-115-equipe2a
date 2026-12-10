-------------------------------------------------------------------------------
-- tb_ip_trava.vhd - Testbench autoverificavel do ip_trava
-- Verifica: valor de reset "11111" (todas travadas), escrita/leitura de CTRL,
-- saida 'travas' igual ao registrador, mascaramento dos bits [31:5],
-- escrita em endereco invalido ignorada, escrita sem chipselect ignorada e
-- reset assincrono no meio da operacao.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ip_trava is
end entity;

architecture sim of tb_ip_trava is
  constant TCLK : time := 20 ns;
  signal clk        : std_logic := '0';
  signal reset_n    : std_logic := '0';
  signal address    : std_logic_vector(1 downto 0) := "00";
  signal read, write, chipselect : std_logic := '0';
  signal readdata   : std_logic_vector(31 downto 0);
  signal writedata  : std_logic_vector(31 downto 0) := (others => '0');
  signal travas     : std_logic_vector(4 downto 0);
  signal fim        : boolean := false;
begin
  clk <= not clk after TCLK/2 when not fim else '0';

  dut : entity work.ip_trava
    port map (clk => clk, reset_n => reset_n, address => address, read => read,
              write => write, chipselect => chipselect, readdata => readdata,
              writedata => writedata, travas => travas);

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
                            dado : in std_logic_vector(31 downto 0);
                            cs : in std_logic := '1') is
    begin
      wait until falling_edge(clk);
      address <= addr; writedata <= dado; chipselect <= cs; write <= '1';
      wait until rising_edge(clk);
      wait for 1 ns;
      chipselect <= '0'; write <= '0';
    end procedure;
  begin
    wait for 1 ns;
    confere(travas = "11111", "travas durante reset devem ser 11111");
    wait for 3*TCLK;
    reset_n <= '1';
    wait for 2*TCLK;

    -- 1) valor de reset
    avalon_read("00", x"0000001F", "CTRL apos reset");

    -- 2) liberar porta do 2.o andar (T2 = 0)
    avalon_write("00", x"0000001B");
    avalon_read("00", x"0000001B", "CTRL = 0x1B");
    confere(travas = "11011", "saida travas = 11011");

    -- 3) cada bit individualmente
    for i in 0 to 4 loop
      avalon_write("00", std_logic_vector(to_unsigned(2**i, 32)));
      avalon_read("00", std_logic_vector(to_unsigned(2**i, 32)),
                  "CTRL bit " & integer'image(i));
      confere(travas = std_logic_vector(to_unsigned(2**i, 5)),
              "saida travas bit " & integer'image(i));
    end loop;

    -- 4) bits [31:5] sao descartados
    avalon_write("00", x"FFFFFFE0");
    avalon_read("00", x"00000000", "CTRL com bits altos");
    confere(travas = "00000", "travas todas liberadas");

    -- 5) escrita em endereco invalido nao altera CTRL
    avalon_write("01", x"0000001F");
    avalon_write("11", x"0000001F");
    avalon_read("00", x"00000000", "CTRL apos escrita em endereco invalido");
    avalon_read("01", x"00000000", "leitura endereco 0x04");

    -- 6) escrita sem chipselect nao altera CTRL
    avalon_write("00", x"0000001F", '0');
    avalon_read("00", x"00000000", "CTRL apos escrita sem chipselect");

    -- 7) reset assincrono volta a travar todas
    wait until falling_edge(clk);
    reset_n <= '0';
    wait for 1 ns;
    confere(travas = "11111", "reset assincrono trava todas");
    wait for 2*TCLK;
    reset_n <= '1';
    avalon_read("00", x"0000001F", "CTRL apos segundo reset");

    wait for TCLK;
    if n_erros = 0 then
      report "tb_ip_trava: SUCESSO - todos os testes passaram" severity note;
    else
      report "tb_ip_trava: FALHOU com " & integer'image(n_erros) & " erro(s)" severity failure;
    end if;
    fim <= true;
    wait;
  end process;
end architecture;
