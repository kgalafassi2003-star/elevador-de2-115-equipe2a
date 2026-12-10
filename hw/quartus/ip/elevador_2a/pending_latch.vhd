-------------------------------------------------------------------------------
-- pending_latch.vhd
-- Memoria de chamadas pendentes (W bits) com limpeza Write-1-to-Clear (W1C).
--   q(i) <= '1'            quando set_pulso(i) = '1'  (botao pressionado)
--   q(i) <= '0'            quando clr(i) = '1'        (Nios escreveu '1' no bit)
-- Se set e clr chegarem no mesmo ciclo, o SET tem prioridade: nenhuma chamada
-- nova e perdida por causa de uma limpeza simultanea.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity pending_latch is
  generic (
    W : positive := 5
  );
  port (
    clk       : in  std_logic;
    reset_n   : in  std_logic;
    set_pulso : in  std_logic_vector(W-1 downto 0); -- pulso de 1 ciclo por chamada
    clr       : in  std_logic_vector(W-1 downto 0); -- pulso de limpeza (W1C)
    q         : out std_logic_vector(W-1 downto 0)  -- chamadas pendentes
  );
end entity;

architecture rtl of pending_latch is
  signal pend : std_logic_vector(W-1 downto 0) := (others => '0');
begin
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      pend <= (others => '0');
    elsif rising_edge(clk) then
      pend <= (pend and not clr) or set_pulso;
    end if;
  end process;

  q <= pend;
end architecture;
