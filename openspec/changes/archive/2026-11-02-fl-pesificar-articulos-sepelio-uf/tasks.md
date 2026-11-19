## 1. Investigación previa (resolver Open Questions de design.md)

- [x] 1.1 Revisar el cuerpo real de `PROC_LLAMADA_A_SERVICIO_SEP` para determinar si hay que
      trasladar `COD_MONEDA`/`COTIZACION` del artículo de llamada al artículo de servicio confirmado
      al convertir una llamada en servicio de sepelio. Si aplica, sumar la tarea de modificación
      correspondiente antes de continuar con la sección 4.
      **Resultado:** sí aplica. `PROC_LLAMADA_A_SERVICIO_SEP` reenvía `CCLA.PRECIO_UNIT` (ya
      pesificado por `PROC_SET_ART_LLAMADA`, 4.1) tal cual a `PROC_INGRESO_ARTS_SERVICIO_SEP`, que
      -tras 4.2- resuelve su propia moneda vía `COD_PLAN_VENTA_MODELO` y puede volver a pesificar el
      mismo monto (doble conversión). Resuelto en la tarea 4.7 (renumerada; "aplicar la tarea
      adicional de 1.1"): en vez de tocar la firma de
      `PROC_INGRESO_ARTS_SERVICIO_SEP` (compartida con la alta directa vía `Insertar_Art_Ind`),
      `PROC_LLAMADA_A_SERVICIO_SEP` corrige el artículo de servicio recién insertado con
      `COD_MONEDA`/`COTIZACION`/`MONTO` ya resueltos del artículo de llamada origen.
- [x] 1.2 Revisar el cuerpo real de `JKMT_AJUSTE_LLAMADAS_ART_CUB` y `JKMT_AJUSTE_FUNERARIA_ART_CUB`
      para determinar si recalculan `TOTAL` de forma que pueda perder la pesificación ya aplicada. Si
      aplica, sumar la tarea de modificación correspondiente.
      **Resultado:** no aplica, sin cambios. Ambos procedures solo redistribuyen el `SUM(TOTAL)` ya
      pesificado entre las coberturas de la entidad (ajustan `MONTO_CUBRE` para que cuadre con la suma
      de artículos), sin ningún cálculo de cotización ni lectura de `COD_MONEDA`.
- [x] 1.3 Identificar el/los procedure(s) que efectivamente persisten el comprobante al confirmar una
      factura de servicio de sepelio (más allá de `LIST_COBERTURA_ART_A_FACTURAR`, que solo calcula el
      monto a proponer) — necesario para la sección 5.
      **Resultado:** `LIST_COBERTURA_ART_A_FACTURAR` es el único procedure vivo que calcula el monto a
      facturar por artículo (consumido por `PROC_CREAR_FACT_DE_COBERTURA` y
      `PROC_VALIDAR_FACT_DE_COBERTURA`); su duplicado `LIST_COBERTURA_ART_A_FACTURART` no tiene
      consumidores (código muerto). Es el procedure que modifica la tarea 6.1 — la nota "necesario
      para la sección 5" de este ítem es un error de tipeo en el documento (debía decir "sección 6").

## 2. Fixture de prueba: alta de UF en PLENITEST (NO es parte del change)

El cliente que solicita este change ya tiene UF dada de alta en `MONEDAS`/`DET_MONEDAS` en su base —
esto no es un entregable de este change ni va en `db-scripts/*/pendientes/`. Solo en PLENITEST, que no
tiene ese dato, hace falta crearlo aparte para poder probar.

- [x] 2.1 Escribir el script de fixture en `db-scripts/funeraria_art/datos-prueba/` con el `INSERT`
      para dar de alta UF en `MONEDAS` (nuevo `COD_MONEDA`, símbolo, decimales y formato
      correspondientes a la moneda chilena) y al menos una fila de vigencia en `DET_MONEDAS`
      (`FECHA_VIG_INICIO` y `COTIZACION` de arranque), para poder ejercitar la recotización en
      PLENITEST. Queda fuera del flujo `pendientes/`→`aplicados/` (es un fixture descartable, no un
      cambio a aplicar en la base del cliente).
- [x] 2.2 Antes de habilitar en la base del cliente, confirmar con el desarrollador que su
      `DET_MONEDAS` ya tiene vigencia cargada para UF (verificación, no una tarea de alta).
      **Resultado:** confirmado por el desarrollador (2026-11-02).

## 3. Columnas nuevas en tablas de artículos (BD)

- [x] 3.1 Escribir el script en `db-scripts/llamada_art/pendientes/` con el
      `ALTER TABLE CALL_CENTER_LLAMADAS_ARTICULOS ADD COD_MONEDA INTEGER, ADD COTIZACION
      NUMERIC(18,3)` + la constraint `FK` a `MONEDAS` (ver convención `FK_[TABLA_REFERENCIADA]` para
      el nombre de la constraint, respetando el límite de 31 caracteres de Firebird 3). Columnas
      `NULLABLE`, sin `DEFAULT` ni `NOT NULL`: `NULL` es un valor válido (moneda corriente) tanto para
      las filas históricas como para las altas nuevas en esa moneda, y no requiere backfill.
- [x] 3.2 Escribir el script en `db-scripts/funeraria_art/pendientes/` con el
      `ALTER TABLE SERVICIO_SEPELIO_ARTICULOS ADD COD_MONEDA INTEGER, ADD COTIZACION NUMERIC(18,3)` +
      la constraint `FK` a `MONEDAS`. Mismo criterio que 3.1: columnas `NULLABLE`, sin `DEFAULT` ni
      `NOT NULL`.
- [x] 3.3 Pedir confirmación explícita del desarrollador antes de ejecutar ambos scripts; tras
      aplicarlos, mover los archivos a sus respectivas carpetas `aplicados/` con prefijo de fecha.

## 4. Pesificación al cargar un artículo

- [x] 4.1 Modificar `PROC_SET_ART_LLAMADA`: resolver `MONEDA_COR` una sola vez con
      `SELECT VALOR_NUMERICO FROM CONFIGURACION_GENERAL WHERE MACRO = 'MONEDA_COR'`, resolver
      `COD_MONEDA` como `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA, :MONEDA_COR)` usando el join ya
      existente a `LISTAS_PRECIOS_ARTICULOS`/`DET_LISTAS_PRECIOS_ARTICULOS`. Si el valor resuelto es
      distinto de `:MONEDA_COR`, cotizar con `PROC_COTIZAR_MONEDA` a la fecha actual y guardar
      `COD_MONEDA`+`COTIZACION` en el `UPDATE` existente de `CALL_CENTER_LLAMADAS_ARTICULOS`; si
      coincide con `:MONEDA_COR`, dejar ambos campos sin setear (`NULL`). Escribir el script en
      `db-scripts/llamada_art/pendientes/` (modificación de SP, no DDL de tabla, pero igual pasa por
      el protocolo de confirmación del repo).
- [x] 4.2 Modificar `PROC_INGRESO_ARTS_SERVICIO_SEP`: resolver `MONEDA_COR` igual que en 4.1, resolver
      `COD_MONEDA` como `COALESCE((SELECT COD_MONEDA FROM PLANES_VENTAS_MODELOS WHERE
      COD_PLAN_VENTA_MODELO = :COD_PLAN_VENTA_MODELO), :MONEDA_COR)`. Si el valor resuelto es distinto
      de `:MONEDA_COR`, cotizar con `PROC_COTIZAR_MONEDA` a la fecha actual y guardar
      `COD_MONEDA`+`COTIZACION` en el `INSERT` existente de `SERVICIO_SEPELIO_ARTICULOS`; si coincide,
      dejar ambos campos sin setear (`NULL`). Sin agregar ningún parámetro nuevo al procedure. Escribir
      el script en `db-scripts/funeraria_art/pendientes/`.
- [x] 4.3 Modificar `PROC_INSERT_CALL_CEN_ART` (alta real en `CALL_CENTER_LLAMADAS_ARTICULOS`, vía
      webservice `Insertar_Art_Llamada`, llamado tanto desde el alta individual (`agregarIndividual()`
      en `FORM_SCRIPTS.js`) como desde el alta masiva por plan de venta modelo
      (`CONTROL_FORM_10038949_CLICK.js`) — no confundir con `PROC_SET_ART_LLAMADA`, que es el ajuste
      posterior de 4.1): resolver `MONEDA_COR` igual que en 4.1, resolver `COD_MONEDA` como
      `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA` (mismo join por `COD_LISTA_PRECIO_ARTICULO` que 4.1),
      `(SELECT COD_MONEDA FROM PLANES_VENTAS_MODELOS WHERE COD_PLAN_VENTA_MODELO =
      :COD_PLAN_VENTA_MODELO)`, `:MONEDA_COR)`. Si el valor resuelto es distinto de `:MONEDA_COR`,
      cotizar con `PROC_COTIZAR_MONEDA` a la fecha actual y guardar `COD_MONEDA`+`COTIZACION` junto con
      `PRECIO_UNIT` ya pesificado en el `INSERT` existente; si coincide, dejar ambos campos sin setear
      (`NULL`). Sin agregar parámetros nuevos (ya recibe `COD_LISTA_PRECIO_ARTICULO` y
      `COD_PLAN_VENTA_MODELO`). Escribir el script en `db-scripts/llamada_art/pendientes/`.
- [x] 4.4 Modificar `PROC_REEMPLAZAR_ART_CALL_CEN` (segundo alta real en la misma tabla, vía botón de
      reemplazo de artículo, `reemplazoDeArticulo()` en `FORM_SCRIPTS.js`): mismo criterio que 4.3 pero
      solo con `COD_LISTA_PRECIO_ARTICULO` (no recibe `COD_PLAN_VENTA_MODELO`) —
      `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA, :MONEDA_COR)`, pesificando `PRECIO_UNIT_NUEVO` y
      guardando `COD_MONEDA`+`COTIZACION` en el `INSERT` de la fila nueva (reemplazante); la fila vieja
      (anulada) no se modifica. Escribir el script en `db-scripts/llamada_art/pendientes/`.
- [x] 4.5 Modificar `PROC_INSERT_ART_SSEP_X_PLA_MOD2` (alta masiva por plan de venta modelo en
      `SERVICIO_SEPELIO_ARTICULOS`, vía webservice `Insertar_Art_Sep_Plan`, llamado desde
      `BTNAGREGAR_CLICK.js` en `funeraria_art` — espejo del botón de 4.3 en `llamada_art`; no está
      declarado en `dependencias/dependencias.json` del formulario, dependencia faltante preexistente
      fuera de alcance de este change): resolver `MONEDA_COR` igual que en 4.2, resolver `COD_MONEDA`
      como `COALESCE((SELECT COD_MONEDA FROM PLANES_VENTAS_MODELOS WHERE COD_PLAN_VENTA_MODELO =
      :COD_PLAN_VENTA_MODELO), :MONEDA_COR)` (recibe `COD_PLAN_VENTA_MODELO` directo). Si el valor
      resuelto es distinto de `:MONEDA_COR`, cotizar con `PROC_COTIZAR_MONEDA` a la fecha actual y
      guardar `COD_MONEDA`+`COTIZACION` junto con `MONTO` ya pesificado en el `INSERT` existente; si
      coincide, dejar ambos campos sin setear (`NULL`). Sin agregar parámetros nuevos. Escribir el
      script en `db-scripts/funeraria_art/pendientes/`.
- [x] 4.6 Modificar `PROC_REEMPLAZAR_ART_SERV_SEP` (reemplazo de artículo en
      `SERVICIO_SEPELIO_ARTICULOS`, vía `reemplazoDeArticulo()` en `FORM_SCRIPTS.js` de
      `funeraria_art`; no está declarado en `dependencias/dependencias.json`, misma situación que 4.5):
      a diferencia de 4.4, no recibe `COD_LISTA_PRECIO_ARTICULO` ni `COD_PLAN_VENTA_MODELO` como
      parámetro — agregar `COD_PLAN_VENTA_MODELO` al `SELECT` que el procedure ya hace sobre la fila
      vieja (antes de anularla) y resolver `COD_MONEDA` como `COALESCE((SELECT COD_MONEDA FROM
      PLANES_VENTAS_MODELOS WHERE COD_PLAN_VENTA_MODELO = :COD_PLAN_VENTA_MODELO_VIEJO),
      :MONEDA_COR)` (válido porque el JS solo permite reemplazar artículos de contrato/previsión, que
      siempre tienen `COD_PLAN_VENTA_MODELO`). Si el valor resuelto es distinto de `:MONEDA_COR`,
      cotizar con `PROC_COTIZAR_MONEDA` a la fecha actual y guardar `COD_MONEDA`+`COTIZACION` junto con
      `PRECIO_UNIT_NUEVO` ya pesificado en el `INSERT` de la fila nueva (reemplazante); la fila vieja
      (anulada) no se modifica. Sin agregar parámetros nuevos. Escribir el script en
      `db-scripts/funeraria_art/pendientes/`.
- [x] 4.7 Aplicar la(s) tarea(s) adicional(es) que haya identificado el punto 1.1, si corresponde.
- [x] 4.8 Pedir confirmación explícita del desarrollador antes de ejecutar los scripts de
      4.1/4.2/4.3/4.4/4.5/4.6/4.7; tras aplicarlos, mover los archivos a `aplicados/` con prefijo de
      fecha.

## 5. Traslado de valor entre artículos

- [x] 5.1 Modificar `PROC_TRASL_VALOR_ART_LLAMADA`: resolver `MONEDA_COR` y comparar la moneda EFECTIVA
      de origen y destino (`COALESCE(COD_MONEDA, :MONEDA_COR)` de cada uno); si difieren,
      `RESULTADO=-1` con mensaje de error. Si coinciden y ambas son `MONEDA_COR` (ambos `COD_MONEDA
      NULL`), sumar los montos sin tocar `COD_MONEDA`/`COTIZACION` del destino (quedan `NULL`). Si
      coinciden siendo la misma moneda no-local, recotizar el monto combinado a la cotización más
      reciente de esa moneda y guardar `COD_MONEDA`+`COTIZACION` explícitos en el destino. Escribir el
      script en `db-scripts/llamada_art/pendientes/`.
- [x] 5.2 Modificar `PROC_TRASL_VALOR_ART_SEP`: misma validación de moneda efectiva + recotización que
      5.1, y además agregar la validación de no-facturado (`NRO_COMPROBANTE IS NULL` en origen y
      destino) que hoy falta en este procedure. Escribir el script en
      `db-scripts/funeraria_art/pendientes/`.
- [x] 5.3 Pedir confirmación explícita del desarrollador antes de ejecutar ambos scripts; tras
      aplicarlos, mover los archivos a sus respectivas carpetas `aplicados/` con prefijo de fecha.

## 6. Recotización al facturar (Decisión 5 de `design.md`)

- [x] 6.1 Crear el procedure nuevo `PROC_RECOTIZAR_ART_COBERTURA` (`COD_SERVICIO_SEPELIO`,
      `COD_COBERTURA`, `ORDEN_COBERTURA`): recorre `SERVICIO_SEPELIO_ARTICULOS` no anulado con
      `ORDEN_ENTIDAD_PAGA = :ORDEN_COBERTURA` OR `ORDEN_SERVSEP_ENTIDAD = :ORDEN_COBERTURA` y
      `COD_MONEDA IS NOT NULL`; para cada uno, reconstruye el monto en moneda extranjera
      (`MONTO / COTIZACION` guardada), cotiza a `CURRENT_DATE` con `DATOS_MONEDA`/`PROC_COTIZAR_MONEDA`
      y hace `UPDATE ... SET MONTO = ..., COTIZACION = ...` (`TOTAL` es `COMPUTED BY (MONTO * CANTIDAD)
      - DESCUENTO`, no admite `UPDATE` directo — confirmado contra DESARROLLO al implementar). Si
      recotizó al menos un artículo, recalcula
      `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE` de esa cobertura como
      `SUM(TOTAL de todos los artículos del grupo) + DESCUENTO` (no se toca `DESCUENTO`, viene del
      catálogo `COBERTURAS_ARTICULOS_FACTURAR`, sin moneda). Si no recotizó ninguno (cobertura 100% en
      moneda corriente), no toca `MONTO_CUBRE` — para no enmascarar un desvío real que
      `PROC_VALIDAR_FACT_DE_COBERTURA` deba seguir rechazando. Escribir el script en
      `db-scripts/facturacion_serv_sepelio/pendientes/`.
- [x] 6.2 Modificar `PROC_CREAR_FACT_DE_COBERTURA` para invocar
      `EXECUTE PROCEDURE PROC_RECOTIZAR_ART_COBERTURA(:COD_SERVICIO_SEPELIO, :COD_COBERTURA,
      :ORDEN_COBERTURA)` como primera sentencia del procedure, antes de la llamada ya existente a
      `PROC_VALIDAR_FACT_DE_COBERTURA` — así valida y factura sobre valores ya recotizados y
      persistidos. Sin cambios de firma ni de ninguna otra lógica del procedure. Mismo script de 6.1 o
      uno aparte en la misma carpeta (a criterio de la implementación, ambos requieren el mismo orden
      de aplicación: primero `PROC_RECOTIZAR_ART_COBERTURA` creado, recién después
      `PROC_CREAR_FACT_DE_COBERTURA` modificado).
- [x] 6.3 Pedir confirmación explícita del desarrollador antes de ejecutar los scripts de 6.1/6.2; tras
      aplicarlos, mover los archivos a `db-scripts/facturacion_serv_sepelio/aplicados/` con prefijo de
      fecha.
      **Resultado:** confirmado y aplicado en DESARROLLO (2026-10-30) con `firebird-desarrollo`. Primer
      intento falló (`Attempted update of read-only column`: `SERVICIO_SEPELIO_ARTICULOS.TOTAL` es
      `COMPUTED BY (MONTO * CANTIDAD) - DESCUENTO`); corregido para recotizar `MONTO` en vez de `TOTAL`,
      reconfirmado y aplicado sin error. Script en
      `db-scripts/facturacion_serv_sepelio/aplicados/20261030-recotizar-articulos-cobertura-al-facturar.sql`,
      rollback de `PROC_CREAR_FACT_DE_COBERTURA` en
      `db-scripts/facturacion_serv_sepelio/rollback/20261030-recotizar-articulos-cobertura-al-facturar-rollback.sql`.

## 7. Testing automatizado (Playwright)

- [x] 7.1 Crear/actualizar `playwright/specs/llamada_art.spec.js`: alta individual de artículo con
      lista de precios en UF, alta masiva por plan de venta modelo en UF, y reemplazo de artículo por
      uno en UF (verifica `COD_MONEDA`/`COTIZACION`/`PRECIO_UNIT` resultantes en las tres vías), alta en
      pesos por cualquiera de las tres vías (verifica que no cambia nada), edición posterior de
      cantidad/precio de un artículo ya cargado (`PROC_SET_ART_LLAMADA`), traslado de valor entre
      artículos de la misma moneda, y traslado rechazado entre monedas distintas.
      **Resultado (descopeado a smoke, decisión del desarrollador 2026-10-30):** `playwright/` es una
      suite SMOKE ("¿el formulario abre y responde?", nunca el circuito de negocio) — las aserciones de
      `COD_MONEDA`/`COTIZACION`/`PRECIO_UNIT` de este ítem quedan fuera de alcance, cubiertas por
      verificación manual (8.2). Se agregó un test puntual (botón "Agregar Plan",
      `#CONTROL_FORM_10038949`, alta masiva por plan de venta modelo): mockea los webservices que
      dispara (`Insertar_Art_Llamada`, etc.) para no mutar datos reales en cada corrida, y verifica solo
      ausencia de error de consola y de 5xx. De paso se corrigió `loadConfig`/`instancia` en el archivo
      (API vieja de `helpers/login.js`, ya no existe — `entornoActivo()` la reemplazó; los 3 tests
      preexistentes de este spec estaban rotos por ese desfasaje, ajeno a este change). Declarado
      `specPuntual` en `playwright/formularios.json`.
- [x] 7.2 Crear/actualizar `playwright/specs/funeraria_art.spec.js`: alta directa individual de
      artículo con plan de venta en UF y sin plan de venta, alta masiva por plan de venta modelo en UF,
      reemplazo de artículo de contrato/previsión por uno en UF, traslado de valor entre artículos de
      la misma moneda y no facturados, traslado rechazado por moneda distinta, traslado rechazado por
      artículo ya facturado.
      **Resultado (descopeado a smoke, mismo criterio que 7.1):** spec nuevo con un test puntual (botón
      "Agregar Plan", `#btnAgregar`, control `10038222`) — mockea `Insertar_Art_Sep_Plan` y verifica
      ausencia de error de consola/5xx. Declarado `specPuntual` en `playwright/formularios.json`.
- [x] 7.3 Crear/actualizar `playwright/specs/facturacion_serv_sepelio.spec.js`: facturar un servicio
      con un artículo en UF cuando la cotización cambió desde la carga, verificando que el monto
      facturado usa la cotización vigente a la fecha de facturación y no la guardada al cargar.
      **Resultado (desbloqueado y descopeado a smoke, mismo criterio que 7.1/7.2):** el desarrollador
      identificó el botón real — `#FACTURAR` (control `100201066`'s evento asociado
      `FACTURAR_CLICK.js`) llama a `facturar()` en `FORM_SCRIPTS.js`, que si los totales de
      Cobertura/Artículos coinciden llama a `generarComprobante()` → webservice
      `crearFacturaCoberturaFormFactSepelio` (o variante `...ART`/`...Futuro` según precompilador) →
      `PROC_CREAR_FACT_DE_COBERTURA`. El hallazgo previo (ningún webservice de ese nombre linkeado a
      `COD_PROCESO_SISTEMA=1000110353` en `PROC_SIST_METODOS_WEBSERVICES`) queda como posible
      dependencia faltante preexistente, no bloquea el spec en sí porque el JS llama al webservice
      por nombre directamente.
      El onload de este formulario encadena ~8 webservices de solo lectura antes de poder clickear
      `FACTURAR`; en vez de mockear ese encadenado completo (frágil: hay que replicar a mano que
      `SUM(NETO)` cuadre con `total_servicio`), el spec usa un `COD_SERVICIO_SEPELIO` real de
      DESARROLLO (`60649`, una sola cobertura facturable pendiente, cliente con domicilio) y solo
      mockea lo que muta datos o abre un reporte real (`Actualizar_Domicilio_Cliente`,
      `PROC_GET_COND_VENTA_X_CODIGO`, `crearFacturaCoberturaFormFactSepelio*`,
      `Actualizar_Ser_Sep_Fact`, `PROC_GET_FORMATO_COMPROBANTE`), verificando solo que aparezca el
      diálogo de éxito sin error de consola/5xx. Declarado `specPuntual` en `playwright/formularios.json`.
      **Riesgo residual sin verificar en vivo** (documentado en el header del spec): si
      `getTotalServFormFactServSepelio` calcula el total del servicio incluyendo algo más allá de la
      suma de coberturas facturables, el chequeo de totales de `facturar()` podría no coincidir para
      este registro puntual — en ese caso, elegir otro `COD_SERVICIO_SEPELIO` con la consulta SQL que
      queda documentada en el spec.

## 8. Verificación manual

- [x] 8.1 Confirmar con el desarrollador, contra la base del cliente, que la UF ya dada de alta en
      `MONEDAS`/`DET_MONEDAS` tiene los valores de cotización y formato correctos (tarea 2.2) antes de
      habilitar este change para ese cliente. En PLENITEST, verificar lo mismo sobre el fixture de
      prueba de la tarea 2.1.
      **Resultado:** confirmado por el desarrollador (2026-11-02) — UF ya dada de alta.
- [x] 8.2 Confirmar visualmente (captura o descripción explícita) que el formulario de facturación de
      servicio de sepelio muestra el monto recotizado correctamente para un artículo en UF.
      **Resultado:** validado manualmente por el desarrollador (2026-11-02).
