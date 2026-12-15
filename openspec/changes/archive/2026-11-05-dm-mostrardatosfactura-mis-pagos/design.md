## Context

`abm/mostrardatosfactura` (1007311530) es el portal de autogestión del cliente: `FORM_ONLOAD` toma
el DNI de `_usuario.ALIAS`, obtiene el `COD_CLIENTE` con `getDatosClienteXDocumento` y llama a
`getDatosXDni(cod_cliente)` (en `FORM_SCRIPTS`), que carga `GRILLA_FACTURAS` con
`llenarGrillaConPost` y la adapta a celular con `ajustarColumnasMobile()` + un listener de
`matchMedia` (`registrarListenerMobileFacturas`). Hoy `ajustarColumnasMobile` tiene hardcodeado
`#GRILLA_FACTURAS` y conoce sus columnas (`FECHA`, `LINK`, `TOTAL`).

El comprobante de una factura se abre con `obtenerReporte(i)`: abre la pestaña en blanco en el click,
arma `params` y llama a `mostrarPDF(params, nuevaPestana)` (`WebapiJKMT.llamada` →
`stimulsoft/getreportpdf`), que asigna la URL a la pestaña o la cierra y hace `BSAlert` en error.

El origen de la grilla de pagos es `cargarPagosClientes` / `abrirReporteRecibo` de
`abm/consultageneralcliente` (1002011519): `PROC_GET_COBROS_CLI(COD_CLIENTE)` y
`ReporteJKMT.stimulsoft("reporteReciboCaja", {COD_MOVIMIENTO_FONDO})`.

## Goals / Non-Goals

**Goals:**
- Reusar `mostrarPDF` y la lógica de adaptación a celular para las dos grillas, sin duplicarlas.
- No alterar el comportamiento observable de `GRILLA_FACTURAS`.

**Non-Goals:**
- Modificar `PROC_GET_COBROS_CLI`, su webservice o `abm/consultageneralcliente`.
- Filtrar los movimientos por tipo (riesgo aceptado, ver proposal.md).
- Corregir el `.fila` de `abrirReporteRecibo` en el origen.

## Decisions

**D1. Títulos con Titulo JK3 (`COD_TIPO_CONTROL` 39), texto en `TITULO`.** Lo eligió el
desarrollador. No es contenedor, así que `GRILLA_FACTURAS` queda en la raíz sin `mover_control` de
padre. Alternativas descartadas: PANEL (obliga a mover la grilla existente dentro), STATIC (se
renderiza como input readonly), HTMLBOX con `<h5>`. Orden final en la raíz: título facturas →
`GRILLA_FACTURAS` → título pagos → `GRILLA_PAGOS` → `modalPdf` → `spinner`. Ojo con
`mover_control`: `nuevoControlAnteriorId` deja el control **antes** del indicado; verificar el orden
en `form.json` tras compilar.

**D2. `GRILLA_PAGOS` como SELGRID (20), columnas copiadas de `GRILLA_PAGOS_CLI`.** `TOTAL` va sin
`CLASE` y se formatea en JS igual que `GRILLA_FACTURAS`: `<div class='text-right text-nowrap'>$` +
`Number(TOTAL).toLocaleString('es-ES')` + `</div>` (`Number()` por si el webservice `DATASET_SQL`
devuelve el total como texto). **Excepción explícita a EVT-01 y GRID-02, decidida por el
desarrollador (2026-11-05)** para que las dos grillas del portal muestren el importe igual
(`$1.680.000`). Historia: primero se implementó con `CLASE` `jk_Numero` y valor crudo, pero en la
prueba se vio crudo y sin `$`; el `cFuncionesGrillas.js` montado sí formatea `jk_Numero`, así que
queda sin explicar si el runtime difiere de esa copia. Formatear por código queda fijo al formato
argentino; el reemplazo por clases en las dos grillas queda para otro change.
`VER_RECIBO` lleva `TITULO` "Recibo" (en el origen es `&nbsp;`). `RESPONSIVE` de la grilla
`col-md-12`.

**D3. Orden por fecha en JS.** `PROC_GET_COBROS_CLI` no tiene `ORDER BY` y no se modifica. En
`cargarPagos` se ordena el array por `FECHA` cruda descendente **antes** de formatearla a
`DD/MM/YYYY` (con el string formateado el orden sería incorrecto). Desempate por
`COD_MOVIMIENTO_FONDO` descendente.

**D4. Recibo por `obtenerRecibo(i)` + `mostrarPDF` existente.** `obtenerRecibo(i)` abre la pestaña en
blanco de forma síncrona, toma la fila con `FuncionesGrillas.data("GRILLA_PAGOS").filas[i]` y arma
`params = { COD_MOVIMIENTO_FONDO, _nombreReporte_: "reporteReciboCaja", codUsuario: _cod_usuario,
folder: "others", _metadata_: "1" }`, igual que `obtenerReporte` para facturas, y llama a
`mostrarPDF(params, nuevaPestana)`. No hace falta un SP de formato: el nombre del reporte es fijo.
El índice `i` es el del array ya ordenado que se pasa a `llenarGrillaConPost`, como en facturas.

**D5. Adaptación a celular parametrizada.** `ajustarColumnasMobile` pasa a recibir la configuración
de una grilla (id, columna de fecha y ajustes de encabezado) y se agrega un `ajustarGrillasMobile()`
que la aplica a las dos grillas; el listener de `matchMedia` (renombrado, registrado una sola vez)
llama a esta última. Para pagos, la fecha en mobile va como segunda línea de `NRO_COMPROBANTE` con
`<span class='small text-muted d-md-none'>`, el mismo recurso CSS que facturas. Alternativa
descartada: duplicar la función para la grilla nueva.

**D6. Escritura del evento.** `FORM_SCRIPTS` es un evento existente: se reescribe completo (Edit/Write
del `.js` o `crear_evento_formulario` con el código entero), sin append por shell, y se relee en
frío contra el original. Cambios a `getDatosXDni`: además de cargar facturas llama a
`cargarPagos(cod_cliente)`. Código reemplazado se comenta con fecha, según la convención.

## Risks / Trade-offs

- [El SP trae todo `MOVIMIENTOS_FONDOS` no revertido del cliente, incluidos posibles egresos o el
  original de un movimiento revertido] → Riesgo aceptado por el desarrollador. Si aparecen filas que
  no son pagos, se resuelve en otro change con un SP propio de autogestión.
- [DataTables podría reordenar por su orden por defecto] → `GRILLA_FACTURAS` ya respeta el orden del
  array; verificar en la prueba manual que `GRILLA_PAGOS` también.
- [`folder: "others"` podría no ser la carpeta de `reporteReciboCaja`] → Se verifica en la prueba
  del botón de recibo; si falla, se ajusta el valor (no cambia specs ni tasks).
- [Historial largo de un cliente antiguo] → Paginación de DataTables; sin límite de fecha por
  decisión del desarrollador.
- [Los webservices no requieren token y reciben `COD_CLIENTE` desde el cliente] → Mismo patrón ya
  vigente en `getUltimasFacturas`; fuera de alcance.

## Migration Plan

Sin cambios de BD. Despliegue = cambios estructurales + evento + compilación. Rollback: eliminar los
3 controles nuevos con `eliminar_control` y volver a escribir la versión anterior de `FORM_SCRIPTS`
(queda en BD como versión previa, `COD_MODIFICACION` anterior).
