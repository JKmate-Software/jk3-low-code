**Tarea JKmate:** #6249 -- Generador de asientos de compras: NIT/Proveedor, ver comprobante, imprimir asiento y reorden de grilla
**Ticket JKmate:** #74703 -- Asientos de compras sin nombre del Proveedor

## Why

El cliente (Campos de Paz) reporta que en el generador de asientos de compras (`abm/generadorAsientosCompras`)
no puede identificar a qué proveedor corresponde cada comprobante/asiento de la grilla. Se acordó resolverlo en
la grilla del formulario (no en la generación del asiento) y, de paso, sumar las acciones "ver comprobante" e
"imprimir asiento" que ya existen en el administrador de asientos de ventas, y reordenar la grilla para dejar
las columnas de estado al inicio.

## What Changes

- `PROC_TRAER_ASIENTOS_COMPRAS` devuelve dos campos nuevos al final de `RETURNS`: `RAZON_SOCIAL` y `CUIT` del
  proveedor (subselect a `PROVEEDORES` dentro del loop). Sin cambios en parámetros de entrada. Además se resetea
  `COD_ASIENTO_MODULO` en cada iteración (hoy una fila sin asiento hereda el valor de la fila anterior).
- Grilla `GRILLA_LISTADO_COMPROBANTES`: columnas nuevas `CUIT` ("NIT"), `RAZON_SOCIAL` ("Proveedor") y
  `VER_COMPROBANTE` ("Ver Comprobante", ícono que abre el reporte del comprobante del proveedor).
- Grilla `GRILLA_LISTADO_COMPROBANTES`: reorden por `POSICION` con los estados al inicio (ver spec).
- Botón nuevo `btnImprimirAsiento` ("Imprimir Asiento") en el pie (contenedor `CONTROL_FORM_100202082`), que
  imprime con `reporteAsientoModulos` los asientos de las filas seleccionadas que tienen asiento.
- El encabezado del asiento impreso ya muestra proveedor y NIT (`PROC_GET_ASIENTOS_MODULOS_ENCAB` devuelve
  `CLIENTE_PROV`/`CLIENTE_RUT` desde `PROVEEDORES.RAZON_SOCIAL`/`CUIT`): no requiere cambios en el reporte.

## Capabilities

### New Capabilities
- `generadorAsientosCompras/identificacion-proveedor-asientos-compras`: identificación del proveedor (NIT y
  razón social) en la grilla de comprobantes del generador de asientos de compras, y orden de columnas.
- `generadorAsientosCompras/impresion-comprobante-asiento-compras`: ver/imprimir el comprobante del proveedor
  desde la grilla e imprimir los asientos de los comprobantes seleccionados.

### Modified Capabilities
- (ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1002011603-generadorAsientosCompras` (`abm/generadorAsientosCompras`,
  COD_PROCESO_SISTEMA 1002011603). Ya tomado y montado en esta instancia.
  - Grilla `GRILLA_LISTADO_COMPROBANTES` (control 100202070): 3 columnas nuevas + cambio de `POSICION` de las 15
    existentes.
  - Control nuevo: botón `btnImprimirAsiento` en `CONTROL_FORM_100202082`.
  - Evento existente a modificar: `eventos/1002011603-FORM_SCRIPTS.js` (funciones nuevas `verComprobante()` e
    `imprimirAsiento()`, y armado de la celda `VER_COMPROBANTE` dentro de `cargarGrilla()`).
    `BTNACTUALIZAR_CLICK` no se modifica (solo llama a `cargarGrilla()`).
  - Evento nuevo: `BTNIMPRIMIRASIENTO_CLICK`.
- **Referencia de implementación:** `abm/administradorAsientosVentas` (1002011618): `verComprobante()`,
  `imprimirAsiento()`, `IMPRIMIRASIENTO_CLICK`, armado de la columna `VER_COMPROBANTE`. No se modifica.
- **Tools MCP:** `agregar_columna_grilla`, `modificar_columna_grilla`,
  `crear_control`, `crear_evento_control`, `linkear_webservice_formulario`, `linkear_reporte_formulario`,
  `compilar_y_previsualizar`, `liberar_inspeccion_formulario`.
- **Base de datos:** modificación de `PROC_TRAER_ASIENTOS_COMPRAS` (agrega campos de resultado `RAZON_SOCIAL
  VARCHAR(50)` y `CUIT VARCHAR(30)`; misma firma de entrada). Script en
  `db-scripts/generadorAsientosCompras/pendientes/`, se aplica solo con confirmación del desarrollador.
  - Consumidores según `JKMT_DONDE_SE_USA('PROC_TRAER_ASIENTOS_COMPRAS', NULL, NULL, NULL)`:
    - `abm/generadorAsientosCompras` (riesgo **BAJO**): `FORM_SCRIPTS` usa el webservice `getAsientosCompras`,
      que hace `SELECT *` del SP; solo gana columnas nuevas al final. El reset de `COD_ASIENTO_MODULO` corrige
      un valor arrastrado en filas sin asiento (afecta solo a este mismo formulario).
    - No hay otros consumidores.
- **Dependencias a declarar en `dependencias.json`** (hoy no linkeadas al formulario, verificado con
  `listar_webservices_del_formulario` / `listar_reportes_del_formulario`):
  - Webservice `PROC_GET_FORMATO_COMPROBANTE` (COD_METODO_WEBSERVICE 111741472).
  - Webservice `PROC_LLENAR_TABLA_TEMP_FILTRO` (111121135).
  - Reporte `reporteAsientoModulos` (COD_REPORTE_WEB 11174104).
  - Reporte `FacturaProv` (1118547): reporte por defecto que devuelve `PROC_GET_FORMATO_COMPROBANTE` cuando el
    tipo de comprobante no tiene formato configurado.
- **Pendiente con el cliente:** confirmar que el NIT del proveedor está cargado en `PROVEEDORES.CUIT` (y no en
  `NUMERO_DOCUMENTO`).
- **Fuera de alcance:** generación del asiento (`GENERAR_ASIENTO_PROV`, `GUARDAR_DETALLE_ASIENTO`), pasaje a
  contabilidad (`ASIENTOS`/`DET_ASIENTOS`), actualización de asientos ya generados.
