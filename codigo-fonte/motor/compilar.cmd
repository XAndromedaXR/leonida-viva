@echo off
rem Compila o Leonida Motor com o Visual Studio Build Tools 2022. Uso: compilar.cmd [teste]
setlocal
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1
cd /d "%~dp0"
if not exist saida mkdir saida
set OPC=/nologo /std:c++17 /O2 /MT /W4 /EHsc /utf-8 /LD
cl %OPC% leonida_motor.cpp /Fo:saida\ /Fe:saida\novo.dll /link /INCREMENTAL:NO /IMPLIB:saida\novo.lib || exit /b 1
if "%1"=="teste" cl %OPC% /DORIGEM="L\"%CD:\=\\%\\saida\\leonida_motor.dll\"" teste\carregador.cpp /Fo:saida\ /Fe:saida\LeonidaMotorTeste.asi /link /INCREMENTAL:NO /IMPLIB:saida\teste.lib || exit /b 1
copy /y saida\novo.dll saida\leonida_motor.dll >nul
copy /y saida\novo.dll saida\LeonidaMotor.asi >nul
if not exist ..\plugins mkdir ..\plugins
copy /y saida\novo.dll ..\plugins\LeonidaMotor.asi >nul
del /q saida\novo.* saida\*.obj saida\*.lib saida\*.exp 2>nul
echo pronto
