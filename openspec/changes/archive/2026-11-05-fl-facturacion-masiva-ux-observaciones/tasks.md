## 1. Base de datos: `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`

- [x] 1.1 Escribir el `CREATE OR ALTER PROCEDURE PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` con el cambio:
      agregar un parámetro de entrada nuevo (ej. `OBSERVACION_USUARIO`, texto libre, opcional) y
      reemplazar el bloque `IF (:NRO_COMPROBANTE STARTING with 'B') ... ELSE OBS=''` por la
      concatenación de `TALONARIOS.OBSERVACIONES WHERE COD_TALONARIO = :COD_TALONARIO` con
      `:OBSERVACION_USUARIO` (salto de línea entre ambos, usando solo el lado no vacío cuando el otro
      es nulo/vacío), asignada a `OBS` sin condición de letra, eliminando la variable `IVA` y su
      cálculo asociado. Guardarlo en `db-scripts/facturacion_masiva/pendientes/`.
- [x] 1.2 Guardar el `CREATE OR ALTER` actual del procedure (fuente ya obtenida con
      `describe-procedure`) en `db-scripts/facturacion_masiva/rollback/` antes de aplicar.
- [x] 1.3 Mostrarle al desarrollador el script de 1.1 (y el rollback de 1.2) y esperar su
      confirmación explícita antes de aplicarlo en DESARROLLO (flujo de "Seguridad de datos" de
      `CLAUDE.md`).
- [x] 1.4 Tras el ok y la aplicación, mover el script a
      `db-scripts/facturacion_masiva/aplicados/AAAAMMDD-proc-fac-semi-fac-ser-sep-x-ent-observaciones.sql`
      con encabezado de trazabilidad.
- [x] 1.5 Bugfix descubierto en testing manual (5.2): `PROC_INSERT_DETALLE_COMPRO_OBS` recibía su
      último parámetro (`OBS_DETALLE`) como `VARCHAR(100)` pese a insertarlo directo en
      `DET_COMPROBANTES.DETALLE` (`BLOB SUB_TYPE 1`) — la llamada desde la rama
      `EN_UNA_SOLA_LINEA = 0` de `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` ya pasaba un texto de hasta 9999
      caracteres antes de este change, y rompía con "string right truncation" al superar 100.
      Ampliado a `BLOB SUB_TYPE 1` (igual al tipo real de la columna). Aplicado en DESARROLLO,
      confirmado el ok del desarrollador; script en `aplicados/20261105-proc-insert-detalle-compro-obs-blob.sql`,
      rollback en `rollback/20261105-proc-insert-detalle-compro-obs-blob-rollback.sql`.
- [x] 1.6 Ajuste de formato pedido en testing manual (5.2/5.3): el separador entre
      `TALONARIOS.OBSERVACIONES` y `OBSERVACION_USUARIO` pasó de un solo salto de línea a doble
      (línea en blanco entre ambos) — con uno solo el texto se veía "pegado". Aplicado en
      DESARROLLO; script en `aplicados/20261105-proc-fac-semi-fac-ser-sep-x-ent-doble-salto.sql`,
      rollback en `rollback/20261105-proc-fac-semi-fac-ser-sep-x-ent-doble-salto-rollback.sql`.

## 2. Webservice: parámetro de observación del usuario

- [x] 2.1 Agregar el parámetro nuevo (ej. `OBSERVACION_USUARIO`) al webservice `generarFacturaSemiXEnt`
      con `agregar_parametro_webservice`, mapeado al parámetro homónimo del procedure (tarea 1.1).

## 3. Frontend: campo "Observaciones", spinner y mensajes en `BTNGENERAR_CLICK`

- [x] 3.1 Crear el control nuevo "Observaciones" (texto libre, opcional) en
      `1002011664-facturacion_masiva` con `crear_control`, ubicado junto a los demás filtros del
      formulario (`RESPONSIVE` vía clases Bootstrap, nunca ancho fijo). Reordenado (`ORDEN` vía
      `modificar_control`, a pedido del desarrollador) para quedar arriba del panel "Facturas
      Entidades"/`GRILLA_FACT`, no al final del formulario.
- [x] 3.2 En `eventos/1002011664-100202859-BTNGENERAR_CLICK.js`, llamar `showLoading()` apenas pasan
      las validaciones de campos existentes (`seleccionados.length`, `validarCampos()`), antes de
      iterar `seleccionarSemiFac`.
- [x] 3.3 En el mismo evento, leer el valor del control "Observaciones" (en blanco si no se cargó
      nada) y agregarlo como parámetro `OBSERVACION_USUARIO` al llamado a `generarFacturaSemiXEnt`.
- [x] 3.4 Agregar manejo explícito del caso `getRepFacturacion` sin resultados
      (`resultados.length == 0`): mostrar `BSAlert` con mensaje de error y cortar el flujo antes de
      llegar a `ReporteJKMT.stimulsoft`.
- [x] 3.5 Revisar cada punto de corte existente (`return`/`return false` ante error de
      `generarFacturaSemiXEnt`, `cod_formato_impresion` vacío, `nombre_reporte` vacío,
      `nroCbte` vacío) y asegurar que, antes de cada uno, se llame `hideLoading()` para el indicador
      abierto en 3.2 (ningún `return` debe dejarlo visible).
- [x] 3.6 Al llegar sin errores al punto de disparar `ReporteJKMT.stimulsoft`, llamar `hideLoading()`
      y mostrar una confirmación de éxito (`BSAlert` tipo "info") indicando que la factura se generó
      correctamente.
- [x] 3.7 Releer en frío el archivo editado contra el original (regla de "Escritura sobre el VFS" de
      `CLAUDE.md`) para confirmar que no se perdió código existente.

## 4. Compilación y verificación

- [x] 4.1 Llamar a `compilar_y_previsualizar` sobre `1002011664-facturacion_masiva` y esperar
      `exitoso: true`.
- [x] 4.2 Verificar en frío (releyendo `form.json`/`form.html` y
      `eventos/1002011664-100202859-BTNGENERAR_CLICK.js` ya compilados, no la copia en memoria) que
      el control "Observaciones" quedó creado y que el código del evento quedó completo.

## 5. Testing

- [x] 5.1 Testing con Claude in Chrome: no se ejecutó a propósito — la verificación manual del
      desarrollador (5.2/5.3) ya cubrió el circuito real contra DESARROLLO (incluyendo el bug de
      truncation que surgió recién al ejercitarlo), así que quedó redundante.
- [x] 5.2 Verificación manual: confirmada por el desarrollador ("todo correcto esta vez") tras el
      fix de 1.5 — el comprobante generado toma `TALONARIOS.OBSERVACIONES` correctamente.
- [x] 5.3 Verificación manual de la concatenación: confirmada por el desarrollador — detectó que el
      separador de un solo salto de línea dejaba el texto del talonario y el del usuario "pegados";
      resuelto en 1.6 (doble salto de línea). Los 4 casos del spec
      (`observaciones-comprobante-desde-talonario`) quedan cubiertos por ese mismo ajuste.
- [x] 5.4 Testing automatizado (Playwright): corrido desde el real path de DESARROLLO
      (`npm test -- -g "facturacion_masiva" --project=PLENITEST`) usando
      `playwright/local/PLENITEST.json` (`http://telemedicina.jakemate.net:15200`). El ritual abrió
      el formulario, ejercitó todos sus controles (combos/checks/fechas/textos — incluyendo
      "Observaciones" nuevo — /grillas) sin respuestas 5xx; el único assert que falla
      (`pageerror: google is not defined`) es un error de consola preexistente y ajeno a este
      change — reproducido igual en `generar_orden_compra`/`generar_orden_compra_cotiz`
      (formularios no tocados), confirmando que no es una regresión de este cambio.
