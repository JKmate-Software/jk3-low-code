@echo off
REM Copiar como config-local.bat en la carpeta de la tarea, en el server del cliente.
REM config-local.bat NO se sube a git (.gitignore). Restringir sus permisos: ver README.md.
REM Lo lee actualizar-estados-deuda.bat dentro de su propio proceso.

set "ISC_USER=SYSDBA"
set "ISC_PASSWORD=CAMBIAR_POR_LA_PASSWORD"

REM Solo si isql no esta en C:\Program Files\Firebird\Firebird_3_0\isql.exe:
REM set "JK_ISQL=C:\ruta\isql.exe"

REM Dias que se guardan los logs (por defecto 30):
REM set "JK_LOG_DIAS=30"
