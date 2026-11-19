**Tarea JKmate:** #6854 -- Dividir renglón de artículo en varios artículos con cálculo de IVA - modificarComprobantesProveedores

# Proposal

## Why

En Tepic, cuando un comprobante de proveedor ya cargado tiene un renglón de artículo que en realidad corresponde a varios artículos, hoy la única salida es anular el comprobante y volver a cargarlo. El formulario `abm/modificarComprobantesProveedores` solo modifica la cabecera (número, tipo, fechas, CAI) y tiene arrastres que complican el uso: la búsqueda del comprobante pasa por otro formulario embebido en un iframe, se muestra una solapa de conceptos que no se usa y los importes se formatean por código.

## What Changes

- **Dividir renglón de artículo**: nueva acción sobre `GRIDARTICULOS`. Se elige un renglón y se cargan 2 o más artículos destino, cada uno con su total (IVA incluido).
  - Carga con staging: cada destino que el operador agrega, cambia o quita se graba en la tabla semi `SEMI_DET_DIV_RENGLONES_PROV`, con una llamada por acción. El lote es el renglón original (comprobante + orden). Ningún SP recibe la lista de destinos como parámetro BLOB.
  - Validaciones: la suma de los totales nuevos debe ser igual al `TOTAL` del renglón original; si el comprobante tiene asiento (`ASIENTOS_MODULOS`), cada artículo destino debe tener el mismo `ARTICULOS.COD_CUENTA_COMPRA` que el artículo original.
  - Bloqueo: no se puede dividir un renglón con dependencias (centros de costo por condición, relaciones de costos, sectores, cotizaciones), que haya pasado por el circuito de compras, con movimientos de stock o con descuentos/recargos.
  - El neto, el IVA y el impuesto de cada renglón nuevo se calculan con la alícuota de compra del artículo para el proveedor. Se muestran antes de confirmar.
  - Al confirmar, el renglón original se reemplaza por los nuevos en una sola transacción. Los totales de cabecera, las cuotas y el crédito del proveedor no cambian.
- **Búsqueda por número**: la lupa abre un browser nuevo que busca el comprobante por su número y muestra proveedor, tipo, fecha y total para distinguir números repetidos. **Se elimina** el modal `MODAL_VER_COMP_PROV` con el iframe de `abm/ver_comprobantes_proveedores`.
- **Solapa Conceptos oculta**: el tab `CONTROL_FORM_111122797` deja de mostrarse y `GRIDCONCEPTOS` deja de cargarse. No se borra.
- **Importes con clases de formato**: los totales de cabecera pasan a controles con `jk_Moneda`; las columnas numéricas de `GRIDARTICULOS` y `GRILLA_CUOTAS` llevan `jk_Numero`. Se quita el formateo por JS (`formatearNumeroinicio`, `toLocaleString`).

## Capabilities

### New Capabilities
- `modificarComprobantesProveedores/division-renglon-articulo`: dividir un renglón de artículo de un comprobante de proveedor en varios artículos manteniendo su total, con validaciones de cuenta contable y bloqueo por dependencias.
- `modificarComprobantesProveedores/busqueda-comprobante-por-numero`: búsqueda y selección del comprobante a modificar por su número, mediante browser.
- `modificarComprobantesProveedores/presentacion-comprobante`: qué se muestra del comprobante (solapas visibles, formato de importes).

### Modified Capabilities
_Ninguna._ No hay specs previas de este formulario.

## Impact

- **Código / formulario**: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/`
  - Eventos existentes a editar: `eventos/1111210261-FORM_SCRIPTS.js`, `eventos/1111210261-FORM_ONLOAD.js`, `eventos/1111210261-111122779-CONTROL_FORM_111122779_CLICK.js` (lupa), `eventos/1111210261-111122805-GRIDARTICULOS_ONPINTARCELDA.js`.
  - Eventos nuevos: click de los botones Dividir, Agregar, Quitar, Calcular y Confirmar división.
- **Tools MCP (estructura)**:
  - `eliminar_control`: `MODAL_VER_COMP_PROV` (111122810) y su HTMLBOX 111122811; HTMLBOX de totales 111122800.
  - `crear_control`: botón Dividir, modal de división (selector de artículo, total, botones y grilla de solo lectura), 9 controles de totales con `jk_Moneda`.
  - `modificar_columna_grilla`: columnas numéricas de `GRIDARTICULOS` (111122805) y `GRILLA_CUOTAS` (111749448) con `jk_Numero`.
  - `crear_browser` + `agregar_parametro_entrada_browser` + `agregar_columna_salida_browser` + `linkear_browser_formulario`.
  - `crear_webservice_desde_procedure` para los SPs nuevos.
  - `crear_evento_control`; `compilar_y_previsualizar`.
- **BD** (solo objetos nuevos, scripts `01` a `10` en `db-scripts/modificarComprobantesProveedores/pendientes/`):
  - Tabla staging `SEMI_DET_DIV_RENGLONES_PROV` y generador `GEN_SEMI_DET_DIV_RENGLONES_PROV`.
  - `PRV_VAL_RENG_ORIG_DIV_PROV`: valida el renglón original (existencia y dependencias).
  - `PRV_CALC_DIV_RENGLON_PROV`: valida los destinos del staging y calcula.
  - `PROC_INS_SEMI_DIV_RENG_PROV`, `PROC_SET_SEMI_DIV_RENG_PROV`, `PROC_DEL_SEMI_DIV_RENG_PROV`, `PROC_LIST_SEMI_DIV_RENG_PROV`: abrir el lote, agregar o cambiar, quitar y listar destinos.
  - `PROC_GET_CALC_DIV_RENG_PROV`: previsualización.
  - `PROC_INS_DIV_RENGLON_PROV`: validación y grabación.
  - `PROC_LIST_COMP_PROV_X_NRO`: búsqueda por número.
  - Ningún SP tiene parámetros BLOB. No se modifica ningún objeto existente; se reutiliza sin cambios `JKMT_TOTAL_IMP_ART_PROV_INV`.
- **Dependencias nuevas a declarar** en `dependencias/dependencias.json`: browser `BROW_PROC_LIST_COMP_PROV_X_NRO`; webservices `PROC_INS_SEMI_DIV_RENG_PROV`, `PROC_SET_SEMI_DIV_RENG_PROV`, `PROC_DEL_SEMI_DIV_RENG_PROV`, `PROC_LIST_SEMI_DIV_RENG_PROV`, `PROC_GET_CALC_DIV_RENG_PROV`, `PROC_INS_DIV_RENGLON_PROV`. También los webservices que el formulario ya usa y no están declarados (`PROC_GET_COMP_PROV_COM_X_COD`, `PROC_GET_COMP_PROV_X_COD`, etc.) se detectan y linkean con confirmación, según `skills/detectar_dependencias_faltantes.md`.
- **Fuera de alcance**: dividir renglones de conceptos; modificar la cabecera más allá de lo que ya hace el formulario; regenerar asientos (la regla de misma cuenta lo evita); el formulario `ver_comprobantes_proveedores` sigue existiendo para otros usos.
