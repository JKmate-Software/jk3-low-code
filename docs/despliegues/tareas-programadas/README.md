# Tarea programada: recálculo de estados de deuda

Recalcula todas las noches el estado de deuda de las solicitudes de cuotas periódicas, **con un
COMMIT por solicitud**: no hay una transacción larga, y si falla una solicitud no se deshace el resto.
Es el mismo esquema que ya corre en Honduras, generalizado para cualquier cliente.

Change de origen: `fl-ticket-72649-tarea-programada-estados-deuda` (ticket 72649).

## Archivos

| Archivo | Qué es |
|---|---|
| `actualizar-estados-deuda.bat` | Común a todos los clientes. No se edita por cliente. |
| `generar-estados-deuda-x-dias.sql` | Generador para clientes con estados por días de atraso (`abm/estados_deudas` con rangos). Zunda. |
| `generar-estados-deuda-honduras.sql` | Generador de Honduras (su propia política, `PROC_ACT_EST_DEU_CUOPER_X_CODCF`). |
| `config-local.ejemplo.bat` | Plantilla de `config-local.bat`: contraseña de la base y opciones. El `config-local.bat` real existe solo en el server y nunca se sube a git. |

## Cómo funciona

1. El `.bat` corre el generador con isql, y eso escribe
   `logs\ejecutar_<generador>_<fecha>.sql`, con una línea
   `EXECUTE PROCEDURE <SP>(<cod>); COMMIT;` por solicitud.
2. Después ejecuta ese script con isql. Si una sentencia falla, sigue con la siguiente. El eco de
   cada sentencia y los errores quedan en `logs\<generador>_<fecha>.log`.
3. Cada inicio y fin queda registrado en `logs\corridas.log`.
4. Al terminar, borra los archivos de `logs\` que tengan más de `JK_LOG_DIAS` días.

Códigos de salida (el *Resultado de la última ejecución* del Programador de tareas):

| Código | Significado |
|---|---|
| 0 | Terminó OK, o no había solicitudes para procesar. |
| 1 | No se pudo generar el script: faltan parámetros, `config-local.bat` (o su `ISC_PASSWORD`), isql o el generador, o el generador falló (por ejemplo, no conecta a la base). **No se ejecutó nada.** El motivo está en `corridas.log` o en el `ejecutar_*.sql`. |
| 2 | Terminó con errores. Buscar `Statement failed` en el `.log`: la línea anterior dice en qué solicitud falló. Las demás se procesaron. |

## Generador de un cliente (contrato)

Es un `.sql` que, ejecutado por isql, **imprime** las sentencias a ejecutar. No ejecuta nada por
su cuenta. Sigue estas reglas:

- Empieza con `SET HEADING OFF; SET COUNT OFF; SET LIST OFF;`.
- Por cada solicitud, un `SELECT` que imprime `EXECUTE PROCEDURE <SP>(<cod>); COMMIT;`. El `.bat`
  cuenta las líneas `EXECUTE PROCEDURE` para saber cuántas solicitudes hay. El SP tiene que ser
  público y ejecutable (`PROC_*`), nunca un `PRV_*`.
- No usa `OUTPUT` (la salida la decide el `.bat`) ni `SET BAIL`.
- Puede terminar imprimiendo un `SELECT` de resumen, que queda al final del log.

Para un cliente nuevo con otra política, copiá un generador, cambiá el SP y el filtro, y guardalo
como `generar-estados-deuda-<cliente>.sql`. Si el filtro copia el de un SP de recorrido masivo,
decilo en el encabezado, para mantenerlos iguales.

## Instalación en el server del cliente

1. **Base**: aplicar las migraciones del change, que traen el SP por solicitud. Para días de
   atraso son la `codScript` 144 y la de este change (`PROC_ACT_EST_DEU_DIAS_X_CODCF`).
Todo se hace desde una consola **como administrador** (Inicio, `cmd`, clic derecho, "Ejecutar como
administrador"). Los ejemplos usan la carpeta `D:\jakemate\base\CLIENTE\TAREAS` y la base
`D:\jakemate\base\CLIENTE.fdb`: reemplazalas por las del cliente.

2. **Carpeta**: copiar el `.bat`, el generador del cliente y `config-local.ejemplo.bat` a una
   carpeta fija del server, una por base (por ejemplo, al lado de la base). Ahí se crea `logs\`.
3. **Contraseña**: copiar `config-local.ejemplo.bat` como `config-local.bat` y, adentro, reemplazar
   `CAMBIAR_POR_LA_PASSWORD` por la contraseña de SYSDBA de esa base. Si isql no está en
   `C:\Program Files\Firebird\Firebird_3_0\isql.exe`, completar también `JK_ISQL`.
   - El `.bat` lo lee dentro de su propio proceso: la contraseña **no** queda en variables de
     Windows ni afecta a otras bases o programas del server. No usar `setx /M`.
   - Dejarlo legible solo para administradores y SYSTEM:
     ```
     icacls D:\jakemate\base\CLIENTE\TAREAS\config-local.bat /inheritance:r /grant:r *S-1-5-32-544:F *S-1-5-18:F
     ```
     (`S-1-5-32-544` = Administradores, `S-1-5-18` = SYSTEM; los SID sirven en Windows en español
     o en inglés.)
4. **Prueba a mano**, con la base como la escribe isql (`127.0.0.1:<ruta del .fdb>`):
   ```
   cd /d D:\jakemate\base\CLIENTE\TAREAS
   actualizar-estados-deuda.bat 127.0.0.1:D:\jakemate\base\CLIENTE.fdb generar-estados-deuda-x-dias.sql
   echo %errorlevel%
   ```
   Tiene que terminar con `Fin OK` y `0`. Revisar el `.log` y el resumen del final.
5. **Tarea programada**, todas las noches a las 02:00, como SYSTEM (no pide contraseña de Windows),
   en una sola línea. Si hay varias bases, usar un nombre de tarea por base:
   ```
   schtasks /Create /TN "JK\Estados de deuda CLIENTE" /SC DAILY /ST 02:00 /RU SYSTEM /RL HIGHEST /TR "\"D:\jakemate\base\CLIENTE\TAREAS\actualizar-estados-deuda.bat\" 127.0.0.1:D:\jakemate\base\CLIENTE.fdb generar-estados-deuda-x-dias.sql"
   ```
   - Correrla una vez para probarla: `schtasks /Run /TN "JK\Estados de deuda CLIENTE"`.
   - Ver el resultado: `schtasks /Query /TN "JK\Estados de deuda CLIENTE" /V /FO LIST`, campo *Último
     resultado*.
   - El Programador de tareas no inicia una segunda instancia mientras corre la anterior (es la
     opción por defecto). No ejecutes el `.bat` a mano mientras corre la tarea.
   - Elegí un horario fuera del de los procesos que tocan `CONFIG_CUOTAS_PERIODICAS`, como la
     generación de cuotas o los cobros.

## Rollback

- Quitar la tarea: `schtasks /Delete /TN "JK\Estados de deuda CLIENTE" /F`. Sin ella no se recalcula nada
  más.
- Los estados ya asignados quedan como están. Para volver atrás los de un cliente, seguir el rollback
  de su despliegue (Zunda: `docs/despliegues/zunda/fl-72649-README.md`).
- El SP por solicitud se puede borrar si ningún generador lo usa:
  `DROP PROCEDURE PROC_ACT_EST_DEU_DIAS_X_CODCF;`.
