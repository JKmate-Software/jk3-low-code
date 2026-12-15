## 1. JS del formulario (`abm/crm_inicio`)

- [x] 1.1 Leer `JK3-ADA/Forms/112335116-crm_inicio/AGENTS.md` antes de tocar el formulario, y
      verificar que `eventos/112335116-FORM_SCRIPTS.js` está en la versión esperada (la función
      `cargarEstadisticas` usa `resultados[0].*` con concatenación directa)
- [x] 1.2 En `eventos/112335116-FORM_SCRIPTS.js`, agregar la función
      `formatoEstadistica(valor, prefijo, sufijo)` (devuelve "—" si el valor es
      `null`/`undefined`/`""`, y si no `prefijo + valor + sufijo`; el `0` se muestra). Verificar
      releyendo el archivo que la función quedó declarada en el `SCRIPT`, con `let` para
      las variables locales
- [x] 1.3 En `cargarEstadisticas`, reemplazar las asignaciones `.text(...)` de `lblPresupuesto`
      (`%`), `lblCalificacion`, `lblNroCotizaciones`, `lblValorComisiones`
      ("Ventas potenciales: " + `$`), `lblVentas` (`$`), `lblMora` (`%`), `lblRanking` (`#`) y
      `lblDiasActividad` por llamadas a `formatoEstadistica`. Agregar el guard de `resultados`
      vacío (todos los labels en "—") y dejar comentadas, con fecha, las líneas originales.
      `FECHA_ACTUAL` sigue igual. Verificar releyendo la función
- [x] 1.4 Si la escritura del `.js` falla por el mtime del VFS, copiarlo desde el scratchpad
      (`cp`) y confirmar el contenido con una lectura nueva
- [x] 1.5 En `cargarEstadisticas`, mostrar u ocultar con `.toggle(hayDato)` (sin dato:
      `null`/`undefined`/`""`; el `0` es dato):
      - `COTIZACIONES_X_CERRAR`: `#lblNroCotizaciones` y su hermano `.destacado-titulo`. La flecha
        `<a href="/abm/crm_cotizaciones">` no se toca.
      - `DIAS_SIN_ACTIVIDAD`: `$("#lblDiasActividad").closest(".destacado-dias")`.

      "Ventas potenciales" no se oculta: sigue con "Ventas potenciales: —" (se volvió atrás a
      pedido del desarrollador). Esos dos labels ya no muestran "—" (si hay dato, siguen
      formateados como hoy). Editar vía scratchpad + `cp`, con `node --check`, y verificar con `cmp` que el `.js` persistido es
      idéntico. Después, `compilar_y_previsualizar` con `exitoso: true`

## 2. HTML precargado (control HTMLBOX)

- [x] 2.1 Con `modificar_control` sobre `CONTROL_FORM_1117411295`
      (`COD_PROCESO_SISTEMA_CONTROL 1117411295`), propiedad `TEXTO`: reemplazar únicamente
      `<span id="lblValorComisiones">Ventas potenciales: $4</span>` por
      `<span id="lblValorComisiones"></span>`, partiendo del `TEXTO` actual de `form.json`. Verificar
      en la respuesta de la tool que se guardó bien
- [x] 2.2 Llamar a `compilar_y_previsualizar`, esperar `exitoso: true` y releer `form.html`
      buscando `lblValorComisiones`: no debe quedar el literal "$4" y el resto del HTMLBOX tiene
      que seguir igual

## 3. Stored procedure `PROC_GET_ESTADISTICAS_CRM`

- [x] 3.1 Escribir el script en
      `db-scripts/crm_inicio/pendientes/proc_get_estadisticas_crm_sin_valores_ficticios.sql`:
      `CREATE OR ALTER PROCEDURE PROC_GET_ESTADISTICAS_CRM` con la misma firma, las dos ramas
      `MES`/`ANIO` asignando `NULL` a los ocho indicadores y `FECHA_ACTUAL` igual que hoy, más la
      fuente original comentada para rollback. Verificar que el archivo existe y que la firma
      coincide con `RDB$PROCEDURE_PARAMETERS`
- [x] 3.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script (no se
      ejecuta DDL sin esa confirmación). Solo después de aplicarlo, mover el archivo a
      `db-scripts/crm_inicio/aplicados/AAAAMMDD-proc_get_estadisticas_crm_sin_valores_ficticios.sql`
- [x] 3.3 Verificar con `query_database`:
      `SELECT * FROM PROC_GET_ESTADISTICAS_CRM(<cod_usuario>, 'MES')` y con `'ANIO'` devuelven
      `FECHA_ACTUAL` con valor y los ocho indicadores en `NULL`

## 4. Testing automatizado (Playwright)

- [x] 4.1 `crm_inicio` estaba en `playwright/formularios.json` pero el smoke genérico fallaba: el
      formulario abre, pero es un panel armado con HTMLBOX y no expone controles que el ritual
      pueda ejercitar. A pedido del desarrollador, se marcó con `excluirDelRitualGenerico: true` (con
      `motivoExclusion`). Verificado: `npm test -- specs/_smoke.spec.js -g "crm_inicio"` ya no genera
      el caso. La cobertura de este change queda en la verificación manual (grupo 5)

## 5. Verificación manual

- [x] 5.1 Abrir `abm/crm_inicio` y confirmar, con captura o descripción del desarrollador, que en
      "Mes actual":
      - calificación, ventas, presupuesto, ranking y mora muestran "—";
      - no se ven el número ni el rótulo "Cotizaciones por cerrar" (la flecha a cotizaciones sí),
        ni "días sin actividad"; se ve "Ventas potenciales: —";
      - no aparece `4`, `ORO` ni `null` en ninguna parte
- [x] 5.2 Cambiar el toggle a la vista anual y confirmar lo mismo (sin `14`, `4` ni `ORO`)
