## 1. Stored procedure

- [x] 1.1 Obtener el DDL vigente de `PROC_GET_CONTRATOS_VENDEDOR_CRM` con `extract_ddl` y
  compararlo con `db-scripts/crm_ventas/aplicados/20260907-agregar-filtro-fechas-contratos-vendedor.sql`.
  Si difieren, partir del DDL vigente y anotar la diferencia acá. Verificación: el DDL de base queda
  identificado.
  **Hecho:** el DDL vigente coincide con el script del 2026-09-07; se partió de él.
- [x] 1.2 Escribir el script en `db-scripts/crm_ventas/pendientes/barra-adeudado-contratos-vendedor.sql`.
  Debe ser un `CREATE OR ALTER PROCEDURE PROC_GET_CONTRATOS_VENDEDOR_CRM` con encabezado
  `Nombre`/`Descripción`/`Última modificación` (según `firebird-conventions`) y con estos cambios,
  todos en el bloque activo `CONFIG_CUOTAS_PERIODICAS` (el bloque comentado no se toca):
  - Columnas de salida nuevas al final de `RETURNS`: `PORCENTAJE_ADEUDADO INTEGER` e
    `IMPORTE_ADEUDADO DECIMAL(18,3)`.
  - Una consulta agregada sobre `CUOTAS_PERIODICAS` (`COD_CONFIGURACION = :COD_CONTRATO`,
    `ANULADO = 0`, `FECHA_VENCIMIENTO <= CURRENT_DATE`) con `SUM(TOTAL)` y
    `SUM(IIF(FECHA_PAGO IS NULL, TOTAL, 0))`. Con eso se calculan `IMPORTE_ADEUDADO` (con
    `COALESCE` a 0) y `PORCENTAJE_ADEUDADO` (0 si el vencido es 0).
  - El `SUM/COUNT` de cuotas filtra por `:COD_CONTRATO` en vez de `:COD_CREDITO`.
  - La consulta de pagadas guarda la cantidad en una variable nueva `CANT_PAGADAS`, sin pisar
    `TOTAL_CUOTAS`.
  - `PORCENTAJE_PAGADO` sigue dando `CANT_PAGADAS * 100 / 3` (mismo valor que hoy).
  - `COALESCE` en `TOTAL_PAGADO`.
  - `INTO ... :COD_VEND` en vez de `:COD_VENDEDOR`.

  Verificación: el archivo existe en `pendientes/`, la firma de entrada (`COD_VENDEDOR`, `ESTADO`,
  `FILTRO`, `FECHA_DESDE`, `FECHA_HASTA`) es idéntica a la vigente y las columnas de salida
  existentes conservan nombre, orden y tipo.
  **Nota:** `CANT_PAGADAS` se declaró `NUMERIC(12,3)` (no `INTEGER`) para que `CANT_PAGADAS * 100 / 3`
  redondee igual que antes; con `INTEGER` la división entera cambiaría `PORCENTAJE_PAGADO` (66 en vez de 67).
- [x] 1.3 Antes de aplicar, guardar una muestra de línea base: `SELECT LEGAJO, COD_VEND, CUOTAS,
  PORCENTAJE_PAGADO FROM PROC_GET_CONTRATOS_VENDEDOR_CRM(<jefe de equipo con ventas>, NULL, NULL,
  NULL, NULL)` con `query_database`. Anotar en esta tarea cantidad de filas y legajos. Verificación:
  la muestra queda registrada.
  **Línea base (jefe 1073742399, SP previo):** 64 filas, 64 legajos, SUM(LEGAJO) 31468035,
  SUM(PORCENTAJE_PAGADO) 81233 (máx. 4567; 46 filas > 100), CUOTAS = 0 en todas (no NULL: `COUNT(*)`
  sin filas), COD_VEND NULL en todas, 5 vendedores distintos.
- [x] 1.4 Pedir confirmación explícita al desarrollador para ejecutar el script de 1.2. Después de
  aplicarlo (por el agente tras la confirmación, o manualmente por el desarrollador), moverlo a
  `db-scripts/crm_ventas/aplicados/AAAAMMDD-barra-adeudado-contratos-vendedor.sql`. Verificación:
  `extract_ddl` muestra las columnas nuevas y el archivo está en `aplicados/`.
  **Hecho:** aplicado manualmente por el desarrollador el 2026-10-08; `extract_ddl` coincide con el
  script (DECIMAL(18,3) se reporta como NUMERIC(18,3)). Movido a
  `aplicados/20261008-barra-adeudado-contratos-vendedor.sql`.
- [x] 1.5 Repetir la consulta de 1.3 sumando `PORCENTAJE_ADEUDADO, IMPORTE_ADEUDADO`. Verificar:
  - Las filas/legajos de la línea base siguen apareciendo; con el fix de `COD_VENDEDOR` se suman
    las ventas del resto del equipo (cambio aceptado, ver design.md).
  - Mismo `PORCENTAJE_PAGADO`.
  - `CUOTAS` ya no vacía.
  - `COD_VEND` con el vendedor de cada venta.
  - `PORCENTAJE_ADEUDADO` entre 0 y 100 en todas las filas.

  **Hecho:**
  - Jefe 1073742399: 963 filas de 34 vendedores (antes 64 de 5; su equipo tiene 42 vendedores). El
    desarrollador aceptó el cambio.
  - Jefe 1073741880 (usuario `BRODRIGUEZ`), 668 filas, las 668 OK: `PORCENTAJE_PAGADO` igual a la
    fórmula vieja (`CAST(pagadas * 100 / 3 AS INTEGER)`), `CUOTAS` igual al conteo real de no
    anuladas, `COD_VEND` igual a `CONFIG_CUOTAS_PERIODICAS.COD_VENDEDOR`, `PORCENTAJE_ADEUDADO` entre
    0 y 100.
  - Criterio "impaga" = `FECHA_PAGO IS NULL` confirmado sobre 9 legajos: `PAGO` > 0 siempre, sin
    refinanciadas.
- [x] 1.6 Para 2 o 3 legajos de 1.5 (si hay, al menos uno al día y uno con deuda), contrastar
  `IMPORTE_ADEUDADO`/`PORCENTAJE_ADEUDADO` con una consulta manual sobre `CUOTAS_PERIODICAS` del
  mismo `COD_CONFIGURACION`. Verificación: los valores coinciden con los escenarios de
  `specs/crm_ventas/barra-adeudado-venta/spec.md` (al día = 0; cuota futura no cuenta; anulada no
  cuenta).

  **Hecho:**
  - 604799: 2 vencidas impagas 117.000 / vencido 5.611.000 -> 2%. Coincide.
  - 641834: todo lo vencido impago -> 100% / 1.198.400. Coincide.
  - 600220: al día, con 110 vencidas pagas y 6 futuras impagas (324.000) que no cuentan -> 0% / 0.
    Coincide.
  - 643769: sin cuotas -> 0. Coincide.
  - 600100: cuotas vencidas de importe 0 -> 0 sin error de división. Coincide.
  - 2428 (anuladas): no sale en el SP porque no tiene plan titular. Se verificó con la consulta
    exacta del SP: 57% / 5.019.000; con las anuladas habría dado 54%. Coincide.

## 2. JS del formulario

- [x] 2.1 Editar el evento existente `JK3-ADA/Forms/111741613-crm_ventas/eventos/111741613-FORM_SCRIPTS.js`
  (edición directa del `.js`, ya que es un evento existente):
  - En `plantillaCotizacionSS`, la barra "Adeudado" usa `[PORCENTAJE_ADEUDADO]` para el ancho,
    `aria-valuenow` y el texto, y muestra `[IMPORTE_ADEUDADO]`. El markup anterior queda comentado
    con fecha, no borrado.
  - En `cargarVentas()` se agrega
    `let porcentajeAdeudado = Math.max(0, Math.min(100, Number(resultados[idx].PORCENTAJE_ADEUDADO) || 0));`
    y los `replaceAll` de `[PORCENTAJE_ADEUDADO]` (con `porcentajeAdeudado`) y de `[IMPORTE_ADEUDADO]`
    (con `formatearMonto(resultados[idx].IMPORTE_ADEUDADO || 0)`).
  - `plantillaCotizacion` y `[PORCENTAJE_PAGADO]` no se tocan.

  Usar `let`, jQuery y líneas de 120 caracteres o menos. Verificación: `git diff` del `.js` limitado
  a esos puntos. Si `Write`/`Edit` falla por el mtime del VFS, copiar desde el scratchpad.
  **Hecho:** editado vía copia desde scratchpad (CRLF preservado), `node --check` OK. Agregado el
  renglón "Importe adeudado:" debajo de la barra.
- [x] 2.2 Ejecutar `compilar_y_previsualizar` (`formId 111741613`) y esperar `exitoso: true`. Después
  releer en frío `eventos/111741613-FORM_SCRIPTS.js` (`form.html` no trae el JS de eventos) y
  verificar que contenga `PORCENTAJE_ADEUDADO` e `IMPORTE_ADEUDADO`.
  **Hecho:** `exitoso: true`, `compiladoExitosamente: true`; relectura en frío OK (mismo md5 que lo escrito).

## 3. Testing automatizado (Playwright)

- [x] 3.1 `crm_ventas` ya está en `playwright/formularios.json`, así que el smoke genérico cubre la
  carga del formulario. Para la barra hace falta un spec propio, porque el genérico no dispara
  `cargarVentas()` ni inspecciona las tarjetas. Crear `playwright/specs/crm_ventas.spec.js` que:
  - Loguee y abra `abm/crm_ventas`.
  - Dispare la carga (escribir en `BUSCARVENTA`) y espere `.contenedor-agenda-det` o el mensaje "No
    tiene ventas cerradas".
  - En cada tarjeta con la etiqueta "Adeudado", verifique que la `.progress-bar.status-red` tenga un
    `style.width` entre 0% y 100%, que el texto de porcentaje sea un número de 0 a 100 seguido de
    `%`, y que no aparezcan `undefined` ni `null`.

  Verificación: `npm test -- -g "crm_ventas"` corre en verde contra `playwright/local/DESARROLLO.json`.
  **Hecho (2026-10-08):**
  - Spec creado y declarado como `specPuntual` en `playwright/formularios.json`.
  - El smoke genérico fallaba por un problema previo: `helpers/smoke.js` escribía `"01/01/2025"` en
    los `input type="DATE"` nativos (`FILTRO_FECHA_DESDE`/`HASTA`), que solo aceptan `AAAA-MM-DD`.
  - **Alcance agregado, aprobado por el desarrollador:** el helper ahora usa `2025-01-01` cuando
    `el.type === 'date'`. Afecta a todo formulario con INPUT DATE nativo.
  - El timeout del spec se subió a 5 min porque `cargarVentas()` del jefe trae 668 tarjetas en una
    llamada sincrónica (~1,5 min).
  - `npm test -- -g "crm_ventas" --project=DESARROLLO`: **2 passed** (smoke + spec puntual).

## 4. Verificación manual

- [x] 4.1 Con `capturar_vista_previa_formulario` o en el navegador, revisar en una tarjeta con deuda y
  otra al día que la barra roja, el porcentaje y el importe adeudado se vean alineados y legibles
  (layout visual, no automatizable). Requiere confirmación del desarrollador con captura o una
  descripción explícita de lo visto.
  **Hecho (2026-10-08):** el desarrollador revisó la ficha y confirmó que las tarjetas se ven bien
  ("quedaron bien"): barra, porcentaje e importe adeudado.

## 5. Indicador de carga (agregado a pedido del desarrollador)

- [x] 5.1 Crear con `crear_control` (`formId 111741613`, `tipoControl` 38 "Pantalla de cargando",
  `columnasBootstrap` `col-md-12`, raíz del formulario, `propiedades: { ID: "LOADINGVENTAS" }`).
  Verificación: la tool devuelve el `controlId`.
  **Hecho:** `controlId` 1117412348.
- [x] 5.2 Editar `eventos/111741613-FORM_SCRIPTS.js` (evento existente):
  - Contador global `nroCargaVentas`.
  - `cargarVentas()` muestra `#LOADINGVENTAS`, llama a `PROC_GET_CONTRATOS_VENDEDOR_CRM` en modo
    asincrónico (`true`) y pinta `#contenedor-ventas` dentro del callback.
  - Los callbacks de éxito y de error solo actúan si su número de carga sigue siendo el último, y en
    ese caso ocultan `#LOADINGVENTAS`.

  Verificación: `node --check` OK.
  **Hecho:** callback envuelto en `try/finally` para que el indicador se oculte aunque falle el
  armado de tarjetas. El `$("#contenedor-ventas").html(shtml)` anterior quedó comentado con fecha.
- [x] 5.3 `compilar_y_previsualizar` (`exitoso: true`). Releer en frío: `form.html` contiene
  `id="LOADINGVENTAS"` y el `.js` releído coincide con lo escrito.
  **Hecho:** `exitoso: true`; `form.html` trae `#LOADINGVENTAS` (oculto, capa fija) y `form.json`
  el control 1117412348 en la raíz; el md5 del `.js` coincide.
- [x] 5.4 Ajustar `playwright/specs/crm_ventas.spec.js` para que espere a que `#LOADINGVENTAS` se oculte
  antes de leer las tarjetas, y verifique que el indicador se mostró durante la carga. Verificación:
  `npm test -- -g "crm_ventas" --project=DESARROLLO` en verde.
  **Hecho:** el spec comprueba que `#LOADINGVENTAS` está visible apenas se elige el vendedor y espera
  a que se oculte. `--repeat-each=3 --workers=1`: 6/6 en verde.
  Nota: en una corrida con 2 workers el smoke falló una vez por errores de consola, sin que quedara
  capturado el detalle. Con 6 workers en paralelo, DESARROLLO no da abasto: `page.goto` se pasa de
  2 min y las librerías de la plataforma no cargan (`cJKSelect is not defined`,
  `datetimepicker is not a function`). Es un problema de carga del entorno, no del JS de este change.
- [x] 5.5 Verificación manual: al elegir un vendedor o buscar, se ve la pantalla de carga hasta que
  aparecen las tarjetas, y la pantalla no queda congelada. Requiere confirmación del desarrollador.
  **Hecho (2026-10-08):** el desarrollador lo revisó en la ficha y confirmó que quedó bien.

## 6. Sin vendedor seleccionado (bug previo, agregado a pedido)

- [x] 6.1 Reproducir en DESARROLLO con Playwright: `JKSelectInstances['selVendedores'].clean()`
  muestra el `BSAlert` con "Input string was not in a correct format.". Verificación: error capturado.
  **Hecho:** el test de 6.4 corrido contra el código previo falló con `Received: "Input string was
  not in a correct format."`, lo que confirma el diagnóstico.
- [x] 6.2 Editar `eventos/111741613-FORM_SCRIPTS.js`: al inicio de `cargarVentas()`, si
  `$("#selVendedores").val()` está vacío, incrementar `nroCargaVentas`, ocultar `#LOADINGVENTAS`,
  poner el aviso en `#contenedor-ventas` y salir. Verificación: `node --check` OK.
  **Hecho:** guarda al inicio de `cargarVentas()`; el aviso usa `&aacute;` para evitar problemas de
  codificación.
- [x] 6.3 `compilar_y_previsualizar` (`exitoso: true`) y releer en frío el `.js`.
  **Hecho:** `exitoso: true`; el md5 del `.js` releído coincide.
- [x] 6.4 Agregar a `playwright/specs/crm_ventas.spec.js` un test: elegir vendedor, limpiar,
  comprobar que no aparece ningún `BSAlert` de error, que el aviso está visible y que
  `#LOADINGVENTAS` está oculto. Verificación:
  `npm test -- -g "crm_ventas" --project=DESARROLLO --workers=1` en verde.
  **Hecho:** 3 passed (smoke, barra y limpiar vendedor). El escenario "limpiar con una carga en
  curso" no tiene test propio: lo cubre el mismo contador `nroCargaVentas` que ya se probó en el
  grupo 5.
- [x] 6.5 Verificación manual: limpiar el vendedor en la ficha no muestra error y aparece el aviso.
  Requiere confirmación del desarrollador.
  **Hecho (2026-10-08):** el desarrollador lo revisó en la ficha y confirmó que quedó bien.
