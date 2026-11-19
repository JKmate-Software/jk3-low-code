## 1. BD

- [x] 1.1 Extraer el estado actual completo de `PROC_LLAMADA_A_SERVICIO_SEP` (vía `extract_ddl`) a
      `db-scripts/funeraria_art/rollback/20261105-proc-llamada-a-servicio-sep-param-faltante-rollback.sql`,
      antes de aplicar el fix.
- [x] 1.2 Escribir `CREATE OR ALTER PROCEDURE PROC_LLAMADA_A_SERVICIO_SEP` en
      `db-scripts/funeraria_art/pendientes/20261105-proc-llamada-a-servicio-sep-param-faltante.sql`:
      mismo cuerpo vigente (DDL extraído de DESARROLLO), con un único cambio — agregar `, NULL` como
      21er argumento (`COD_LISTA_PRECIO_ARTICULO`) en la llamada a
      `PROC_INGRESO_ARTS_SERVICIO_SEP(...)` dentro del `FOR` que recorre
      `CALL_CENTER_LLAMADAS_ARTICULOS`. Sin ningún otro cambio en el cuerpo del procedure.

## 2. Aplicación

- [x] 2.1 Pedir confirmación explícita del desarrollador antes de ejecutar el script de 1.2 (destino
      DESARROLLO). Tras aplicarlo, mover el archivo a `db-scripts/funeraria_art/aplicados/` con prefijo
      de fecha.

## 3. Verificación manual

Fix puntual sobre un procedure, sin cambios de controles/eventos de UI — no amerita Playwright (la
suite es smoke de apertura de formulario, no valida el circuito de negocio) salvo como exploración
previa opcional.

- [x] 3.1 En PLENITEST, convertir una llamada con al menos un artículo cargado
      (`CALL_CENTER_LLAMADAS_ARTICULOS`) a servicio de sepelio desde `llamada_art` (o
      `consulta_llamadas_cc`/`llamada_cob_paq`) y confirmar que ya no falla con `COD_ERROR = -7`: el
      servicio se crea y el artículo queda insertado en `SERVICIO_SEPELIO_ARTICULOS`. Confirmado por el
      desarrollador (2026-11-05): correcto.
- [x] 3.2 Confirmar que `COD_MONEDA`/`COTIZACION`/`MONTO` del artículo insertado quedan iguales a los
      valores ya resueltos en `CALL_CENTER_LLAMADAS_ARTICULOS` (el `UPDATE` de corrección posterior de
      `PROC_LLAMADA_A_SERVICIO_SEP`, ya existente, sigue sobrescribiéndolos) — sin regresión en el
      comportamiento de pesificación de esta conversión. Confirmado por el desarrollador (2026-11-05):
      correcto.
- [x] 3.3 Si hay un caso de prueba con contrato previo asociado (`COD_CONTRATO_PREV`) disponible,
      confirmar que esa rama de `PROC_LLAMADA_A_SERVICIO_SEP` (baja de contrato / actualización de
      cuota) sigue funcionando igual que antes — el `CREATE OR ALTER` reescribe el procedure completo.
      Confirmado por el desarrollador (2026-11-05): correcto.
