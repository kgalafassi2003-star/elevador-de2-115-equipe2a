-------------------------------------------------------------------------------
-- tb_ip_botoes.vhd - Testbench autoverificavel do ip_botoes
-- Verifica:
--   * CHAMADAS = 0 apos reset
--   * repique (pulsos menores que T) NAO gera chamada
--   * pressionamento estavel gera chamada no bit correto
--   * chamada permanece memorizada depois que o botao e solto
--   * W1C: escrever '1' limpa somente os bits escritos; '0' nao altera
--   * botao mantido pressionado nao regera chamada apos a limpeza (borda)
--   * varias chamadas simultaneas
--   * prioridade do SET sobre o CLR no mesmo ciclo (pending_latch)
--   * generic ATIVO_BAIXO = true (segunda instancia)
-- DEBOUNCE_CICLOS reduzido para 20 ciclos para acelerar a simulacao
-- (no hardware: 500 000 ciclos = 10 ms @ 50 MHz).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ip_botoes is
end entity;

architecture sim of tb_ip_botoes is
  constant TCLK : time := 20 ns;
  constant TDB  : positive := 20;            -- ciclos de debounce na simulacao
  signal clk        : std_logic := '0';
  signal reset_n    : std_logic := '0';
  signal address    : std_logic_vector(1 downto 0) := "00";
  signal read, write, chipselect : std_logic := '0';
  signal readdata   : std_logic_vector(31 downto 0);
  signal readdata_b : std_logic_vector(31 downto 0);
  signal writedata  : std_logic_vector(31 downto 0) := (others => '0');
  signal botoes     : std_logic_vector(4 downto 0) := (others => '0');
  signal botoes_n   : std_logic_vector(4 downto 0) := (others => '1');
  -- pending_latch isolado
  signal pl_set, pl_clr, pl_q : std_logic_vector(4 downto 0) := (others => '0');
  signal fim        : boolean := false;
begin
  clk <= not clk after TCLK/2 when not fim else '0';

  dut : entity work.ip_botoes
    generic map (DEBOUNCE_CICLOS => TDB, ATIVO_BAIXO => false)
    port map (clk => clk, reset_n => reset_n, address => address, read => read,
              write => write, chipselect => chipselect, readdata => readdata,
              writedata => writedata, botoes => botoes);

  dut_ativo_baixo : entity work.ip_botoes
    generic map (DEBOUNCE_CICLOS => TDB, ATIVO_BAIXO => true)
    port map (clk => clk, reset_n => reset_n, address => address, read => read,
              write => write, chipselect => chipselect, readdata => readdata_b,
              writedata => writedata, botoes => botoes_n);

  dut_latch : entity work.pending_latch
    generic map (W => 5)
    port map (clk => clk, reset_n => reset_n, set_pulso => pl_set,
              clr => pl_clr, q => pl_q);

  estimulo : process
    variable n_erros : natural := 0;

    procedure confere (cond : in boolean; msg : in string) is
    begin
      if not cond then
        report "ERRO " & msg severity error;
        n_erros := n_erros + 1;
      end if;
    end procedure;

    procedure avalon_read (esperado : in std_logic_vector(4 downto 0);
                           msg : in string) is
    begin
      wait until falling_edge(clk);
      address <= "00"; chipselect <= '1'; read <= '1';
      wait for 1 ns;
      confere(readdata = (x"000000" & "000" & esperado),
              msg & ": lido " & integer'image(to_integer(unsigned(readdata))) &
              " esperado " & integer'image(to_integer(unsigned(esperado))));
      wait until rising_edge(clk);
      wait for 1 ns;
      chipselect <= '0'; read <= '0';
    end procedure;

    procedure avalon_write (dado : in std_logic_vector(4 downto 0)) is
    begin
      wait until falling_edge(clk);
      address <= "00"; writedata <= x"000000" & "000" & dado;
      chipselect <= '1'; write <= '1';
      wait until rising_edge(clk);
      wait for 1 ns;
      chipselect <= '0'; write <= '0';
    end procedure;

    procedure ciclos (n : in natural) is
    begin
      for i in 1 to n loop wait until rising_edge(clk); end loop;
    end procedure;

    -- tempo para sync (2) + debounce (TDB) + borda + latch, com folga
    procedure espera_filtro is
    begin
      ciclos(TDB + 8);
    end procedure;

    -- pressiona o botao i com repique e depois estabiliza
    procedure pressiona_com_repique (i : in natural) is
    begin
      for k in 1 to 4 loop
        botoes(i) <= '1'; ciclos(3);
        botoes(i) <= '0'; ciclos(2);
      end loop;
      botoes(i) <= '1';
    end procedure;
  begin
    wait for 3*TCLK;
    reset_n <= '1';
    wait for 2*TCLK;

    -- 1) reset
    avalon_read("00000", "CHAMADAS apos reset");

    -- 2) apenas repique (pulsos < TDB) nao gera chamada
    for k in 1 to 6 loop
      botoes(2) <= '1'; ciclos(TDB/2);
      botoes(2) <= '0'; ciclos(3);
    end loop;
    espera_filtro;
    avalon_read("00000", "repique curto nao gera chamada");

    -- 3) pressionamento com repique seguido de nivel estavel => chamada no 2.o
    pressiona_com_repique(2);
    espera_filtro;
    avalon_read("00100", "chamada 2.o andar");

    -- 4) solta o botao: chamada continua memorizada
    botoes(2) <= '0';
    espera_filtro;
    avalon_read("00100", "chamada memorizada apos soltar");

    -- 5) escrever '0' nao altera; escrever '1' em outro bit nao altera
    avalon_write("00000");
    avalon_read("00100", "W0 nao limpa");
    avalon_write("01011");
    avalon_read("00100", "W1C em outros bits nao limpa o 2.o");

    -- 6) W1C limpa o bit 2
    avalon_write("00100");
    avalon_read("00000", "W1C limpa chamada do 2.o");

    -- 7) botao mantido pressionado: limpa e nao regera (deteccao de borda)
    botoes(4) <= '1';
    espera_filtro;
    avalon_read("10000", "chamada 4.o andar");
    avalon_write("10000");
    ciclos(5);
    avalon_read("00000", "botao mantido nao regera chamada");
    botoes(4) <= '0';
    espera_filtro;

    -- 8) varias chamadas (Terreo, 1.o e 3.o) e limpeza parcial
    botoes <= "01011";
    espera_filtro;
    botoes <= "00000";
    espera_filtro;
    avalon_read("01011", "chamadas T, 1 e 3");
    avalon_write("00001");
    avalon_read("01010", "limpa somente Terreo");
    avalon_write("11111");
    avalon_read("00000", "limpa todas");

    -- 9) instancia ATIVO_BAIXO: botao 1 em '0' = pressionado
    botoes_n(1) <= '0';
    espera_filtro;
    botoes_n(1) <= '1';
    espera_filtro;
    wait until falling_edge(clk);
    chipselect <= '1'; read <= '1';
    wait for 1 ns;
    confere(readdata_b(4 downto 0) = "00010", "ATIVO_BAIXO: chamada 1.o andar");
    wait until rising_edge(clk);
    wait for 1 ns;
    chipselect <= '0'; read <= '0';

    -- 10) pending_latch: SET tem prioridade sobre CLR no mesmo ciclo
    wait until falling_edge(clk);
    pl_set <= "00001";
    wait until falling_edge(clk);
    pl_set <= "00000";
    confere(pl_q = "00001", "latch: set");
    pl_set <= "00001"; pl_clr <= "00001";        -- set e clr simultaneos
    wait until falling_edge(clk);
    pl_set <= "00000"; pl_clr <= "00000";
    confere(pl_q = "00001", "latch: set vence clr simultaneo");
    pl_clr <= "00001";
    wait until falling_edge(clk);
    pl_clr <= "00000";
    confere(pl_q = "00000", "latch: clr");

    wait for TCLK;
    if n_erros = 0 then
      report "tb_ip_botoes: SUCESSO - todos os testes passaram" severity note;
    else
      report "tb_ip_botoes: FALHOU com " & integer'image(n_erros) & " erro(s)" severity failure;
    end if;
    fim <= true;
    wait;
  end process;
end architecture;
