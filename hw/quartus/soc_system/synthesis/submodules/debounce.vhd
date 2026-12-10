-------------------------------------------------------------------------------
-- debounce.vhd
-- Eliminador de repique (debouncer) de 1 bit: maquina de estados temporizada
-- com transicoes condicionais-temporizadas (Apostila Aula 04, Tabela 2).
--
--   SOLTO       (y=0) -> CONFIRMA_1  se x='1'
--   CONFIRMA_1  (y=0) -> PRESSIONADO se x='1' and t = T-1 ; -> SOLTO se x='0'
--   PRESSIONADO (y=1) -> CONFIRMA_0  se x='0'
--   CONFIRMA_0  (y=1) -> SOLTO       se x='0' and t = T-1 ; -> PRESSIONADO se x='1'
--
-- T = t_estab * f_clk. Padrao: 10 ms @ 50 MHz = 500 000 ciclos (19 bits).
-- O temporizador e zerado a cada mudanca de estado (regra da Aula 04, sec. 4).
-- A entrada x ja deve estar sincronizada (sync_2ff).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity debounce is
  generic (
    N_CICLOS : positive := 500000           -- T: ciclos de estabilizacao
  );
  port (
    clk     : in  std_logic;
    reset_n : in  std_logic;
    x       : in  std_logic;                -- entrada sincronizada (com repique)
    y       : out std_logic                 -- saida filtrada
  );
end entity;

architecture temporizada of debounce is
  type estados is (SOLTO, CONFIRMA_1, PRESSIONADO, CONFIRMA_0);
  signal pr_state, nx_state : estados;
  signal t : natural range 0 to N_CICLOS - 1;
begin
  -- registrador de estado
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      pr_state <= SOLTO;
    elsif rising_edge(clk) then
      pr_state <= nx_state;
    end if;
  end process;

  -- temporizador: zera na mudanca de estado e satura em T-1
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      t <= 0;
    elsif rising_edge(clk) then
      if pr_state /= nx_state then
        t <= 0;
      elsif t /= N_CICLOS - 1 then
        t <= t + 1;
      end if;
    end if;
  end process;

  -- logica de proximo estado e saida (Moore)
  process (pr_state, x, t)
  begin
    case pr_state is
      when SOLTO =>
        y <= '0';
        if x = '1' then nx_state <= CONFIRMA_1;
        else            nx_state <= SOLTO;
        end if;

      when CONFIRMA_1 =>
        y <= '0';
        if x = '0' then
          nx_state <= SOLTO;
        elsif t = N_CICLOS - 1 then
          nx_state <= PRESSIONADO;
        else
          nx_state <= CONFIRMA_1;
        end if;

      when PRESSIONADO =>
        y <= '1';
        if x = '0' then nx_state <= CONFIRMA_0;
        else            nx_state <= PRESSIONADO;
        end if;

      when CONFIRMA_0 =>
        y <= '1';
        if x = '1' then
          nx_state <= PRESSIONADO;
        elsif t = N_CICLOS - 1 then
          nx_state <= SOLTO;
        else
          nx_state <= CONFIRMA_0;
        end if;
    end case;
  end process;
end architecture;
