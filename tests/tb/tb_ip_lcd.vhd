-------------------------------------------------------------------------------
-- tb_ip_lcd.vhd - Testbench autoverificavel do ip_lcd
-- Verifica:
--   * STATUS = 0 apos reset e = 1 ao fim da inicializacao
--   * buffer de texto com espacos apos reset
--   * escrita e leitura dos 32 registradores de caractere
--   * escrita em STATUS e sem chipselect e ignorada
--   * sequencia de inicializacao do HD44780 e tempos minimos
--   * o texto escrito chega as posicoes corretas do display (modelo do LCD)
-- F_CLK = 1 MHz na simulacao (1 ciclo = 1 us); no hardware, 50 MHz.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ip_lcd is
end entity;

architecture sim of tb_ip_lcd is
  constant TCLK : time := 1 us;
  signal clk        : std_logic := '0';
  signal reset_n    : std_logic := '0';
  signal address    : std_logic_vector(5 downto 0) := (others => '0');
  signal read, write, chipselect : std_logic := '0';
  signal readdata   : std_logic_vector(31 downto 0);
  signal writedata  : std_logic_vector(31 downto 0) := (others => '0');
  signal lcd_data   : std_logic_vector(7 downto 0);
  signal lcd_rs, lcd_rw, lcd_en, lcd_on : std_logic;
  signal fim        : boolean := false;

  constant LINHA1 : string(1 to 16) := "Andar:2 SUBINDO ";
  constant LINHA2 : string(1 to 16) := "Chamadas: --2-4 ";

  type ddram_t is array (0 to 127) of integer range 0 to 255;
  signal ddram      : ddram_t := (others => 0);
  type seq_t is array (0 to 9) of integer;
  signal primeiros  : seq_t := (others => -1);   -- rs*256 + byte
  signal n_bytes    : natural := 0;
  signal erros_lcd  : natural := 0;
begin
  clk <= not clk after TCLK/2 when not fim else '0';

  dut : entity work.ip_lcd
    generic map (F_CLK => 1000000)
    port map (clk => clk, reset_n => reset_n, address => address, read => read,
              write => write, chipselect => chipselect, readdata => readdata,
              writedata => writedata, lcd_data => lcd_data, lcd_rs => lcd_rs,
              lcd_rw => lcd_rw, lcd_en => lcd_en, lcd_on => lcd_on);

  -- modelo simplificado do HD44780: captura na borda de descida de E
  modelo : process
    variable ac      : natural := 0;
    variable subida  : time;
    variable ocupado : time := 15 ms;          -- espera minima apos energizar
    variable rs_v    : std_logic;
    variable d_v     : std_logic_vector(7 downto 0);
    variable b       : natural;
  begin
    wait until rising_edge(lcd_en);
    subida := now;
    rs_v := lcd_rs; d_v := lcd_data;
    if now < ocupado then
      report "ERRO byte enviado com o display ocupado" severity error;
      erros_lcd <= erros_lcd + 1;
    end if;
    wait until falling_edge(lcd_en);
    if (now - subida) < 450 ns or lcd_rs /= rs_v or lcd_data /= d_v or lcd_rw /= '0' then
      report "ERRO temporizacao/estabilidade do pulso E" severity error;
      erros_lcd <= erros_lcd + 1;
    end if;
    b := to_integer(unsigned(d_v));
    if n_bytes <= 9 then
      if rs_v = '1' then primeiros(n_bytes) <= 256 + b;
      else               primeiros(n_bytes) <= b;
      end if;
    end if;
    n_bytes <= n_bytes + 1;
    ocupado := now + 37 us;
    if rs_v = '0' then
      if b >= 128 then
        ac := b - 128;
      elsif b = 1 then
        ac := 0;
        ddram <= (others => 32);
        ocupado := now + 1520 us;
      end if;
    else
      ddram(ac) <= b;
      ac := (ac + 1) mod 128;
    end if;
  end process;

  estimulo : process
    variable n_erros : natural := 0;
    variable lido    : natural;

    procedure confere (cond : in boolean; msg : in string) is
    begin
      if not cond then
        report "ERRO " & msg severity error;
        n_erros := n_erros + 1;
      end if;
    end procedure;

    procedure avalon_read (ender : in natural; esperado : in natural; msg : in string) is
    begin
      wait until falling_edge(clk);
      address <= std_logic_vector(to_unsigned(ender, 6)); chipselect <= '1'; read <= '1';
      wait for TCLK/4;
      lido := to_integer(unsigned(readdata));
      confere(lido = esperado, msg & " (end. " & integer'image(ender) & "): lido " &
              integer'image(lido) & " esperado " & integer'image(esperado));
      wait until rising_edge(clk);
      wait for TCLK/10;
      chipselect <= '0'; read <= '0';
    end procedure;

    procedure avalon_write (ender : in natural; dado : in natural; cs : in std_logic := '1') is
    begin
      wait until falling_edge(clk);
      address <= std_logic_vector(to_unsigned(ender, 6));
      writedata <= std_logic_vector(to_unsigned(dado, 32));
      chipselect <= cs; write <= '1';
      wait until rising_edge(clk);
      wait for TCLK/10;
      chipselect <= '0'; write <= '0';
    end procedure;

    constant INIT : seq_t := (16#38#, 16#38#, 16#38#, 16#38#, 16#08#, 16#01#,
                              16#06#, 16#0C#, 16#80#, 256 + 32);
  begin
    wait for 5 * TCLK;
    reset_n <= '1';

    avalon_read(32, 0, "STATUS apos reset");
    for i in 0 to 31 loop
      avalon_read(i, 32, "buffer apos reset");
    end loop;
    confere(lcd_on = '1', "lcd_on");

    wait for 60 ms;
    avalon_read(32, 1, "STATUS apos inicializacao");
    for i in 0 to 9 loop
      confere(primeiros(i) = INIT(i), "sequencia de inicializacao, byte " & integer'image(i));
    end loop;

    for i in 0 to 15 loop
      avalon_write(i,      character'pos(LINHA1(i + 1)));
      avalon_write(16 + i, character'pos(LINHA2(i + 1)));
    end loop;
    for i in 0 to 15 loop
      avalon_read(i,      character'pos(LINHA1(i + 1)), "readback linha 1");
      avalon_read(16 + i, character'pos(LINHA2(i + 1)), "readback linha 2");
    end loop;

    avalon_write(32, 0);                       -- STATUS e somente leitura
    avalon_write(0, 90, '0');                  -- sem chipselect
    avalon_write(40, 90);                      -- endereco nao mapeado
    avalon_read(32, 1, "STATUS somente leitura");
    avalon_read(0, character'pos(LINHA1(1)), "escrita ignorada");
    avalon_read(8, character'pos(LINHA1(9)), "endereco nao mapeado nao altera");
    avalon_read(40, 0, "leitura nao mapeada");

    wait for 10 ms;                            -- varios ciclos de reenvio
    for i in 0 to 15 loop
      confere(ddram(i) = character'pos(LINHA1(i + 1)),
              "display linha 1 col " & integer'image(i));
      confere(ddram(64 + i) = character'pos(LINHA2(i + 1)),
              "display linha 2 col " & integer'image(i));
    end loop;

    reset_n <= '0';
    wait for 3 * TCLK;
    avalon_read(32, 0, "STATUS em reset");
    avalon_read(0, 32, "buffer limpo no reset");

    confere(erros_lcd = 0, "erros no modelo do display");
    if n_erros = 0 then
      report "tb_ip_lcd: SUCESSO - todos os testes passaram" severity note;
    else
      report "tb_ip_lcd: FALHOU com " & integer'image(n_erros) & " erro(s)" severity failure;
    end if;
    fim <= true;
    wait;
  end process;
end architecture;
