@echo off
REM =============================================================================
REM gerar_e_compilar.bat - Gera o SoC (Platform Designer) e compila no Quartus 18.1
REM Duplo clique nesta pasta (hw\quartus). Nao use caminhos com espacos ou acentos.
REM Se o Quartus estiver em outra pasta, ajuste a linha QUARTUS18.
REM =============================================================================
setlocal
set "QUARTUS18=C:\intelFPGA_lite\18.1\quartus"
cd /d "%~dp0"
if not exist "%QUARTUS18%\bin64\quartus_sh.exe" (
  echo ERRO: Quartus 18.1 nao encontrado em %QUARTUS18%
  goto FIM
)

echo ^>^> 1/2 Gerando o HDL do SoC ^(Platform Designer^)
"%QUARTUS18%\sopc_builder\bin\qsys-generate.exe" soc_system.qsys --synthesis=VHDL --output-directory=soc_system --search-path="ip/**/*,$" --family="Cyclone IV E" --part=EP4CE115F29C7
if errorlevel 1 goto ERRO

echo ^>^> 2/2 Compilando o projeto elevador_de2_115
"%QUARTUS18%\bin64\quartus_sh.exe" --flow compile elevador_de2_115
if errorlevel 1 goto ERRO

echo.
echo OK: output_files\elevador_de2_115.sof
goto FIM
:ERRO
echo.
echo FALHOU: veja as mensagens acima.
:FIM
pause
