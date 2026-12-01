# Proposal

## Why

PROMED pidió simplificar el formulario "Detalles Precios de Articulos" (`abm/DetallePrecioArticulos`, `COD_PROCESO_SISTEMA` 1111210200): hay una pestaña que no usan (Liquidación Prestador), un botón que no corresponde (Exportar) y una etiqueta con un nombre que no refleja lo que hace (Actualizar Cotizacion). Son ajustes de presentación sin impacto en datos.

## What Changes

- Ocultar la pestaña **Liquidación Prestador** (`TAB_LIQ_PRESTA`, 11112916; ancla `TAB_TAB_LIQ_PRESTA`) para todos los usuarios. El control y su contenido (`txtLiquidaPrestador` 11112918, botón "Act." 11112919) siguen existiendo; solo dejan de mostrarse.
- Renombrar la etiqueta del control `txtActuaCotizacion` (11112920, pestaña Precio Galeno) de "Actualizar Cotizacion" a **"Nuevo precio galeno"**. El ID no cambia.
- Ocultar el botón **Exportar** (`CONTROL_FORM_11112963`, evento click `JSONToCSVConvertor(DataTableToJSON("GRILLA_LISTA_PRECIO"), ...)`), junto a "Ver Historial", sin dejar hueco en la fila.
- Fuera de alcance: la corrección de "Precio Editable" (`PRECIO_EDITABLE_ORDEN_VIS`) y cualquier otro cambio en `GuardarDetalle`; "Exp. Formato Archivo" (`CONTROL_FORM_111121009`) no se toca.

## Capabilities

### New Capabilities
- `detalle_precio_articulos/presentacion-detalle-precios`: qué pestañas, etiquetas y acciones muestra el formulario de detalle de precios de una lista.

### Modified Capabilities
<!-- Ninguna: no hay spec previo del formulario. -->

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1111210200-DetallePrecioArticulos/` (DESARROLLO). Estructura y JS de FORM_SCRIPTS.
- **Tools MCP:** `modificar_control` (título de `txtActuaCotizacion`); ocultar pestaña y botón por JS en `FORM_SCRIPTS` (evento de formulario existente, edición del `.js` ya existente); `compilar_y_previsualizar`.
- **Base de datos:** sin cambios de esquema.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
- **Riesgo:** bajo. El JS de actualización masiva (`switch(pestanaActiva)` con `case "TAB_TAB_LIQ_PRESTA"`) queda inerte al no poder activarse la pestaña.
- **Nota de entorno:** en DESARROLLO este formulario está desactualizado respecto de `promed-test` (faltan `BTN_VER_HISTORIAL_LISTA_PRECIO` y `ddlProveedorBusq`); verificar al aplicar que los controles afectados coinciden con los IDs citados.
- **Trazabilidad:** sin tarea ni ticket asociados.
