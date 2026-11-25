# Tasks

Base de trabajo: **tepic-prod** (firebird-clientes, base `tepic-prod`), dentro de la excepción acordada
hasta ~2026-12-01. Todos los scripts son objetos nuevos (no hay rollback que extraer: cada uno trae su
inverso en el encabezado). `jkmate-apply` pide la confirmación del desarrollador sobre el grupo antes de
aplicarlos.

## 1. Tabla temporal y SP de cruce

- [ ] 1.1 Aplicar `db-scripts/exportador_excel/pendientes/01-tmp-cruces-recupero-iva.sql` (GTT
  `TMP_CRUCES_RECUPERO_IVA` + índice `IX_TMP_CRUCES_REC_IVA_MOV`) y verificar en `RDB$RELATIONS` que la
  tabla existe con `RDB$RELATION_TYPE` de GTT `ON COMMIT DELETE ROWS` y que el índice existe.
- [ ] 1.2 Aplicar `db-scripts/exportador_excel/pendientes/02-proc-list-cruce-recupero-iva.sql` y
  verificar `RDB$VALID_BLR = 1` para `PROC_LIST_CRUCE_RECUPERO_IVA`.
- [ ] 1.3 Verificar la validación de parámetros: `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-30', '2026-09-01')`
  devuelve una fila con `RESULTADO = 0` y el mensaje de rango invertido; con una fecha `NULL` devuelve el
  mensaje de fechas faltantes.
- [ ] 1.4 Verificar el cruce de un día: `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-18', '2026-09-18')` no lista
  685937 (R-0001-00014729), ni el par 683981/686305 (traslado), ni 685947/685958, 685953/685959,
  685837/685976 y 687297/687355 (reversiones). Lista 686010 como `REDONDEO` con `DIFERENCIA = 0.01`.
  Anotar el tiempo de respuesta.
- [ ] 1.5 Verificar el mes: correr `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-01', '2026-09-30')`, anotar el
  tiempo de respuesta (si supera unos minutos, parar y reevaluar antes del grupo 2) y comprobar que
  `SUM(DIFERENCIA)` es igual a la diferencia entre el total del reporte (11.694.902,96) y el neto del mayor
  sin reversiones del mismo período, calculado con una consulta aparte sobre `ASIENTOS`/`DET_ASIENTOS`/
  `MOVIMIENTOS_FONDOS`. Registrar en el change las diferencias encontradas por clasificación (resumen
  para la contadora).

## 2. Webservice y panel del exportador

- [ ] 2.1 Aplicar `db-scripts/exportador_excel/pendientes/03-ws-proc-list-cruce-recupero-iva.sql` y verificar
  en `METODOS_WEBSERVICES` un único registro `PROC_LIST_CRUCE_RECUPERO_IVA` (`TIPO` `DATASET_SQL`,
  categoría 1000, `SSQL` con `@P_FECHA_DESDE, @P_FECHA_HASTA`) y en `PARAMS_METODOS_WEBSERV` sus dos
  parámetros `P_FECHA_DESDE`/`P_FECHA_HASTA` con `TIPO` `Date`.
- [ ] 2.2 Aplicar `db-scripts/exportador_excel/pendientes/04-panel-control-recupero-iva.sql` y verificar en
  `PANELES` el panel "Control Recupero de IVA vs Clientes Contado" con el `COD_METODO_WEBSERVICE` del
  punto 2.1, en `PARAMETROS_PANELES` sus parámetros `P_FECHA_DESDE` (Desde) y `P_FECHA_HASTA` (Hasta) con
  `TIPO_DATO` `Fecha`, y que `PROC_GET_WS_PANEL(<cod_panel>)` devuelva `RESULTADO = 1` y
  `NOMBRE_METODO = 'PROC_LIST_CRUCE_RECUPERO_IVA'`.

## 3. Testing

- [ ] 3.1 Testing automatizado (Playwright): el formulario `exportador_excel` ya está en
  `playwright/formularios.json` y lo cubre el smoke genérico (`npm test -- -g "exportador_excel"`). El
  formulario no cambia de estructura, así que no hay spec nuevo. Correrlo contra el entorno de producción
  de Tepic si está configurado en `playwright/local/`; si no, dejar constancia.
- [ ] 3.2 Testing con Claude in Chrome: en tepic-prod, abrir `abm/exportador_excel`, elegir el panel nuevo
  en `cbPaneles`, presionar `btnConstruir` y verificar que aparezcan los campos Desde/Hasta. Cargar
  18/09/2026–18/09/2026, presionar `btnExportar` y verificar que se descargue el Excel con las columnas del
  SP y la fila de 686010. Verificar en la consola que no haya errores de `PROC_GET_WS_PANEL` ni de
  `WebapiJKMT.exportar`.
- [ ] 3.3 Verificación manual: la contadora (o el desarrollador en su nombre) confirma que el Excel de
  septiembre sirve para conciliar contra su mayor de CLIENTES CONTADO. Necesita confirmación explícita
  del desarrollador, con captura o descripción de lo visto.

## Workflow follow-up

- Archivar con `jkmate-archive`. La subida al repositorio de migraciones (GTT, SP, webservice y panel) la
  hace el desarrollador al cerrar la excepción de tepic-prod.
