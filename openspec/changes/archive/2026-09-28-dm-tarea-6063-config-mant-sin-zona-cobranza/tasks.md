## 1. Preparación

- [x] 1.1 Obtener el DDL vigente de `PROC_INSERT_CONFIG_MANT` con `extract_ddl` y confirmar que es la versión del change `ap-alta-cuotas-periodicas-mant-flujo-completo` (encabezado "Ultima modificacion: 2026-09-21", 11 entradas, salidas `COD_CONFIGURACION`/`RESULTADO`/`MENSAJE_ERROR`, V11 con `ZONA_COBRANZA_A_USAR`). Si difiere, parar y revisar con el desarrollador antes de seguir.
- [x] 1.2 Guardar ese DDL tal cual como rollback en `db-scripts/alta_cuotas_periodicas_mant/pendientes/proc_insert_config_mant-rollback-6063.sql` y verificar que el archivo existe.
- [x] 1.3 Confirmar con `query_database` (solo lectura, sobre `RDB$RELATION_CONSTRAINTS`/`RDB$INDEX_SEGMENTS`) que existe `FK_CAT_CUOTAS_PERIODICAS12` sobre `CAT_CUOTAS_PERIODICAS.COD_ZONA_COBRANZA_X_DEFECTO`. Si no existe, mantener el `EXISTS` contra `ZONA_COBRANZA` como validación adicional (design.md, Riesgos).

## 2. Script del SP

- [x] 2.1 Escribir el script en `db-scripts/alta_cuotas_periodicas_mant/pendientes/proc_insert_config_mant-sin-zona-cobranza.sql` (no ejecutarlo): un `CREATE OR ALTER PROCEDURE PROC_INSERT_CONFIG_MANT` que parta del DDL de 1.1 y aplique solo el diff de design.md (Decisión 2):
  - V11: `IF ((:COD_MEDIO_COBRO IS NULL) AND (:COD_ZONA_COBRANZA_X_DEFECTO IS NULL))`, con el `MENSAJE_ERROR` que nombra la categoría (`COD_CAT_EFECTIVA`) y no menciona códigos de zona.
  - `PROC_INSERT_MEDIOS_COBROS_API(:COD_CLIENTE, :COD_ZONA_COBRANZA_X_DEFECTO, '')`.
  - Borrar el `DECLARE VARIABLE ZONA_COBRANZA_A_USAR` y el `COALESCE(..., 10)`.
  - Actualizar el comentario de V11 y la línea "Ultima modificacion" del encabezado (fecha y referencia a la tarea 6063 y a este change).

  Verificar: un diff contra el archivo de 1.2 muestra solo esas líneas, no queda ningún `COALESCE(:COD_ZONA_COBRANZA_X_DEFECTO, 10)` y `grep -n ZONA_COBRANZA_A_USAR` no devuelve resultados.
- [x] 2.2 Mostrarle el script y el diff al desarrollador y esperar su confirmación explícita antes de ejecutar nada.

## 3. Aplicación en DESARROLLO (solo con confirmación)

- [x] 3.1 Con la confirmación de 2.2, ejecutar el script en DESARROLLO. `query_database` es solo lectura y no admite DDL, así que se le pide al desarrollador que lo corra manualmente. Cuando confirme que lo aplicó, mover el archivo a `db-scripts/alta_cuotas_periodicas_mant/aplicados/AAAAMMDD-proc_insert_config_mant-sin-zona-cobranza.sql`, junto con el de rollback, con el mismo prefijo de fecha.
- [x] 3.2 Verificar con `extract_ddl` que el SP vigente ya no contiene `ZONA_COBRANZA_A_USAR` ni el `COALESCE(..., 10)`, y que la firma sigue igual (11 entradas y 3 salidas, según `RDB$PROCEDURE_PARAMETERS`).

## 4. Verificación funcional (la ejecuta el desarrollador, porque el SP escribe datos)

- [x] 4.1 Rechazo: invocar `SELECT * FROM PROC_INSERT_CONFIG_MANT(...)` con `COD_MEDIO_COBRO` NULL y una categoría con `COD_ZONA_COBRANZA_X_DEFECTO` NULL (buscarla con `SELECT COD_CAT_CUOTA_PERIODICA FROM CAT_CUOTAS_PERIODICAS WHERE COD_ZONA_COBRANZA_X_DEFECTO IS NULL`). Esperado: `RESULTADO = 0`, `COD_CONFIGURACION` NULL, el mensaje nombra la categoría y no menciona zonas, y no hay filas nuevas en `MEDIOS_COBROS` ni en `CONFIG_CUOTAS_PERIODICAS`. El desarrollador confirma con la salida o una captura.
- [x] 4.2 Alta automática: misma invocación con una categoría con zona por defecto informada, dentro de una transacción que se revierte al terminar. Esperado: `RESULTADO = 1` y el `MEDIOS_COBROS` nuevo tiene `COD_ZONA_COBRANZA` igual a la zona de la categoría. El desarrollador confirma con la salida y confirma el rollback.
- [x] 4.3 Medio de cobro informado: invocación con un `COD_MEDIO_COBRO` existente del mismo cliente y una categoría sin zona, dentro de una transacción que se revierte. Esperado: `RESULTADO = 1` y ningún `MEDIOS_COBROS` nuevo. El desarrollador confirma con la salida.

## 5. Testing automatizado (Playwright)

- [x] 5.1 No se crea ni actualiza ningún spec en `playwright/specs/`. No existe `alta_cuotas_periodicas_mant.spec.js`, el camino nuevo no se alcanza desde la UI (el `BTN_GENERAR_CLICK` bloquea el envío sin medio de cobro) y el alta exitosa escribe datos reales. La regresión del consumidor se cubre en 6.1. Si el change `flujo-completo` agrega un spec del formulario, se agrega ahí el caso "alta con medio de cobro seleccionado → éxito".

## 6. Verificación manual

- [x] 6.1 Regresión del consumidor: en `abm/alta_cuotas_periodicas_mant` (proceso 111741591), generar un alta con medio de cobro seleccionado usando `BTN_GENERAR`. Esperado: "Se han guardado las cuotas con éxito" y la configuración creada. El desarrollador confirma con una captura. Confirmado por el desarrollador (DMEDINA, 23/09/2026), sin captura adjunta.

## 7. Coordinación y cierre

- [x] 7.1 Avisarle a APELAEZ (comentario en la tarea 6063) que el diff debe incorporarse al script del change `ap-alta-cuotas-periodicas-mant-flujo-completo`, o aplicarse siempre después de él. Verificar que el comentario figure en `listar_comentarios_tarea`.
- [x] 7.2 Honduras: antes de aplicar allí, repetir 1.1 y 1.3 contra esa instancia. Si coinciden, se usa el mismo script, siempre con confirmación explícita. El desarrollador confirma la aplicación.
