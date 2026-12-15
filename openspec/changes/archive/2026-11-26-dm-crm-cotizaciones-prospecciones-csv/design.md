## Context

- `abm/crm_cotizaciones` (111741610) no es ABM (`NOMBRE_TABLA` vacío). Controles: `selVendedores`
  (17, oculto), `BUSCARCOTIZACION` (34), `FILTRARCOTIZACION` (15), `bCrearCotizacion` (25), `spinner`
  (38) y `HTMLCOTIZACIONES` (29). `FORM_ONLOAD` llama a `cargarFiltros()`, `cargarResumenPrecios()` y
  `cargarVendedores()`; toda la lógica vive en `FORM_SCRIPTS`.
- `cargarVendedores()` ya usa `_usuario.COD_VENDEDOR_POR_DEFECTO` y `PROC_GET_EQUIPOS_VEND_X_JEFE`
  (equipos con `EQUIPO_VENDEDORES.COD_JEFE_EQUIPO` = vendedor) para decidir si es jefe.
- `V_PROSPECTACION_MOVIL` existe solo en Jardines Paraguay (19 columnas, todo LEFT JOIN, sin filtros,
  sin `FECHA_HORA` ni códigos). En DESARROLLO no existe, pero sí todas las tablas y columnas que usa.
  En la copia de Paraguay nada interno la consume (SPs, vistas, webservices, browsers, reportes,
  eventos).
- Convenciones que condicionan: los webservices solo invocan SPs (sin SQL directo), la lógica de
  negocio va en la base (BD-01), DOM solo con jQuery, `BSAlert` en vez de `alert`, fechas a los SPs
  como `YYYY-MM-DD` y mostradas como `DD/MM/YYYY` (EVT-03), un objeto de parámetros por llamada (EVT-02).

## Goals / Non-Goals

**Goals:**
- Descarga CSV de prospecciones por vendedor, sumando las de sus equipos si es jefe, desde
  Cotizaciones.
- `V_PROSPECTACION_MOVIL` común a todos los clientes, compatible con la de Paraguay.
- Sección plegable cuyo comportamiento sea evidente para el usuario.

**Non-Goals:**
- Grilla o tarjetas con las prospecciones en pantalla.
- Corregir `abm/crm_prospectossupervisor` / `PROC_GET_PROSPECTOS_SUPERVISOR`.
- Elegir otro vendedor (se usa siempre `_usuario.COD_VENDEDOR_POR_DEFECTO`; `selVendedores` no se
  toca).
- Exportar a Excel (.xlsx).

## Decisions

### D1. Vista adaptada + SP de listado que lee solo de la vista
`PROC_LIST_PROSPECCIONES_VEND(P_COD_VENDEDOR, P_FECHA_DESDE, P_FECHA_HASTA)` hace
`SELECT ... FROM V_PROSPECTACION_MOVIL` con el filtro vendedor/jefe y el rango; el webservice se llama
igual que el SP. Lo pidió el desarrollador ("solo la vista") y cumple las convenciones.
- Alternativa descartada: webservice `DATASET_SQL` con SQL directo sobre la vista (lo que decía la
  tarea #6941): va contra "los webservices solo invocan SPs" y deja la regla del jefe en el SSQL.
- Alternativa descartada: SP que lee las tablas directamente: más portable, pero el desarrollador
  eligió centralizar en la vista.

### D2. Regla del jefe con `COD_JEFE_EQUIPO` en la vista
`WHERE V.COD_VENDEDOR = :P_COD_VENDEDOR OR V.COD_JEFE_EQUIPO = :P_COD_VENDEDOR`. Un vendedor que no es
jefe solo matchea por la primera condición; un jefe suma todos sus equipos (incluido el propio si es
jefe de él) sin consultas extra. Mismo criterio que `PROC_GET_EQUIPOS_VEND_X_JEFE`. Probado en
jardines-paraguay-test: jefe 2234, 22/09 a 22/10 -> 95 filas.

### D3. Rango de fechas en el SP, día "hasta" completo
Parámetros `DATE`; el SP compara `FECHA_HORA >= P_FECHA_DESDE AND FECHA_HORA < DATEADD(1 DAY TO
P_FECHA_HASTA)`. Cumple la convención (el SP, no el JS, incluye el día completo) sin depender de
`23:59:59` (no pierde milisegundos). Evita el error de `PROC_GET_PROSPECTOS_SUPERVISOR`.

### D4. Compatibilidad de la vista
- `CREATE OR ALTER VIEW` con lista explícita de columnas: las 19 originales en el mismo orden y las 5
  nuevas al final.
- `NOMBRE_PROSPECTO`/`EMAIL`: `COALESCE(P.x, CL.x)`, con `CLIENTES` unido solo cuando
  `COALESCE(PM.COD_PROSPECTO, 0) = 0`. Las filas con prospecto no cambian.
- `DOMICILIO`: se toma de `DOMICILIOS` solo si la fila no tiene prospecto y `PM.DOMICILIO` está vacío;
  el resto queda igual (sin `TRIM` sobre valores existentes).
- Efecto en Paraguay (copia de test): 26.670 filas igual que hoy, 101 nombres completados desde
  `CLIENTES`, 58 domicilios completados, 4 filas siguen sin contacto (sin prospecto ni cliente).
- El largo de `NOMBRE_PROSPECTO`, `EMAIL` y `DOMICILIO` puede ensancharse (el tipo resultante del
  `COALESCE`/`CASE`); no se trunca con `CAST` para no generar errores de conversión.

### D5. Contrato del SP de listado
Sin `RESULTADO`/`MENSAJE_ERROR` por fila: es un listado de solo lectura como
`PROC_GET_PROSPECTOS_SUPERVISOR` y `PROC_GET_COTIZACIONES_VEND_CRM`. Con parámetros nulos el `WHERE`
no matchea y devuelve cero filas; las validaciones de pantalla (vendedor, fechas) las hace el JS antes
de invocar. Sin manejador genérico `WHEN ANY` (convención de la casa). Columnas de retorno con
`TYPE OF COLUMN V_PROSPECTACION_MOVIL.<col>` para que el tipo siga a la vista en cada base.

### D6. Controles y layout
- `PANEL_PROSPECCIONES`: PANEL COLLAPSE (201), título "Prospecciones", `col-md-12`, en la raíz y
  movido antes de `BUSCARCOTIZACION` (`mover_control` deja el control ANTES del indicado).
- Adentro: `FECHA_DESDE_PROSP` y `FECHA_HASTA_PROSP` INPUT DATE (18) con `col-md-3`, y
  `BTN_DESCARGAR_PROSP` BUTTON (25) "Descargar CSV" con `col-md-2`.
  **Actualización (implementación, 2026-11-25):** se crearon como INPUT DATE2 (27, datepicker con
  botón de calendario) y el desarrollador pidió pasarlas a INPUT DATE común (18, `<input type="date">`
  nativo). Su valor es siempre `YYYY-MM-DD`: el JS las carga y las lee en ese formato (parseo estricto)
  y se las manda así al SP.
- Anchos solo por `RESPONSIVE`.

### D7. Indicador de plegado

**Actualización (implementación, 2026-11-25):** el PANEL COLLAPSE trae un ícono `fa-caret-down` fijo a
la derecha del título y el encabezado es un `<button>` (cursor de mano incluido).
`prepararPanelProspecciones()` alterna ese ícono (`fa-caret-down`/`fa-caret-right`) y corrige
`collapsed`/`aria-expanded` según el estado. El texto de ayuda "clic para ocultar/mostrar" se quitó a
pedido del desarrollador (no se veía bien): queda solo la flecha. El plan original era:
Al implementar, compilar y capturar la vista previa para ver qué dibuja el PANEL COLLAPSE nativo:
- Si ya trae flecha o ícono de estado, se usa y se agrega solo el texto de ayuda.
- Si no, una función `prepararPanelProspecciones()` en `FORM_SCRIPTS` (llamada desde `FORM_ONLOAD`)
  agrega con jQuery al encabezado un `<span>` de flecha y un `<span class="d-none d-md-inline ...">`
  con el texto, y los actualiza escuchando los eventos de colapso de Bootstrap del panel
  (`shown.bs.collapse` / `hidden.bs.collapse`), sin implementar un plegado propio.
- Cursor de mano: `role="button"` en el encabezado (Bootstrap lo trae) si el nativo no lo tiene.
- Estado inicial desplegado: si el nativo arranca plegado, se despliega desde `FORM_ONLOAD` con la API
  de collapse.
El selector exacto del encabezado sale del `form.html` compilado.

### D8. Generación del CSV en el navegador
- Función `descargarProspecciones()` en `FORM_SCRIPTS`, invocada desde el click de
  `BTN_DESCARGAR_PROSP`.
- Valida, muestra `#spinner`, llama `WebserviceJKMT.Ejecutar("PROC_LIST_PROSPECCIONES_VEND", {...})`
  asíncrono con fechas `moment(val, "DD/MM/YYYY").format("YYYY-MM-DD")`.
- `armarCsvProspecciones(filas)` arma el texto:
  - separador `;`, cada valor entre comillas con `"` duplicadas;
  - fechas formateadas `DD/MM/YYYY` (y `HH:mm` en `FECHA_HORA`/`FECHA_HORA_AGENDA`) con control de
    vacío (EVT-03);
  - nulos como vacío; `\r\n` entre filas;
  - BOM UTF-8 al inicio para que Excel respete tildes y ñ.
- Descarga con `Blob` + `URL.createObjectURL` y un `<a download>` creado con jQuery, removido después.
  No modifica el array recibido, así que descargas repetidas dan el mismo archivo.
- No se reutiliza `JSONToCSVConvertor` de `crm_prospectossupervisor`: no escapa comillas, usa `,`, y
  la llamada que lo usa muta los datos.
- Sin `alert`: avisos con `BSAlert`.

## Risks / Trade-offs

- **[Consumidor externo de la vista en Paraguay]**: algo fuera de JK3 (BI, consultas a mano) podría
  usarla. Mitigación: columnas originales intactas en nombre y orden, solo se completan valores que
  antes eran NULL y se agregan columnas al final; estado previo guardado en
  `rollback/V_PROSPECTACION_MOVIL-paraguay-rollback.sql`.
- **[`TYPE OF COLUMN` sobre una vista]**: si el motor lo rechazara al aplicar, se reemplaza por los
  tipos explícitos de la vista en DESARROLLO (se re-confirma el script antes de reintentar).
- **[Prospecciones sin vendedor/equipo]**: no tienen `COD_VENDEDOR` ni `COD_JEFE_EQUIPO`, así que no
  aparecen en ninguna descarga (igual que en el listado de supervisores).
- **[Comportamiento del PANEL COLLAPSE]**: no se pudo ver cómo se dibuja sin compilar (D7); el ajuste
  del encabezado se decide con la captura.
- **[Volumen]**: el rango lo elige el usuario; un rango de años en Paraguay puede traer decenas de
  miles de filas. Se acepta (es descarga, no grilla); el webservice es asíncrono con `#spinner`.
- **[tepic-test sin verificar]**: no respondió; las tablas son estándar del CRM y existen en las
  demás bases revisadas.
