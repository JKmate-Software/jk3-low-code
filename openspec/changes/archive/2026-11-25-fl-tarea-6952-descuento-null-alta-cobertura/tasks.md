# Tasks

## 1. PROC_INS_COB_LLAMADA_COMPL (abm/llamada_cob_paq)

- [x] 1.1 Respaldar el DDL vigente de `PROC_INS_COB_LLAMADA_COMPL` con `extract_ddl` de `jk3-*`,
  envuelto en `SET TERM`, en
  `db-scripts/llamada_cob_paq/rollback/proc-ins-cob-llamada-compl-descuento-null-rollback.sql`.
  Verificar que el archivo existe, compila sintácticamente y su cuerpo coincide con el de la base.
- [x] 1.2 Aplicar `db-scripts/llamada_cob_paq/pendientes/proc-ins-cob-llamada-compl-descuento-null.sql`,
  que hace `COALESCE(SUM(A.MONTO), 0)` y `COALESCE(SUM(A.DESCUENTO), 0)` en el `SELECT` sobre
  `COBERTURA` y agrega el encabezado de comentario. Verificar antes, con un diff contra el rollback
  1.1, que las únicas diferencias son los dos `COALESCE` y el encabezado. Verificar después, con
  `extract_ddl`, que la base tiene la versión nueva.
- [x] 1.3 Probar en DESARROLLO con una cobertura de entidad sin filas en
  `COBERTURAS_ARTICULOS_FACTURAR`. Buscarla con `SELECT` por `firebird-desarrollo`; si no hay
  ninguna, crear el fixture en `db-scripts/llamada_cob_paq/datos-prueba/`. Agregarla en
  `abm/llamada_cob_paq` y verificar que no hay error, que `CALL_CENTER_COBERTURAS` queda con
  `DESCUENTO = 0` y `MONTO_CUBRE = 0` (`SELECT`), y que una cobertura con artículos sigue dando el
  mismo monto y descuento que antes.

## 2. PROC_INSERT_COBERTURA_X_CODIGO (abm/funeraria_cob_paq)

- [x] 2.1 Respaldar el DDL vigente de `PROC_INSERT_COBERTURA_X_CODIGO` con `extract_ddl` de
  `jk3-*`, envuelto en `SET TERM`, en
  `db-scripts/funeraria_cob_paq/rollback/proc-insert-cobertura-x-codigo-descuento-null-rollback.sql`.
  Verificar que el archivo existe y su cuerpo coincide con el de la base.
- [x] 2.2 Aplicar `db-scripts/funeraria_cob_paq/pendientes/proc-insert-cobertura-x-codigo-descuento-null.sql`,
  con el mismo cambio (`COALESCE` en `SUM(A.MONTO)` y `SUM(A.DESCUENTO)`) más el encabezado.
  Verificar antes, con un diff contra el rollback 2.1, que no hay otras diferencias. Verificar
  después con `extract_ddl`.
- [x] 2.3 Probar en DESARROLLO agregando en `abm/funeraria_cob_paq` (webservice `Insertar_Cob_Sep`)
  una cobertura sin artículos a facturar. Verificar que no hay error y que `SERVICIO_SEPELIO_ENTIDADES`
  queda con `DESCUENTO = 0` y `MONTO_CUBRE = 0` (`SELECT`).

## 3. Testing

- Testing automatizado (Playwright): `abm/llamada_cob_paq` y `abm/funeraria_cob_paq` ya están en
  `playwright/formularios.json`, así que el smoke genérico los cubre sin spec nuevo:
  `npm test -- -g "llamada_cob_paq"` y `npm test -- -g "funeraria_cob_paq"`. El smoke no ejercita
  el alta de cobertura: el caso de negocio se verifica en 1.3 y 2.3.
- [x] 3.1 Correr el smoke de ambos formularios y verificar que pasa.
- Verificación manual: no hace falta. 1.3 y 2.3 se verifican con `SELECT` sobre las tablas
  destino.

## Workflow follow-up

- Archivar con `jkmate-archive`. La migración de los dos SPs se sube a ClienteFlutterMigraciones
  para llevar el fix a la base del cliente que reportó el error.
