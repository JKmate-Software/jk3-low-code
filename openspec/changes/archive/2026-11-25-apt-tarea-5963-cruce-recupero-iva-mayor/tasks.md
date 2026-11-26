# Tasks

Base de trabajo: **tepic-prod** (firebird-clientes, base `tepic-prod`), dentro de la excepción acordada
hasta ~2026-12-01. Todos los scripts son objetos nuevos (no hay rollback que extraer: cada uno trae su
inverso en el encabezado). `jkmate-apply` pide la confirmación del desarrollador sobre el grupo antes de
aplicarlos.

## 1. Tabla temporal y SP de cruce

- [x] 1.1 Aplicar `db-scripts/exportador_excel/pendientes/01-tmp-cruces-recupero-iva.sql` (GTT
  `TMP_CRUCES_RECUPERO_IVA` + índices `IX_TMP_CRUCES_REC_IVA_MOV` e `IX_TMP_CRUCES_REC_IVA_COMP`).
  Verificar en `RDB$RELATIONS` que la tabla existe con `RDB$RELATION_TYPE` de GTT `ON COMMIT DELETE ROWS`,
  que tiene las columnas `CUENTA`, `COD_MOVIMIENTO_FONDO`, `COD_TALONARIO`, `NRO_COMPROBANTE`, `ORIGEN` e
  `IMPORTE`, y que los dos índices existen.
- [x] 1.2 Aplicar `db-scripts/exportador_excel/pendientes/02-proc-list-cruce-recupero-iva.sql` y
  verificar `RDB$VALID_BLR = 1` para `PROC_LIST_CRUCE_RECUPERO_IVA`.
- [x] 1.3 Verificar la validación de parámetros: `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-30', '2026-09-01')`
  devuelve una fila con `RESULTADO = 0` y el mensaje de rango invertido; con una fecha `NULL` devuelve el
  mensaje de fechas faltantes.
- [x] 1.4 Verificar el cruce de un día con `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-18', '2026-09-18')` y anotar
  el tiempo de respuesta.
  - En `CUENTA = 'CLIENTES CONTADO'`: no lista 685937 (R-0001-00014729), ni el par 683981/686305
    (traslado), ni 685947/685958, 685953/685959, 685837/685976 y 687297/687355 (reversiones). Lista 686010
    como `REDONDEO` con `DIFERENCIA = 0.01`.
  - En `CUENTA = 'IVA TRASLADADO'`: elegir una factura hija (p. ej. H-0009-00075529) y un comprobante de
    contado (p. ej. F-0000-00001881) del reporte, y comprobar contra `DET_ASIENTOS` de la 4003 que no
    aparecen si su IVA coincide. Si aparecen, comprobar que la diferencia es real. Revisar a mano la
    explicación de cada fila de IVA del día.
- [x] 1.5 Verificar el mes: correr `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-01', '2026-09-30')`, anotar el
  tiempo de respuesta (si supera unos minutos, parar y reevaluar antes del grupo 2). Comprobar, por
  cuenta:
  - CLIENTES CONTADO: `SUM(DIFERENCIA)` es igual al total del reporte (11.694.902,96) menos el neto del
    mayor de la 4104 sin reversiones del mismo período, calculado con una consulta aparte sobre
    `ASIENTOS`/`DET_ASIENTOS`/`MOVIMIENTOS_FONDOS`.
  - IVA TRASLADADO: `SUM(DIFERENCIA)` es igual a `SUM(IVA)` del reporte menos el neto de la 4003 en
    asientos `MOD_VENTAS` no anulados del período, calculado aparte sobre
    `ASIENTOS`/`DET_ASIENTOS`/`ASIENTOS_MODULOS`. Como referencia, en septiembre el neto de la 4003 sin la
    provisión es 1.093.717,48.

  Registrar en el change las diferencias encontradas por cuenta y clasificación (resumen para la
  contadora).

  **Resultado (2026-11-25, tepic-prod):**
  - 1.4 (18/09/2026): CLIENTES CONTADO lista solo 686010 (C-C004-00022051) `REDONDEO` 0,01; no aparecen
    685937, el traslado 683981/686305 ni las reversiones. IVA TRASLADADO: 20 filas. H-0009-00075529 sale
    `REDONDEO` -0,01 (reporte 5,30, 4003 = 5,31 en el asiento 752203); H-0009-00075595 `IMPORTE_DISTINTO`
    -0,13 (74,23 vs 74,36); S-0001-00000420 y cuatro facturas P-0000 `SOLO_MAYOR` (facturadas el 18 y
    cobradas otro día: en el mes completo ya no aparecen). F-0000-00001881 no aparece.
  - 1.5 (septiembre): 3 min 43 s y 248 filas. `PROC_LIST_RECUPERO_IVA` solo tarda 3 min 35 s, así que el
    cruce agrega unos 8 s sobre lo que ya tarda el panel 914. Totales: CLIENTES CONTADO
    11.694.902,96 - 11.694.266,84 = 636,12; IVA TRASLADADO 1.095.652,05 - 1.093.717,48 = 1.934,57. Ambos
    coinciden con `SUM(DIFERENCIA)` del listado.

  | Cuenta | Clasificación | Filas | Diferencia |
  |---|---|---|---|
  | CLIENTES CONTADO | IMPORTE_DISTINTO | 1 | 636,00 |
  | CLIENTES CONTADO | REDONDEO | 19 | 0,13 |
  | CLIENTES CONTADO | SOLO_MAYOR | 1 | -0,01 |
  | IVA TRASLADADO | IMPORTE_DISTINTO | 10 | -845,40 |
  | IVA TRASLADADO | REDONDEO | 205 | -1,92 |
  | IVA TRASLADADO | SOLO_MAYOR | 8 | 1.832,91 |
  | IVA TRASLADADO | SOLO_REPORTE | 4 | 948,98 |

  Resumen para la contadora:
  - CLIENTES CONTADO: los 636,12 son el traslado T-AC00-00016853 (mov. 677711, cliente 51708), que está
    por 1.272 en el reporte y por 636 en el mayor; 0,12 de redondeos; y T-AC00-00017183 (mov. 693161),
    0,01 solo en el mayor.
  - IVA TRASLADADO, `SOLO_MAYOR`: notas de crédito del mes (N-0001-00004390/4407/4408 y
    G-0001-00000040/41/42/44/45), que suman los 1.832,91 debitados de la 4003. Tres de ellas
    compensan facturas de servicios que el reporte trae por el neto de la NC: S-0002-00000070 (-502,42),
    S-0003-00000039 (-107,59) y S-0003-00000038 (-65,52).
  - IVA TRASLADADO, `SOLO_REPORTE`: P-0000-00000294 (824,83, factura de agosto) y tres ventas
    migradas de Cantera (A-0001-00139885/141750/141759) cuyo asiento no cae en septiembre.
  - IVA TRASLADADO, otras `IMPORTE_DISTINTO`: H-0009-00072556 y 72557 (-128,60 cada una);
    H-0009-00074299 (81,03) y 77054 (6,69) del mismo cliente 51708 que el traslado de 636, que se
    compensan entre sí (87,72 contra 87,72); y tres hijas del cliente 51962 con -0,13 cada una.

## 2. Webservice y panel del exportador

- [x] 2.1 Aplicar `db-scripts/exportador_excel/pendientes/03-ws-proc-list-cruce-recupero-iva.sql` y verificar
  en `METODOS_WEBSERVICES` un único registro `PROC_LIST_CRUCE_RECUPERO_IVA` (`TIPO` `DATASET_SQL`,
  categoría 1000, `SSQL` con `@P_FECHA_DESDE, @P_FECHA_HASTA`) y en `PARAMS_METODOS_WEBSERV` sus dos
  parámetros `P_FECHA_DESDE`/`P_FECHA_HASTA` con `TIPO` `Date`.
- [x] 2.2 Aplicar `db-scripts/exportador_excel/pendientes/04-panel-control-recupero-iva.sql` y verificar en
  `PANELES` el panel "Control Recupero de IVA vs Mayor" con el `COD_METODO_WEBSERVICE` del
  punto 2.1, en `PARAMETROS_PANELES` sus parámetros `P_FECHA_DESDE` (Desde) y `P_FECHA_HASTA` (Hasta) con
  `TIPO_DATO` `Fecha`, y que `PROC_GET_WS_PANEL(<cod_panel>)` devuelva `RESULTADO = 1` y
  `NOMBRE_METODO = 'PROC_LIST_CRUCE_RECUPERO_IVA'`.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): el formulario `exportador_excel` ya está en
  `playwright/formularios.json` y lo cubre el smoke genérico (`npm test -- -g "exportador_excel"`). El
  formulario no cambia de estructura, así que no hay spec nuevo. Correrlo contra el entorno de producción
  de Tepic si está configurado en `playwright/local/`; si no, dejar constancia.
  **Constancia (2026-11-25):** `playwright/local/` solo tiene `DESARROLLO.json`. No hay entorno configurado para tepic-prod y el panel 929 existe solo ahí, así que el smoke no se corrió. Lo cubre la 3.2.
- [x] 3.2 Testing con Claude in Chrome: en tepic-prod, abrir `abm/exportador_excel`, elegir el panel nuevo
  en `cbPaneles`, presionar `btnConstruir` y verificar que aparezcan los campos Desde/Hasta. Cargar
  18/09/2026–18/09/2026, presionar `btnExportar` y verificar que se descargue el Excel con las columnas del
  SP (incluida `CUENTA`) y la fila de 686010 en CLIENTES CONTADO. Verificar en la consola que no haya errores de `PROC_GET_WS_PANEL` ni de
  `WebapiJKMT.exportar`.
  **Resultado (2026-11-25):** en `http://192.168.70.19:7000/abm/exportador_excel` el panel 929 aparece en
  `cbPaneles` y `btnConstruir` arma Desde/Hasta. La exportación del 18/09/2026 bajó
  `Control Recupero de IVA vs Mayor_20261125_190927.xlsx` (9.717 bytes) con las 13 columnas del SP
  (`CUENTA` primero) y 21 filas, iguales a la corrida por SQL: 686010 `REDONDEO` 0,01 en CLIENTES CONTADO
  y 20 en IVA TRASLADADO. Los acentos y la Ñ salen bien. En la consola no hay errores del exportador (solo
  `google is not defined` de `cMapJKMT.js`, que ya estaba). El clic sintético sobre `btnExportar` no
  disparó nada; con `$('#btnExportar').trigger('click')` sí. El desarrollador confirmó que en uso real el
  botón responde.
- [x] 3.3 Verificación manual: la contadora (o el desarrollador en su nombre) confirma que el Excel de
  septiembre sirve para conciliar contra sus mayores de CLIENTES CONTADO e IVA TRASLADADO. Necesita confirmación explícita
  del desarrollador, con captura o descripción de lo visto.
  **Confirmado (2026-11-25):** según el desarrollador, la contadora validó el Excel de septiembre y le
  sirve para conciliar. El análisis y la corrección de las diferencias quedan para otro change.

## Workflow follow-up

- Archivar con `jkmate-archive`. La subida al repositorio de migraciones (GTT, SP, webservice y panel) la
  hace el desarrollador al cerrar la excepción de tepic-prod.
