## 1. Verificación previa en Tepic

- [x] 1.1 Contra la base de testing de Tepic (`firebird-testing` si está conectado; si no, el desarrollador a
  mano), solo `SELECT`: (a) contar los trámites de cesión (motivo con `ES_TRANFERENCIA_CONTRATO = 1`) sin fila
  Eliminación/Modificación con `TIPO_CARACTER = 'Titular'`: son los que la regla nueva excluye; (b) contar los que
  tienen cedente Titular pero no Inserción con carácter Titular: son los de receptor inferido; (c) listar, para
  los trámites 190, 191, 293, 294 y 596, cliente, `ORDEN`, `TIPO_CAMBIO` y `TIPO_CARACTER` de cada fila.
  Verificación: los números y el listado quedan anotados en esta task. Si (a) excluye trámites que el
  desarrollador considera cesiones reales, o si en (c) el resultado esperado de la spec no se cumple, parar y
  revisar el change con `jkmate-update` antes del grupo 2.
  - Resultado 2026-10-21 (consultas corridas por el desarrollador en Tepic testing, con capturas):
    `CARACTER_TITULARES` de Tepic: 23 TITULAR (`Titular`), 1003 TITULAR SUSTITUTO (`Co-Titular`), 1 BENEFICIARIO
    (`Beneficiario`, baja 01/07/2022) y 1004 Beneficiarios (`Beneficiario`); el literal `'Titular'` coincide.
    (a) 0 trámites: la regla nueva no excluye ninguno. (b) 1 trámite: 191 (contrato 44613, JUICIO
    INTESTAMENTARIO). (c) 190: 25798 Eliminación Titular, 43372 Inserción Titular en `ORDEN` 2, 123698
    Modificación Beneficiario; 191: 25798 Eliminación Titular, 43372 Modificación Co-Titular, 123698 Modificación
    Beneficiario; 293: 1254 Eliminación Titular, 59325 Eliminación Co-Titular en `ORDEN` 255, 250315 Inserción
    Titular; 294: 250315 Eliminación Titular, 250318 Inserción Titular, 250321 Co-Titular y 250322/250323
    Beneficiario insertados. El trámite 596 no aparece en esta base (sin filas en `HIST_CONTRATOS_CLIENTES`).
    Estado actual: 43372 es Titular (`ORDEN` 1) en 44613 y 44614, con 123698 Co-Titular; 250318 es Titular en
    7499. Todo coincide con la spec; en 191 el receptor inferido es 43372 (123698 hoy es Co-Titular).

## 2. Base de datos

- [x] 2.1 Guardar el DDL actual de `PRV_GET_CESIONES_X_CONTRATO` (regla por `ORDEN`) en
  `db-scripts/consultageneralcliente/rollback/prv-get-cesiones-x-contrato-titular-rollback.sql`, extraído con
  `isql -ch ISO8859_1 -x` (o, si no hay `isql`, con `extract_ddl` envuelto en `SET TERM`), antes de aplicar 2.2.
  Verificación: el archivo existe, es solo ASCII y su cuerpo coincide con `extract_ddl` del SP actual
  (`ORDER BY H.ORDEN, H.COD_HISTORIAL` en el receptor).
  - Hecho 2026-10-21 con `extract_ddl` envuelto en `SET TERM` (no con `isql -x`: `isql` está instalado pero
    requería la password de la base en la línea de comandos). 106 líneas, solo ASCII, cuerpo igual al
    `extract_ddl` del SP actual.
- [x] 2.2 Revisar `db-scripts/consultageneralcliente/pendientes/prv-get-cesiones-x-contrato-titular.sql`
  (`CREATE OR ALTER` de `PRV_GET_CESIONES_X_CONTRATO`, misma firma y salida) contra design.md - Decisions y
  aplicarlo en DESARROLLO por el flujo de `jkmate-apply` (confirmación explícita del desarrollador junto con el
  rollback de 2.1). Verificación: el script es solo ASCII (`LC_ALL=C grep -n '[^[:print:][:space:]]'` sin
  resultados).
  - Aplicado 2026-10-21 a mano por el desarrollador en DESARROLLO y en Tepic testing (`firebird-escritura` no
    conectado en la sesión), con el contenido mostrado completo antes de correrlo. Solo ASCII verificado.
    Movido a `db-scripts/consultageneralcliente/aplicados/20261021-prv-get-cesiones-x-contrato-titular.sql`
    (`Server: manual`); respaldo renombrado a
    `rollback/20261021-prv-get-cesiones-x-contrato-titular-rollback.sql`.
- [x] 2.3 Una vez aplicado, verificar con `extract_ddl` (`type: procedure`) que `PRV_GET_CESIONES_X_CONTRATO`
  tiene el cuerpo nuevo (join a `CARACTER_TITULARES`, encabezado del 2026-10-21) y la misma firma (1 entrada, 9
  salidas), y que `SELECT * FROM PROC_GET_CESIONES_X_CLIENTE(25798)` ejecuta sin error en DESARROLLO (0 filas:
  DESARROLLO no tiene cesiones).
  - Verificado 2026-10-21: `extract_ddl` devuelve el cuerpo nuevo; `RDB$PROCEDURE_PARAMETERS` 1 entrada / 9
    salidas; `PROC_GET_CESIONES_X_CLIENTE(25798)` ejecuta y devuelve 0 filas.

## 3. Verificación en Tepic

- [x] 3.1 El desarrollador replica el script de 2.2 en la base de testing de Tepic y consulta
  `PROC_GET_CESIONES_X_CLIENTE` para 25798, 43372, 250315, 250318 y 123698. Esperado: trámite 294 Cedente 250315 /
  Receptor 250318 / `RECEPTOR_INFERIDO` 0; trámite 293 Cedente 1254 / Receptor 250315 (59325 no participa);
  trámite 191 Cedente 25798 / Receptor 43372 / `RECEPTOR_INFERIDO` 1; trámite 190 Cedente 25798 / Receptor 43372
  / `RECEPTOR_INFERIDO` 0; 123698 sin filas; los roles de cada cliente iguales a los del change
  anterior. Confirmación del desarrollador con captura.
  - Verificado 2026-10-21 en Tepic testing (captura del desarrollador, `UNION ALL` de los 5 clientes): 8 filas.
    25798: 191 Cedente (`RECEPTOR_INFERIDO` 1) y 190 Cedente (0); 43372: 191 Receptor (1) y 190 Receptor (0);
    250315: 293 Receptor y 294 Cedente; 250318: 293 "-" y 294 Receptor; cedente 1254 en 293; 123698 sin filas.
    Coincide con lo esperado; el único cambio visible respecto del change anterior es `RECEPTOR_INFERIDO` 0 en
    190.
- [x] 3.2 En Tepic, consultar en `abm/consultageneralcliente` un cliente que participaba solo en un trámite
  excluido según 1.1 (a), si existe, y confirmar que `GRILLA_CESIONES` ya no muestra ese trámite; y un cliente
  con cesiones para confirmar que la grilla se ve igual que antes (mismas 7 columnas). Confirmación del
  desarrollador con captura o descripción de lo visto.
  - Verificado 2026-10-21 en Tepic testing (capturas del desarrollador). Primera parte no aplica: 1.1 (a) dio 0
    trámites excluidos. Cliente 25798: panel "Cesiones de derechos" debajo de "Propuesta, Parcelas", 7 columnas,
    44613/191 y 44614/190, 10-03-2026, cedente 25798 - PALACIO SOTO MA. CONSUELO, receptor 43372 - LAMAS PALACIO
    MARIA ESTHER, Rol "Cedente", JUICIO INTESTAMENTARIO. Cliente 250318: 7499/293 (1254 - BENITEZ GONZALEZ
    SALVADOR → 250315 - ARIAS CASTELLANOS MARGARITA) y 7499/294 (250315 → 250318 - BENITEZ ARIAS MARIA E...),
    30-04-2026; la captura no incluye Rol/Motivo, que el SP devolvió como "-"/"Receptor" en 3.1.

## 4. Testing automatizado (Playwright)

- [x] 4.1 No hay cambios de formulario: `abm/consultageneralcliente` ya está en `playwright/formularios.json` y
  el smoke genérico (`playwright/specs/_smoke.spec.js`) lo cubre. Correr
  `npm test -- -g "consultageneralcliente"` (sin `npm install` dentro de `playwright/`) y verificar que pasa;
  no hay spec puntual que escribir.
  - Corrido 2026-10-21 con `--project=DESARROLLO`: `1002011519-consultageneralcliente abre y sus controles
    responden` pasó (1 passed, 0 fallas reales, 0 entornos inalcanzables, exit 0).
