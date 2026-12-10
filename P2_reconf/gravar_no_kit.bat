@echo off
REM =============================================================================
REM gravar_no_kit.bat - Projeto P2_reconf (100% na placa DE2-115: Chaves SW + LEDs)
REM =============================================================================
set "NIOS_SHELL=C:\intelFPGA_lite\18.1\nios2eds\Nios II Command Shell.bat"
set "QUARTUS_PGM=C:\intelFPGA_lite\18.1\quartus\bin64\quartus_pgm.exe"
cd /d "%~dp0"

:MENU
echo.
echo  =====================================================================
echo   P2_reconf - ELEVADOR 100%% NA PLACA DE2-115 (CHAVES SW + LEDS)
echo  =====================================================================
echo   [1] Gravar FPGA (hw\output_files\elevador_placa.sof)
echo   [2] Baixar e Iniciar Firmware (sw\app\elevador.elf) + Terminal
echo   [3] Abrir apenas o Nios II Terminal
echo   [4] Tudo de uma vez (Gravar FPGA + Iniciar Firmware + Terminal)
echo   [5] Sair
echo.
set "OPCAO="
set /p OPCAO="Opcao: "
if "%OPCAO%"=="1" "%QUARTUS_PGM%" -m jtag -o "p;hw/output_files/elevador_placa.sof"
if "%OPCAO%"=="2" call "%NIOS_SHELL%" bash -c "nios2-download -g sw/app/elevador.elf && nios2-terminal"
if "%OPCAO%"=="3" call "%NIOS_SHELL%" bash -c "nios2-terminal"
if "%OPCAO%"=="4" (
  "%QUARTUS_PGM%" -m jtag -o "p;hw/output_files/elevador_placa.sof"
  if not errorlevel 1 call "%NIOS_SHELL%" bash -c "nios2-download -g sw/app/elevador.elf && nios2-terminal"
)
if "%OPCAO%"=="5" goto :EOF
goto MENU
