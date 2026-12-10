@echo off
REM =============================================================================
REM gravar_no_kit.bat - Menu de gravacao e execucao no DE2-115 (Quartus 18.1)
REM UTFPR - SR OPT028 - Equipe 2A
REM =============================================================================
set "NIOS_SHELL=C:\intelFPGA_lite\18.1\nios2eds\Nios II Command Shell.bat"
set "QUARTUS_PGM=C:\intelFPGA_lite\18.1\quartus\bin64\quartus_pgm.exe"
cd /d "%~dp0"

:MENU
echo.
echo  =========================================================================
echo   EQUIPE 2A - GRAVACAO NO KIT DE2-115 (p2_reconfiguraveis)
echo  =========================================================================
echo   [1] Gravar FPGA - MODO MAQUETE (hw\quartus\output_files\elevador_de2_115.sof)
echo   [2] Gravar FPGA - P2_reconf CHAVES SW/LED (P2_reconf\hw\output_files\elevador_placa.sof)
echo   [3] Executar firmware final (sw\app\elevador.elf) + nios2-terminal
echo   [4] Executar autoteste M2 (sw\hello_m2\hello_m2.elf) + nios2-terminal
echo   [5] Abrir apenas o Nios II Terminal
echo   [6] Sair
echo.
set "OPCAO="
set /p OPCAO="Opcao: "
if "%OPCAO%"=="1" "%QUARTUS_PGM%" -m jtag -o "p;hw/quartus/output_files/elevador_de2_115.sof"
if "%OPCAO%"=="2" "%QUARTUS_PGM%" -m jtag -o "p;P2_reconf/hw/output_files/elevador_placa.sof"
if "%OPCAO%"=="3" call "%NIOS_SHELL%" bash -c "nios2-download -g sw/app/elevador.elf && nios2-terminal"
if "%OPCAO%"=="4" call "%NIOS_SHELL%" bash -c "nios2-download -g sw/hello_m2/hello_m2.elf && nios2-terminal"
if "%OPCAO%"=="5" call "%NIOS_SHELL%" bash -c "nios2-terminal"
if "%OPCAO%"=="6" goto :EOF
goto MENU
