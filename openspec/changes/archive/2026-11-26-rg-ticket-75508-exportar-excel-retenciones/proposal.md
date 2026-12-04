**Tarea JKmate:** #6963 -- Config. listado de retenciones: boton Listar y Exportar a Excel (ticket 75508)
**Ticket JKmate:** #75508 -- listado de retencion el boton exportar, no funciona

## Why

En `abm/config_listado_retenciones`, el botón "Exportar" no exporta nada. Solo llena la grilla de la
pestaña "Datos Exportar" y no descarga ningún archivo. Parque del Descanso necesita bajar a Excel las
retenciones que muestra la grilla (ticket #75508). Además, en algunas combinaciones de impuesto y
cómputo la consulta falla sin aviso: con `EXPORTAR = 1`, IVA o Ingresos Brutos "A favor del
Contribuyente" devuelven una fila de error ("Esta configuración no genera archivo para exportar") que
el evento ignora, y la grilla queda con una fila vacía.

## What Changes

- Nuevo botón **Listar** (`btnListar`): valida los filtros, consulta `wsListRetenciones` con
  `EXPORTAR = 0`, muestra el error del SP o el aviso de "sin retenciones" y llena la grilla en la
  pestaña de datos (lo que hoy hace "Exportar", sin el error silencioso).
- **BREAKING** (de comportamiento): el botón **Exportar** (`btnExportar`) deja de llenar la grilla. Con
  la misma consulta, descarga un `.xlsx` con las retenciones del período. Ya no pide la columna `LINEA`
  (`EXPORTAR = 1`), que ningún flujo usaba.
- Los errores de `PROC_LIST_RETENCIONES` (`RESULTADO = 0` / `MENSAJE_ERROR`) y los errores de llamada
  se muestran con `BSAlert` (se elimina el `alert`).
- La pestaña "Datos Exportar" pasa a llamarse **Retenciones** y la columna "Retenciones Ganancia" pasa a
  **Retención** (también aplica a IVA, IIBB y TEM).
- "Imprimir" no cambia.

## Capabilities

### New Capabilities
- `config_listado_retenciones/listado-retenciones-pantalla-excel`: listar en pantalla y exportar a
  Excel las retenciones del período según impuesto y cómputo, con aviso de errores y de resultado
  vacío.

### Modified Capabilities
- `config_listado_retenciones/listado-retenciones-impreso`: se reescribe el escenario "Exportación sin
  cambios", que suponía que `btnExportar` generaba un archivo con la columna `LINEA` (nunca lo hizo).
  Ahora dice que el Excel trae las mismas retenciones que el impreso.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/111741409-config_listado_retenciones/`
  - `eventos/111741409-FORM_SCRIPTS.js`: funciones compartidas (validación de filtros, consulta,
    armado del Excel).
  - `eventos/111741409-111746597-BTNEXPORTAR_CLICK.js`: pasa a descargar el `.xlsx`.
  - Evento nuevo `click` de `btnListar`.
- **Tools MCP (estructura)**: `crear_control` (botón `btnListar`, tipo 25), `crear_evento_control`
  (`click` de `btnListar`), `modificar_control` (título de la pestaña `DATOS_EXP`),
  `modificar_columna_grilla` (título de `RETENCION_GANANCIA` en `GRILLA_DATOS_EXPORTAR`),
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. `PROC_LIST_RETENCIONES` y `wsListRetenciones` no se modifican, así
  que no corresponde `JKMT_DONDE_SE_USA`.
- **Dependencias**: ninguna nueva (`wsListRetenciones` ya está declarado en `dependencias.json`). La
  librería de Excel (`XLSX`) es la que ya carga la plataforma, la misma que usa la exportación de
  grillas.
- **Clientes**: formulario estándar. El cambio llega a todos los clientes que lo usen al instalar la
  versión. Quien usara "Exportar" para ver la grilla ahora tiene que usar "Listar".
