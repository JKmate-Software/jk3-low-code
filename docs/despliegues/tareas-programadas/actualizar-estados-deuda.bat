@echo off
REM ---------------------------------------------------------------------------
REM Recalculo de estados de deuda, una transaccion (COMMIT) por solicitud.
REM Generico para todos los clientes: lo que cambia por cliente (que solicitudes
REM y con que SP) vive en su generador .sql. Ver README.md de esta carpeta.
REM
REM Uso:
REM   actualizar-estados-deuda.bat <base> <generador.sql>
REM   ej.: actualizar-estados-deuda.bat 127.0.0.1:D:\Bases\ZUNDA.FDB generar-estados-deuda-x-dias.sql
REM
REM Configuracion: config-local.bat en esta misma carpeta (solo en el server, nunca
REM en git; ver config-local.ejemplo.bat). Se lee dentro de este proceso: las
REM variables no quedan en la maquina ni afectan a otras bases del server.
REM   ISC_PASSWORD  obligatoria (nunca escribirla en este archivo)
REM   ISC_USER      opcional, por defecto SYSDBA
REM   JK_ISQL       opcional, ruta de isql.exe (por defecto Firebird 3)
REM   JK_LOG_DIAS   opcional, dias que se guardan los logs (por defecto 30)
REM
REM Pasos:
REM   1) isql corre el generador y escribe logs\ejecutar_<generador>_<fecha>.sql
REM      (una linea EXECUTE PROCEDURE ...; COMMIT; por solicitud)
REM   2) isql ejecuta ese script; eco y errores en logs\<generador>_<fecha>.log
REM
REM Codigo de salida:
REM   0  termino OK (o no habia solicitudes para procesar)
REM   1  no se pudo generar el script: no se ejecuto nada
REM   2  termino con errores: buscar "Statement failed" en el log
REM ---------------------------------------------------------------------------
setlocal EnableExtensions

set "DB=%~1"
set "GEN=%~2"
if "%DB%"=="" goto :uso
if "%GEN%"=="" goto :uso

if exist "%~dp0config-local.bat" call "%~dp0config-local.bat"

set "ISQL=%JK_ISQL%"
if "%ISQL%"=="" set "ISQL=C:\Program Files\Firebird\Firebird_3_0\isql.exe"
set "LOG_DIAS=%JK_LOG_DIAS%"
if "%LOG_DIAS%"=="" set "LOG_DIAS=30"
set "CHARSET=ISO8859_1"
if "%ISC_USER%"=="" set "ISC_USER=SYSDBA"

cd /d "%~dp0"
if not exist logs mkdir logs

if "%ISC_PASSWORD%"=="" (
    call :msg "ERROR: falta ISC_PASSWORD. Crear config-local.bat en esta carpeta (ver config-local.ejemplo.bat)."
    exit /b 1
)
if not exist "%ISQL%" (
    call :msg "ERROR: no se encontro isql en %ISQL%. Definir JK_ISQL."
    exit /b 1
)
if not exist "%GEN%" (
    call :msg "ERROR: no existe el generador %GEN% en %~dp0"
    exit /b 1
)

for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "TS=%%i"
set "NOMBRE=%~n2"
set "SCRIPT=logs\ejecutar_%NOMBRE%_%TS%.sql"
set "LOG=logs\%NOMBRE%_%TS%.log"

call :msg "Inicio %NOMBRE% sobre %DB%"

REM -b: corta ante el primer error del generador. -m: el error queda en el archivo.
"%ISQL%" -q -b -m -ch %CHARSET% -i "%GEN%" -o "%SCRIPT%" "%DB%"
if errorlevel 1 (
    call :msg "ERROR: fallo el generador. Detalle en %SCRIPT%. No se ejecuto nada."
    exit /b 1
)
if not exist "%SCRIPT%" (
    call :msg "ERROR: el generador no produjo %SCRIPT%. No se ejecuto nada."
    exit /b 1
)

set "CANT=0"
for /f %%c in ('find /c "EXECUTE PROCEDURE" ^< "%SCRIPT%"') do set "CANT=%%c"
if "%CANT%"=="0" (
    call :msg "Nada para procesar (0 solicitudes). Fin OK."
    goto :limpiar_ok
)
call :msg "Solicitudes a procesar: %CANT% (log: %LOG%)"

REM Sin -b: ante un error sigue con la siguiente solicitud.
REM -e: eco de cada sentencia, para saber en que solicitud quedo si se corta.
REM -m: errores al mismo log.
"%ISQL%" -q -e -m -ch %CHARSET% -i "%SCRIPT%" -o "%LOG%" "%DB%"
set "ERR_ISQL=%errorlevel%"

findstr /c:"Statement failed" "%LOG%" >nul
if not errorlevel 1 goto :con_errores
if not "%ERR_ISQL%"=="0" goto :con_errores

call :msg "Fin OK: %CANT% solicitudes procesadas."
goto :limpiar_ok

:con_errores
call :msg "Fin CON ERRORES: buscar Statement failed en %LOG%"
call :limpiar
exit /b 2

:limpiar_ok
call :limpiar
exit /b 0

:limpiar
forfiles /p "%~dp0logs" /m *.* /d -%LOG_DIAS% /c "cmd /c del @path" >nul 2>&1
exit /b 0

:msg
echo [%date% %time%] %~1
>> "%~dp0logs\corridas.log" echo [%date% %time%] %~1
exit /b 0

:uso
echo Uso: %~nx0 ^<base^> ^<generador.sql^>
echo   ej.: %~nx0 127.0.0.1:D:\Bases\ZUNDA.FDB generar-estados-deuda-x-dias.sql
exit /b 1
