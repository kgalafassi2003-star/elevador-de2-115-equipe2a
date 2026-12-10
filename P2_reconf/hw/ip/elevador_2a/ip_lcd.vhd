-------------------------------------------------------------------------------
-- ip_lcd.vhd  -  Controlador do LCD 16x2 (HD44780) do DE2-115  (RQ-EL-08)
-- Avalon-MM Slave, enderecamento por palavra, readLatency = 0.
--
--   Offset       Palavra  Nome       Acesso  Bits   Descricao
--   0x00..0x3C   0..15    LINHA1     R/W     [7:0]  caracteres ASCII da linha 1
--   0x40..0x7C   16..31   LINHA2     R/W     [7:0]  caracteres ASCII da linha 2
--   0x80         32       STATUS     R       [0]    '1' = inicializacao concluida
--
-- O Nios II apenas escreve o texto no buffer de 32 caracteres. O hardware faz
-- a inicializacao do display e o reenvia continuamente, respeitando os tempos
-- do HD44780, de modo que o firmware nunca precisa esperar pelo LCD.
-- Somente escrita no display (lcd_rw = '0'); em vez de ler o busy flag, cada
-- byte e seguido por um tempo fixo com folga.
-- O modulo LCD do DE2-115 nao tem backlight (LCD_BLON nao e utilizado).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ip_lcd is
  generic (
    F_CLK : positive := 50000000              -- frequencia de clk em Hz (>= 1 MHz)
  );
  port (
    clk        : in  std_logic;
    reset_n    : in  std_logic;
    address    : in  std_logic_vector(5 downto 0);
    read       : in  std_logic;
    write      : in  std_logic;
    chipselect : in  std_logic;
    readdata   : out std_logic_vector(31 downto 0);
    writedata  : in  std_logic_vector(31 downto 0);
    -- conduit
    lcd_data   : out std_logic_vector(7 downto 0);
    lcd_rs     : out std_logic;
    lcd_rw     : out std_logic;
    lcd_en     : out std_logic;
    lcd_on     : out std_logic
  );
end entity;

architecture rtl of ip_lcd is
  constant CICLOS_US : positive := F_CLK / 1000000;

  constant T_ENERGIA : positive := 40000 * CICLOS_US;  -- 40 ms apos energizar
  constant T_BORDA   : positive := 1 * CICLOS_US;      -- setup, pulso E e hold
  constant T_CMD     : positive := 50 * CICLOS_US;     -- comando/dado comum
  constant T_CLEAR   : positive := 2000 * CICLOS_US;   -- limpar display
  constant T_INIT1   : positive := 5000 * CICLOS_US;   -- 1.o function set
  constant T_INIT2   : positive := 200 * CICLOS_US;    -- 2.o function set

  constant PASSO_REFRESH : natural := 8;               -- 1.o passo do laco
  constant PASSO_ULTIMO  : natural := 41;

  type buffer_t is array (0 to 31) of std_logic_vector(7 downto 0);
  signal texto : buffer_t := (others => x"20");        -- espacos

  type estado_t is (ENERGIZANDO, CARREGA, PREPARA, PULSO_E, RETEM, EXECUTA);
  signal estado : estado_t := ENERGIZANDO;
  signal t      : natural range 0 to T_ENERGIA - 1 := 0;
  signal espera : natural range 1 to T_INIT1 := T_CMD;
  signal passo  : natural range 0 to PASSO_ULTIMO := 0;
  signal pronto : std_logic := '0';
  signal data_r : std_logic_vector(7 downto 0) := (others => '0');
  signal rs_r   : std_logic := '0';
  signal en_r   : std_logic := '0';
begin
  lcd_data <= data_r;
  lcd_rs   <= rs_r;
  lcd_en   <= en_r;
  lcd_rw   <= '0';
  lcd_on   <= '1';

  -- escrita no buffer de texto
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      texto <= (others => x"20");
    elsif rising_edge(clk) then
      if chipselect = '1' and write = '1' and address(5) = '0' then
        texto(to_integer(unsigned(address(4 downto 0)))) <= writedata(7 downto 0);
      end if;
    end if;
  end process;

  -- leitura combinacional (readLatency = 0)
  process (chipselect, read, address, texto, pronto)
  begin
    readdata <= (others => '0');
    if chipselect = '1' and read = '1' then
      if address(5) = '0' then
        readdata(7 downto 0) <= texto(to_integer(unsigned(address(4 downto 0))));
      elsif address = "100000" then
        readdata(0) <= pronto;
      end if;
    end if;
  end process;

  -- sequenciador do HD44780: inicializacao seguida de reenvio continuo
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      estado <= ENERGIZANDO;
      t      <= 0;
      espera <= T_CMD;
      passo  <= 0;
      pronto <= '0';
      data_r <= (others => '0');
      rs_r   <= '0';
      en_r   <= '0';
    elsif rising_edge(clk) then
      case estado is
        when ENERGIZANDO =>
          if t = T_ENERGIA - 1 then
            t <= 0;
            estado <= CARREGA;
          else
            t <= t + 1;
          end if;

        when CARREGA =>                       -- registra o byte deste passo
          rs_r   <= '0';
          espera <= T_CMD;
          case passo is
            when 0      => data_r <= x"38"; espera <= T_INIT1;  -- 8 bits, 2 linhas
            when 1      => data_r <= x"38"; espera <= T_INIT2;
            when 2 | 3  => data_r <= x"38";
            when 4      => data_r <= x"08";                     -- display off
            when 5      => data_r <= x"01"; espera <= T_CLEAR;  -- clear
            when 6      => data_r <= x"06";                     -- entry mode
            when 7      => data_r <= x"0C";                     -- display on
            when 8      => data_r <= x"80";                     -- inicio linha 1
            when 25     => data_r <= x"C0";                     -- inicio linha 2
            when 9 to 24 =>
              rs_r <= '1'; data_r <= texto(passo - 9);
            when others =>                                      -- 26 to 41
              rs_r <= '1'; data_r <= texto(passo - 10);
          end case;
          t <= 0;
          estado <= PREPARA;

        when PREPARA =>                       -- setup de RS/DATA
          if t = T_BORDA - 1 then
            t <= 0; en_r <= '1'; estado <= PULSO_E;
          else
            t <= t + 1;
          end if;

        when PULSO_E =>                       -- E em nivel alto
          if t = T_BORDA - 1 then
            t <= 0; en_r <= '0'; estado <= RETEM;
          else
            t <= t + 1;
          end if;

        when RETEM =>                         -- hold de RS/DATA
          if t = T_BORDA - 1 then
            t <= 0; estado <= EXECUTA;
          else
            t <= t + 1;
          end if;

        when EXECUTA =>                       -- tempo de execucao do display
          if t >= espera - 1 then
            t <= 0;
            if passo = PASSO_ULTIMO then
              passo <= PASSO_REFRESH;
            else
              passo <= passo + 1;
            end if;
            if passo = PASSO_REFRESH - 1 then
              pronto <= '1';
            end if;
            estado <= CARREGA;
          else
            t <= t + 1;
          end if;
      end case;
    end if;
  end process;
end architecture;
