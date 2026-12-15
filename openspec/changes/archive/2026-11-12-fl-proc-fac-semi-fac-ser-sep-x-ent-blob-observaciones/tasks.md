## 1. Base de datos: `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`

- [x] 1.1 Guardar el `CREATE OR ALTER PROCEDURE` actual (ya obtenido con `describe-procedure` contra
      DESARROLLO) en
      `db-scripts/facturacion_masiva/rollback/20261112-proc-fac-semi-fac-ser-sep-x-ent-blob-observaciones-rollback.sql`,
      antes de aplicar el nuevo.
- [x] 1.2 Escribir el `CREATE OR ALTER PROCEDURE PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` corregido en
      `db-scripts/facturacion_masiva/pendientes/proc-fac-semi-fac-ser-sep-x-ent-blob-observaciones.sql`:
      `OBSERVACION_USUARIO`, `DECLARE VARIABLE OBS` y `DECLARE VARIABLE TALONARIO_OBS` pasan de
      `VARCHAR(9999)` a `BLOB SUB_TYPE 1` (sin `SEGMENT SIZE` explícito, igual que el precedente de
      `PROC_INSERT_DETALLE_COMPRO_OBS.OBS_DETALLE`), y la carga de `TALONARIO_OBS` deja de castear:
      `SELECT T.OBSERVACIONES FROM TALONARIOS T WHERE T.COD_TALONARIO = :COD_TALONARIO INTO
      :TALONARIO_OBS` en vez de `SELECT CAST(T.OBSERVACIONES AS VARCHAR(9999)) ...`. El resto del
      procedure (concatenación, `COALESCE`, comparaciones con `''`) queda igual (ver design.md -
      Decisión 3).
- [x] 1.3 Mostrarle al desarrollador el script de 1.2 (y el rollback de 1.1) y esperar su confirmación
      explícita antes de aplicarlo en DESARROLLO (flujo de "Seguridad de datos" de `CLAUDE.md`).
- [x] 1.4 Tras el ok y la aplicación, mover el script a
      `db-scripts/facturacion_masiva/aplicados/AAAAMMDD-proc-fac-semi-fac-ser-sep-x-ent-blob-observaciones.sql`
      con encabezado de trazabilidad (tarea JKmate #6774, change, modo de aplicación).

## 2. Webservice: parámetro `OBSERVACION_USUARIO` faltante en `generarFacturaSemiXEnt`

- [x] 2.1 Agregar el parámetro `OBSERVACION_USUARIO` (tipo `Text`, longitud `0`) al webservice
      `generarFacturaSemiXEnt` (`COD_METODO_WEBSERVICE` 10020615) con `agregar_parametro_webservice`.
- [x] 2.2 Actualizar la cabecera del webservice con `modificar_webservice`: SSQL
      `SELECT * FROM PROC_FAC_SEMI_FAC_SER_SEP_X_ENT(@FILTRO, @COD_TIPO_COMPROBANTE, @COD_TALONARIO,
      @COD_USUARIO, @FECHA, @EN_UNA_SOLA_LINEA, @COD_CONDICION_VENTA, @OBSERVACION_USUARIO)`,
      reenviando sin cambios el resto de los campos actuales de la cabecera (`nombre:
      "generarFacturaSemiXEnt"`, `tipo: "DATASET_SQL"`, `codCategoriaWebservice: 1000`,
      `descripcion: ""`).
- [x] 2.3 Verificar en frío con `consultar_parametros_webservice` y `consultar_webservice_por_nombre`
      que el webservice quedó con los 8 parámetros y el SSQL actualizado.

## 3. Testing

- [x] 3.1 Verificación manual: confirmada por el desarrollador ("ya probé y quedó ok") — factura de
      prueba generada desde `1002011664-facturacion_masiva` con observación de usuario junto con
      observaciones del talonario, sin truncar ni error.
- [x] 3.2 Testing automatizado (Playwright): `1002011664-facturacion_masiva` ya está cubierto por el
      ritual smoke genérico (`playwright/formularios.json` + `playwright/specs/_smoke.spec.js`) — no
      hace falta un spec nuevo. Corrido `npm test -- -g "facturacion_masiva" --project=PLENITEST`
      desde el real path de DESARROLLO: el ritual abrió el formulario y ejercitó sus controles sin
      5xx; la única falla (`pageerror: google is not defined`) es el error de consola preexistente y
      ajeno a este change (ver `playwright-google-not-defined-preexistente` — ya reproducido en otros
      formularios no tocados), no una regresión del cambio de procedure/webservice.
