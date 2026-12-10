-------------------------------------------------------------------------------
-- tb_ip_motor_pwm.vhd - Testbench autoverificavel do ip_motor_pwm
-- Verifica:
--   * valores de reset (DUTY=0, DIRECAO=00, FREQUENCIA=1000)
--   * escrita/leitura dos 3 registradores e saturacao de DUTY em 100
--   * RQ-EL-12: duty < 20 % => PWM desligado; DIRECAO=00 => PWM desligado
--   * duty medido na saida (50 %, 80 %, 100 %, 30 % @ 1 kHz)
--   * frequencia medida na saida (10 kHz e 1 kHz)
--   * dir_a/dir_b/enable para 00, 01, 10 e 11 (codigo invalido => parado)
-- Para reduzir o tempo de simulacao usa-se f_PWM = 10 kHz na maior parte dos
-- testes (periodo de 100 us = 5000 ciclos de 20 ns).
-- ModelSim: vsim work.tb_ip_motor_pwm ; add wave -r /* ; run -all
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ip_motor_pwm is
end entity;

architecture sim of tb_ip_motor_pwm is
  constant TCLK : time := 20 ns;
  signal clk        : std_logic := '0';
  signal reset_n    : std_logic := '0';
  signal address    : std_logic_vector(1 downto 0) := "00";
  signal read, write, chipselect : std_logic := '0';
  signal readdata   : std_logic_vector(31 downto 0);
  signal writedata  : std_logic_vector(31 downto 0) := (others => '0');
  signal pwm_out, dir_a, dir_b, enable : std_logic;
  signal fim        : boolean := false;
begin
  clk <= not clk after TCLK/2 when not fim else '0';

  dut : entity work.ip_motor_pwm
    generic map (F_CLK => 50000000)
    port map (clk => clk, reset_n => reset_n, address => address, read => read,
              write => write, chipselect => chipselect, readdata => readdata,
              writedata => writedata, pwm_out => pwm_out, dir_a => dir_a,
              dir_b => dir_b, enable => enable);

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
                           esperado : in natural;
                           msg : in string) is
    begin
      wait until falling_edge(clk);
      address <= addr; chipselect <= '1'; read <= '1';
      wait for 1 ns;
      confere(to_integer(unsigned(readdata)) = esperado,
              msg & ": lido " & integer'image(to_integer(unsigned(readdata))) &
              " esperado " & integer'image(esperado));
      wait until rising_edge(clk);
      wait for 1 ns;
      chipselect <= '0'; read <= '0';
    end procedure;

    procedure avalon_write (addr : in std_logic_vector(1 downto 0);
                            dado : in natural) is
    begin
      wait until falling_edge(clk);
      address <= addr; writedata <= std_logic_vector(to_unsigned(dado, 32));
      chipselect <= '1'; write <= '1';
      wait until rising_edge(clk);
      wait for 1 ns;
      chipselect <= '0'; write <= '0';
    end procedure;

    -- conta ciclos com pwm_out = '1' em uma janela de n_ciclos
    procedure mede_duty (n_ciclos : in natural; esperado_pct : in natural;
                         tol_pct : in natural; msg : in string) is
      variable altos : natural := 0;
      variable pct_x10 : natural;
    begin
      for i in 1 to n_ciclos loop
        wait until rising_edge(clk);
        if pwm_out = '1' then altos := altos + 1; end if;
      end loop;
      pct_x10 := (altos * 1000) / n_ciclos;
      report msg & ": duty medido = " & integer'image(pct_x10 / 10) & "." &
             integer'image(pct_x10 mod 10) & " %" severity note;
      confere(pct_x10 + tol_pct*10 >= esperado_pct*10 and
              pct_x10 <= esperado_pct*10 + tol_pct*10,
              msg & ": duty fora da tolerancia");
    end procedure;

    -- mede o periodo entre duas bordas de subida de pwm_out (em ciclos)
    procedure mede_periodo (esperado : in natural; msg : in string) is
      variable n  : natural := 0;
      variable t0 : time;
    begin
      wait until rising_edge(pwm_out);   -- descarta a 1a borda (pode ser a da
      wait until rising_edge(pwm_out);   -- ligacao, no meio de um periodo)
      t0 := now;
      wait until rising_edge(pwm_out);
      n := (now - t0) / TCLK;
      report msg & ": periodo medido = " & integer'image(n) & " ciclos" severity note;
      confere(n + 2 >= esperado and n <= esperado + 2, msg & ": periodo incorreto");
    end procedure;
  begin
    wait for 3*TCLK;
    reset_n <= '1';
    wait for 2*TCLK;

    ---------------------------------------------------------------- reset
    avalon_read("00", 0,    "DUTY apos reset");
    avalon_read("01", 0,    "DIRECAO apos reset");
    avalon_read("10", 1000, "FREQUENCIA apos reset");
    confere(pwm_out = '0' and enable = '0' and dir_a = '0' and dir_b = '0',
            "saidas desligadas apos reset");

    ---------------------------------------------------- leitura/escrita
    avalon_write("00", 55);  avalon_read("00", 55,  "DUTY = 55");
    avalon_write("00", 127); avalon_read("00", 100, "DUTY saturado (127 -> 100)");
    avalon_write("00", 500); avalon_read("00", 100, "DUTY saturado (500 -> 100)");
    avalon_write("10", 12345); avalon_read("10", 12345, "FREQUENCIA = 12345");
    avalon_write("11", 99);  avalon_read("11", 0,   "endereco 0x0C");

    --------------------------------------------- direcao e sinais da ponte H
    avalon_write("01", 1);
    avalon_read("01", 1, "DIRECAO = 01");
    confere(dir_a = '1' and dir_b = '0' and enable = '1', "ponte H subindo");
    avalon_write("01", 2);
    avalon_read("01", 2, "DIRECAO = 10");
    confere(dir_a = '0' and dir_b = '1' and enable = '1', "ponte H descendo");
    avalon_write("01", 3);
    avalon_read("01", 3, "DIRECAO = 11 (lida como escrita)");
    confere(dir_a = '0' and dir_b = '0' and enable = '0', "codigo 11 tratado como parado");
    avalon_write("01", 0);
    confere(dir_a = '0' and dir_b = '0' and enable = '0', "ponte H parada");

    ------------------------------------------------ PWM a 10 kHz (5000 ciclos)
    avalon_write("10", 10000);

    -- 1) duty 15 % com motor subindo => tratado como 0 (RQ-EL-12)
    avalon_write("00", 15);
    avalon_write("01", 1);
    mede_duty(10000, 0, 0, "duty 15% subindo");

    -- 2) duty 20 % (limite minimo) => PWM ativo
    avalon_write("00", 20);
    mede_duty(10000, 20, 1, "duty 20% subindo");

    -- 3) duty 50 % subindo + medicao de periodo (5000 ciclos = 100 us)
    avalon_write("00", 50);
    mede_duty(10000, 50, 1, "duty 50% subindo");
    mede_periodo(5000, "periodo 10 kHz");

    -- 4) duty 80 % descendo
    avalon_write("00", 80);
    avalon_write("01", 2);
    mede_duty(10000, 80, 1, "duty 80% descendo");

    -- 5) duty 100 % => sempre em '1'
    avalon_write("00", 100);
    mede_duty(10000, 100, 0, "duty 100% descendo");

    -- 6) DIRECAO = 00 com duty 100 % => PWM desligado
    avalon_write("01", 0);
    mede_duty(10000, 0, 0, "duty 100% parado");

    -- 7) DIRECAO = 11 (invalida) => PWM desligado
    avalon_write("01", 3);
    mede_duty(10000, 0, 0, "duty 100% codigo 11");

    ---------------------------- PWM a 1 kHz (FREQUENCIA = 0 => padrao 1000)
    avalon_write("10", 0);
    avalon_write("00", 30);
    avalon_write("01", 1);
    mede_periodo(50000, "periodo 1 kHz (FREQUENCIA=0)");
    mede_duty(50000, 30, 1, "duty 30% @ 1 kHz");

    -- parada final
    avalon_write("01", 0);
    avalon_write("00", 0);
    wait for 10*TCLK;
    confere(pwm_out = '0' and enable = '0', "parada final");

    if n_erros = 0 then
      report "tb_ip_motor_pwm: SUCESSO - todos os testes passaram" severity note;
    else
      report "tb_ip_motor_pwm: FALHOU com " & integer'image(n_erros) & " erro(s)" severity failure;
    end if;
    fim <= true;
    wait;
  end process;
end architecture;
