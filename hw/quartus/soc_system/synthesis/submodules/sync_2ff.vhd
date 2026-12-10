-------------------------------------------------------------------------------
-- sync_2ff.vhd
-- Sincronizador de 2 flip-flops (W bits) para sinais assincronos externos.
-- Reduz a probabilidade de metaestabilidade nas entradas GPIO (sensores e
-- botoes) antes que elas sejam usadas na logica sincrona de 50 MHz.
-- Projeto: Controlador de Elevador - SR OPT028 - Equipe 2A (UTFPR 2026-2)
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity sync_2ff is
  generic (
    W : positive := 1                       -- largura do barramento
  );
  port (
    clk : in  std_logic;
    d   : in  std_logic_vector(W-1 downto 0); -- entrada assincrona
    q   : out std_logic_vector(W-1 downto 0)  -- saida sincronizada
  );
end entity;

architecture rtl of sync_2ff is
  signal ff1, ff2 : std_logic_vector(W-1 downto 0) := (others => '0');
  -- impede que o Quartus funda os registradores com outra logica
  attribute altera_attribute : string;
  attribute altera_attribute of ff1 : signal is "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS";
begin
  process (clk)
  begin
    if rising_edge(clk) then
      ff1 <= d;
      ff2 <= ff1;
    end if;
  end process;

  q <= ff2;
end architecture;
