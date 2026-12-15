## Context

- En plenitud-test, `PROC_GRABAR_ACTPREMAS_SS` extiende los descuentos dentro del loop de
  configuraciones, justo antes de `PROC_RENOVAR_CONFIG_USU`. Lo hace solo con `CON_RENOVACION = 1`,
  `COD_TIPO_VENC IN (1, 4)`, `PCOD_CONTRATO_SS < 0` y `ES_PLENITUD = 1`:
  ```sql
  UPDATE DESCUENTOS_FIJOS_CUOTAS_PERIOD C
  SET C.HASTA_FECHA = C.HASTA_FECHA + 365
  WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
  AND C.HASTA_FECHA - C.DESDE_FECHA > 350 AND
  C.DESCUENTO <> 100;
  ```
- En DESARROLLO, `PROC_GRABAR_ACTPREMAS_SS` es una versión anterior: no tiene ese `UPDATE`, renueva
  con `PROC_RENOVAR_CONFIG` (solo tipo 1), llama a `PROC_RENOVAR_CONTRATO_SS[_X_CAT]` con 1 parámetro
  y a `ACT_CONFIG_DESDE_TEMP` (2 parámetros, sin sesión). La versión de Plenitud necesita objetos que
  faltan en DESARROLLO (ver proposal.md, Impact). El resto de lo que usa sí existe y con la misma
  firma: `PROC_RENOVAR_CONFIG_USU` (3), `GENERAR_CUOTAS_PERIODICAS` (2), `INCREMENTAR_FECHA`
  (`FECHA_RES`), `FORMATO_FECHA_PUNTO` (`FECHA_SALIDA`), `ACTUALIZAR_PRECIOS_SERV_SOC` (2),
  `GUARDAR_SERVICIOS_CONFIG` (1), las columnas `HOST`/`USUARIO`/`COD_USUARIO` de
  `CONFIG_CUOTA_PER_RENOVA` y `TABLA_PRECOMPILADORES`. DESARROLLO tiene `PRJ_PLENITUD` activo.
- `TIPO_DESCUENTO` guarda `'Porcentaje'` o `'Importe'` (en plenitud-test, `'Importe'` viene con
  espacios a la derecha: es `CHAR`). `DESCUENTO` es el porcentaje o el importe, según el tipo.
- **Prueba del 14/12/2026 en plenitud-test** (categoría 1188935, contrato 20928): con el campo
  Contrato cargado, el SP renovó el contrato por `PROC_RENOVAR_CONTRATO_SS_USU` y aplicó los importes,
  pero no extendió ningún descuento, ni siquiera con la regla anterior, porque el `UPDATE` está dentro
  de `IF (:PCOD_CONTRATO_SS < 0)`. Con el campo vacío, la extensión funcionó como se esperaba. Por
  eso se extiende el alcance al camino con contrato (decisión 3).
- **Reclamo del 15/12/2026** (plenitud-test, solicitud 230033, contrato 25674 de tipo de
  vencimiento 1): descuento de 18 % del 01/09/2026 al 31/12/2026, renovación con fecha de
  actualización 01/01/2027. No se extendió porque el 01/01 el descuento ya había vencido (por un día).
  Es el caso típico de Plenitud, así que se amplía la regla (decisión 2).
- No se pudo leer el SP en plenitud-prod (permiso denegado en la sesión de propuesta). El script parte
  de plenitud-test.

## Goals / Non-Goals

**Goals:**
- Un solo cambio de lógica en `PROC_GRABAR_ACTPREMAS_SS`: ampliar la condición del `UPDATE` existente.
- Que DESARROLLO quede con el mismo fuente que plenitud-test en los SPs del flujo de renovación
  masiva, para poder probar el cambio ahí.

**Non-Goals:**
- Corregir otras rarezas de la regla actual (p. ej. que `DESCUENTO <> 100` también excluye un
  descuento de importe de 100): el cliente pidió dejarla como está.
- Pasar los SPs sincronizados a las convenciones actuales (encabezado, `P_`, contrato
  `RESULTADO`/`MENSAJE_ERROR`): se copian tal cual para que DESARROLLO y Plenitud no difieran.

## Decisions

1. **Ampliar el `WHERE` del `UPDATE` existente con un `OR`,** en vez de agregar un segundo `UPDATE`.
   Con dos `UPDATE`, una fila que cumple las dos condiciones (10, 15 o 18 % de un año, vigente) se
   extendería dos veces. Con el `OR`, cada fila se actualiza una vez. Queda así:
   ```sql
   UPDATE DESCUENTOS_FIJOS_CUOTAS_PERIOD C
   SET C.HASTA_FECHA = C.HASTA_FECHA + 365
   WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
   AND (
     (C.HASTA_FECHA - C.DESDE_FECHA > 350 AND C.DESCUENTO <> 100)
     OR
     (TRIM(C.TIPO_DESCUENTO) = 'Porcentaje' AND C.DESCUENTO IN (10, 15, 18)
      AND C.DESDE_FECHA <= :PFECHA_DESDE AND C.HASTA_FECHA >= :PFECHA_DESDE - 1)
   );
   ```
   - `TRIM` por el `CHAR`. El filtro se aplica por `COD_CONFIGURACION` (índice de la PK), así que no
     afecta el rendimiento.
   - Con fechas nulas, las comparaciones dan `NULL` y la fila no entra, igual que con la regla
     actual.
   - Versión de los scripts 2.5 y 6.2: `:PFECHA_DESDE BETWEEN C.DESDE_FECHA AND C.HASTA_FECHA`
     (solo vigentes). El script 7 la amplía según la decisión 2.
2. **"Vigente" se mide contra `PFECHA_DESDE`** (fecha de actualización del formulario), no contra
   `CURRENT_DATE`, por decisión del cliente (comentario 1074 de la tarea #7223). Es el mismo criterio
   que el change `dm-ticket-75697`. **Además entra el descuento que vence el día anterior**
   (`HASTA_FECHA >= PFECHA_DESDE - 1`, script 7): si se renueva con fecha 01/01, un descuento que
   vence el 31/12 se extiende al 31/12 del año siguiente. Se eligió exactamente un día y no un margen
   mayor (p. ej. 30 días) para no revivir descuentos que se dejaron vencer a propósito. Lo decidió el
   desarrollador el 2026-12-15.
3. **El `UPDATE` sale del `IF (:PCOD_CONTRATO_SS < 0)`** (script 6) y queda dentro de
   `IF (:CON_RENOVACION = 1 AND :COD_TIPO_VENC IN (1,4))`, antes de `PROC_RENOVAR_CONFIG_USU`, que
   sigue dentro de su `IF`:
   ```sql
   IF (:CON_RENOVACION = 1 AND :COD_TIPO_VENC IN( 1,4)) THEN
   BEGIN
      IF(:ES_PLENITUD= 1 AND (:PCOD_CONTRATO_SS < 0 OR :AUXCONT = :PCOD_CONTRATO_SS)) THEN
      BEGIN
        UPDATE DESCUENTOS_FIJOS_CUOTAS_PERIOD C ... (el mismo UPDATE de la decisión 1)
      END

      IF (:PCOD_CONTRATO_SS < 0 )  THEN
      BEGIN
        EXECUTE PROCEDURE PROC_RENOVAR_CONFIG_USU(:COD_CONFIGURACION,:PCOD_USUARIO,:COD_CAT_MENSAJE);
      END
   END
   ```
   - Con el campo Contrato cargado, el resultado de la extensión no depende de cómo se grabó: se
     aplican las dos reglas, como sin contrato.
   - `:AUXCONT = :PCOD_CONTRATO_SS`: `AUXCONT` es el contrato de la solicitud (el SP ya lo lee al
     principio del loop). Con contrato cargado solo se renueva ese contrato; si la sesión trajera
     solicitudes de otro (p. ej., se cargó el contrato después de traer los datos), sin esta
     condición se extenderían descuentos de contratos que no se renovaron.
   - `PROC_RENOVAR_CONFIG_USU` sigue solo sin contrato informado: con contrato, las solicitudes se
     renuevan por `PROC_RENOVAR_CONTRATO_SS_USU`, como hoy.
   - Otros clientes (sin `PRJ_PLENITUD`) siguen sin extender. `PROC_RENOVAR_CONFIG_USU` (con el
     change 75697) sigue viendo las fechas nuevas porque el `UPDATE` corre antes.
4. **Sincronizar copiando de plenitud-test,** en vez de adaptar el cambio a la versión vieja de
   DESARROLLO: el objetivo es Plenitud, y una versión adaptada no se podría desplegar allá. Las
   cabeceras (parámetros y tipos) salen de `RDB$PROCEDURE_PARAMETERS` de plenitud-test; los cuerpos,
   de `RDB$PROCEDURE_SOURCE`, sin cambios.
5. **Orden de los scripts:** primero los objetos nuevos (de abajo hacia arriba en la cadena de
   llamadas), después `PROC_RENOVAR_CONTRATO_SS_X_CAT` y al final `PROC_GRABAR_ACTPREMAS_SS`, que
   necesita la firma de 3 parámetros de `X_CAT`.

## Risks / Trade-offs

- [Firebird 3 puede rechazar el cambio de firma de `PROC_RENOVAR_CONTRATO_SS_X_CAT` porque
  `PROC_GRABAR_ACTPREMAS_SS` depende de él] -> El script 4 solo agrega parámetros de entrada, no
  quita ni renombra el existente. Si igual falla por dependencias, parar (`jkmate-apply` se detiene
  en el primer error) y avisar al desarrollador. La salida es aplicar en una sola pasada manual:
  primero una versión de `PROC_GRABAR_ACTPREMAS_SS` sin la llamada a `X_CAT`, luego el script 4 y
  luego el 5. No improvisarlo sin su ok.
- [En DESARROLLO cambia más que la extensión: la renovación masiva pasa a usar
  `PROC_RENOVAR_CONFIG_USU` y `ACT_CONFIG_DESDE_TEMP_JK3`] -> Es el comportamiento de Plenitud, que
  es lo que se prueba. Otros clientes no reciben este SP desde DESARROLLO sin revisión.
- [plenitud-prod podría tener otra versión del SP] -> Antes de desplegar, comparar el fuente de
  plenitud-prod con el rollback de plenitud-test. Si difiere, rehacer el script 5 sobre la versión de
  prod.
- [Un descuento de 10, 15 o 18 % de vigencia corta se extiende 365 días desde su `HASTA_FECHA`
  actual, no hasta el fin del período renovado] -> Es la regla que pidió el cliente (+365, igual que
  hoy).

## Migration Plan

- **DESARROLLO:** scripts 1 a 6 ya aplicados; el 7 aplicado el 2026-12-15. Rollback del 7:
  `rollback/20261215-proc-grabar-actpremas-ss-descuento-dia-anterior-rollback.sql` (versión del script 6).
  Rollback del 6: su
  `rollback/proc-grabar-actpremas-ss-extension-descuentos-con-contrato-rollback.sql` (versión del
  script 5). Rollback completo: después del anterior,
  `rollback/20261214-proc-grabar-actpremas-ss-extension-descuentos-rollback.sql`, después
  `rollback/proc-renovar-contrato-ss-x-cat-rollback.sql`, y por último `DROP PROCEDURE` de los 3 SPs
  nuevos, en orden inverso (indicado en el encabezado de cada script).
- **Plenitud:** solo el script 7, que reemplaza al 5 y al 6 (los scripts 1 a 4 ya existen allá con
  el mismo fuente). Rollback: el fuente previo al change
  (`rollback/plenitud-proc-grabar-actpremas-ss-extension-descuentos-rollback.sql`). En plenitud-test,
  que ya tiene el script 6, el rollback del 7 vuelve al 6.
