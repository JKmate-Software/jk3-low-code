**Ticket JKmate:** #75270 -- Modificación Libro de Compras PDF y exportado a Excel (VU y PF)

## Why

Valles Unidos y Protección Familiar reportan dos errores del Libro IVA Compras web
(`abm/LibroIVACompras`): el PDF no muestra el total general de la columna Exento, y el botón Exportar
baja el libro de IVA aunque esté elegido "Libro de Honorario". Los dos impiden usar el libro del mes
tal como sale del sistema. Análisis completo en
`docs/explorations/75270-libro-iva-compras-exento-excel-validacion.md`.

## What Changes

- El PDF `SR_Libro_IVA_Compra_ARG` muestra el total de Exento en la fila "Total General:", con el
  mismo formato que el resto de los totales (hoy queda vacío aunque el transporte entre páginas sí lo
  acumula).
- El botón Exportar (`BTN_EXPORTAR`) respeta la opción "Libro de Honorario": el Excel trae solo los
  comprobantes de los tipos marcados como libro de honorarios, igual que el PDF y la grilla.
- Efecto colateral aceptado: al partir de la versión de DESARROLLO del SP, en las bases de VU/PF la
  fecha del detalle del PDF pasa de `dd/mm/aaaa` a `dd/mm/aa` (la de 4 dígitos se corta en la
  columna del reporte).

Fuera de alcance (pendiente de decisión interna): el formato del Excel pedido por el cliente
(13 columnas, orden y títulos), una fila por comprobante en el Excel y el ancho de la columna fecha
del reporte.

## Capabilities

### New Capabilities
- `libroivacompras/impresion-y-exportacion`: totales del PDF del libro y selección del libro (IVA u
  honorarios) en la exportación a Excel del formulario `abm/LibroIVACompras`.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `abm/LibroIVACompras` (`COD_PROCESO_SISTEMA` 1008010180). Evento `click` del
  control `BTN_EXPORTAR` (`COD_PROCESO_SISTEMA_CONTROL` 11185189, función `BTN_EXPORTAR_CLICK`).
  Se modifica el código del evento existente; no hay cambios de controles.
- **Tools MCP**: ninguna estructural. Edición del `.js` del evento existente (o
  `crear_evento_control` con el código completo) y `compilar_y_previsualizar`.
- **Base de datos**: sin cambios de esquema. `CREATE OR ALTER` de `LIST_LIBRO_IVA_COMPRA_ARG_FMT`
  (misma firma, solo lógica interna): `db-scripts/LibroIVACompras/pendientes/LIST_LIBRO_IVA_COMPRA_ARG_FMT-total-exento.sql`.
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - Reporte `SR_Libro_IVA_Compra_ARG` (riesgo MEDIO): consume `LIST_LIBRO_IVA_COMPRA_ARG_FMT`, que
    cambia solo lógica interna. Lo usan `PRJ_ARGENTINA` y `PRJ_CHILE`: ambos pasan a ver el total de
    Exento.
- **Webservices**: `PROC_GET_LIBRO_IVA_COMPRAS` y `PROC_GET_IVA_COMPRAS_GRAL` ya declaran
  `ES_LIBRO_HONORARIOS` (Smallint). `PROC_GET_LIBRO_IVA_COMPRAS_FUT` no lo declara: no se le envía.
- **Dependencias nuevas**: ninguna.
