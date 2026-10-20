## 1. Investigación previa (resolver Open Questions de design.md)

- [ ] 1.1 Revisar el cuerpo real de `PROC_LLAMADA_A_SERVICIO_SEP` para determinar si hay que
      trasladar `COD_MONEDA`/`COTIZACION` del artículo de llamada al artículo de servicio confirmado
      al convertir una llamada en servicio de sepelio. Si aplica, sumar la tarea de modificación
      correspondiente antes de continuar con la sección 4.
- [ ] 1.2 Revisar el cuerpo real de `JKMT_AJUSTE_LLAMADAS_ART_CUB` y `JKMT_AJUSTE_FUNERARIA_ART_CUB`
      para determinar si recalculan `TOTAL` de forma que pueda perder la pesificación ya aplicada. Si
      aplica, sumar la tarea de modificación correspondiente.
- [ ] 1.3 Identificar el/los procedure(s) que efectivamente persisten el comprobante al confirmar una
      factura de servicio de sepelio (más allá de `LIST_COBERTURA_ART_A_FACTURAR`, que solo calcula el
      monto a proponer) — necesario para la sección 5.

## 2. Alta de UF como moneda (BD)

- [ ] 2.1 Escribir el script en `db-scripts/funeraria_art/pendientes/` con el `INSERT` para dar de
      alta UF en `MONEDAS` (nuevo `COD_MONEDA`, símbolo, decimales y formato correspondientes a la
      moneda chilena).
- [ ] 2.2 Escribir el script en `db-scripts/funeraria_art/pendientes/` con el `INSERT` inicial de
      vigencia de UF en `DET_MONEDAS` (al menos una fila con `FECHA_VIG_INICIO` y `COTIZACION` de
      arranque, para que `PROC_COTIZAR_MONEDA` no caiga al fallback de cotización 1 apenas se habilite
      UF). Dejar documentado en el propio script que la carga de vigencias posteriores (día a día)
      queda fuera de alcance de este change.
- [ ] 2.3 Pedir confirmación explícita del desarrollador antes de ejecutar ambos scripts; tras
      aplicarlos, mover los archivos a `db-scripts/funeraria_art/aplicados/` con prefijo de fecha.

## 3. Columnas nuevas en tablas de artículos (BD)

- [ ] 3.1 Escribir el script en `db-scripts/llamada_art/pendientes/` con el
      `ALTER TABLE CALL_CENTER_LLAMADAS_ARTICULOS ADD COD_MONEDA INTEGER, ADD COTIZACION
      NUMERIC(18,3)` + la constraint `FK` a `MONEDAS` (ver convención `FK_[TABLA_REFERENCIADA]` para
      el nombre de la constraint, respetando el límite de 31 caracteres de Firebird 3).
- [ ] 3.2 Escribir el script en `db-scripts/funeraria_art/pendientes/` con el
      `ALTER TABLE SERVICIO_SEPELIO_ARTICULOS ADD COD_MONEDA INTEGER, ADD COTIZACION NUMERIC(18,3)` +
      la constraint `FK` a `MONEDAS`.
- [ ] 3.3 Pedir confirmación explícita del desarrollador antes de ejecutar ambos scripts; tras
      aplicarlos, mover los archivos a sus respectivas carpetas `aplicados/` con prefijo de fecha.

## 4. Pesificación al cargar un artículo

- [ ] 4.1 Modificar `PROC_SET_ART_LLAMADA`: resolver `COD_MONEDA` como
      `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA, 1)` usando el join ya existente a
      `LISTAS_PRECIOS_ARTICULOS`/`DET_LISTAS_PRECIOS_ARTICULOS`, cotizar con `PROC_COTIZAR_MONEDA` a
      la fecha actual, y guardar `COD_MONEDA`+`COTIZACION` en el `UPDATE` existente de
      `CALL_CENTER_LLAMADAS_ARTICULOS`. Escribir el script en
      `db-scripts/llamada_art/pendientes/` (modificación de SP, no DDL de tabla, pero igual pasa por
      el protocolo de confirmación del repo).
- [ ] 4.2 Modificar `PROC_INGRESO_ARTS_SERVICIO_SEP`: resolver `COD_MONEDA` como
      `COALESCE((SELECT COD_MONEDA FROM PLANES_VENTAS_MODELOS WHERE COD_PLAN_VENTA_MODELO =
      :COD_PLAN_VENTA_MODELO), 1)`, cotizar con `PROC_COTIZAR_MONEDA` a la fecha actual, y guardar
      `COD_MONEDA`+`COTIZACION` en el `INSERT` existente de `SERVICIO_SEPELIO_ARTICULOS`. Sin agregar
      ningún parámetro nuevo al procedure. Escribir el script en
      `db-scripts/funeraria_art/pendientes/`.
- [ ] 4.3 Aplicar la(s) tarea(s) adicional(es) que haya identificado el punto 1.1, si corresponde.
- [ ] 4.4 Pedir confirmación explícita del desarrollador antes de ejecutar los scripts de 4.1/4.2/4.3;
      tras aplicarlos, mover los archivos a `aplicados/` con prefijo de fecha.

## 5. Traslado de valor entre artículos

- [ ] 5.1 Modificar `PROC_TRASL_VALOR_ART_LLAMADA`: agregar validación de que origen y destino tengan
      el mismo `COD_MONEDA` (si difieren, `RESULTADO=-1` con mensaje de error) y, si coinciden,
      recotizar el monto combinado a la cotización más reciente de esa moneda en vez de preservar
      ninguna de las dos cotizaciones originales. Escribir el script en
      `db-scripts/llamada_art/pendientes/`.
- [ ] 5.2 Modificar `PROC_TRASL_VALOR_ART_SEP`: misma validación de moneda + recotización que 5.1, y
      además agregar la validación de no-facturado (`NRO_COMPROBANTE IS NULL` en origen y destino) que
      hoy falta en este procedure. Escribir el script en `db-scripts/funeraria_art/pendientes/`.
- [ ] 5.3 Pedir confirmación explícita del desarrollador antes de ejecutar ambos scripts; tras
      aplicarlos, mover los archivos a sus respectivas carpetas `aplicados/` con prefijo de fecha.

## 6. Recotización al facturar

- [ ] 6.1 Con el resultado de 1.3, modificar el/los procedure(s) que calculan/persisten el monto a
      facturar para que, por cada artículo con `COD_MONEDA` distinto de 1, recalculen el monto usando
      la cotización vigente a la fecha de facturación (`PROC_COTIZAR_MONEDA`) en vez de la
      `COTIZACION` guardada al cargar el artículo. Escribir el script en
      `db-scripts/facturacion_serv_sepelio/pendientes/`.
- [ ] 6.2 Pedir confirmación explícita del desarrollador antes de ejecutar el script; tras aplicarlo,
      mover el archivo a `db-scripts/facturacion_serv_sepelio/aplicados/` con prefijo de fecha.

## 7. Testing automatizado (Playwright)

- [ ] 7.1 Crear/actualizar `playwright/specs/llamada_art.spec.js`: alta de artículo con lista de
      precios en UF (verifica `COD_MONEDA`/`COTIZACION`/`PRECIO_UNIT` resultantes), alta de artículo en
      pesos (verifica que no cambia nada), traslado de valor entre artículos de la misma moneda, y
      traslado rechazado entre monedas distintas.
- [ ] 7.2 Crear/actualizar `playwright/specs/funeraria_art.spec.js`: alta directa de artículo con plan
      de venta en UF y sin plan de venta, traslado de valor entre artículos de la misma moneda y no
      facturados, traslado rechazado por moneda distinta, traslado rechazado por artículo ya facturado.
- [ ] 7.3 Crear/actualizar `playwright/specs/facturacion_serv_sepelio.spec.js`: facturar un servicio
      con un artículo en UF cuando la cotización cambió desde la carga, verificando que el monto
      facturado usa la cotización vigente a la fecha de facturación y no la guardada al cargar.

## 8. Verificación manual

- [ ] 8.1 Confirmar con el desarrollador, contra la instancia real, que la UF dada de alta en
      `MONEDAS`/`DET_MONEDAS` (tarea 2.1/2.2) tiene los valores de cotización y formato correctos
      antes de habilitarla para el cliente.
- [ ] 8.2 Confirmar visualmente (captura o descripción explícita) que el formulario de facturación de
      servicio de sepelio muestra el monto recotizado correctamente para un artículo en UF.
