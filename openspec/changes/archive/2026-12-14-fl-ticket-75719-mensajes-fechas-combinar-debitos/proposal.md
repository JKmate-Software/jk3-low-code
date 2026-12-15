**Tarea JKmate:** #7212 -- Corregir mensajes de validación de fechas en "Combinar Información" de Emisión de débitos automáticos
**Ticket JKmate:** #75719 -- Error en emisión de débito automático para tarjeta

# Proposal

## Why

Zunda no pudo combinar la información para generar el archivo de Tarjeta Naranja: al presionar "Combinar
Información" apareció "Ingresar y/o habilitar la fecha hasta de la emisión", pero en pantalla no existe ningún
campo "fecha hasta de la emisión". Un cambio anterior renombró los títulos de `fechaDesde` y `fechaHasta` a
"Fecha Primer Débito" y "Fecha Segundo Débito", y los `BSAlert` quedaron con los nombres viejos, tanto en
"Combinar Información" como al guardar la emisión. Además, otros avisos del formulario nombran campos con un
nombre distinto al que se ve ("banco" por "Entidad de cobro", "fecha de presentación" por "Presentar"), y uno
muestra un acento roto. El usuario no puede saber qué dato le falta.

## What Changes

Cambian textos de avisos (se validan los mismos campos, en el mismo orden) y se corrige una condición que nunca
se cumplía:

- Click de `btnCombinar`: los avisos de `fechaDesde`, `fechaHasta`, `fechaPresentar` y `selBanco` nombran
  "Fecha Primer Débito", "Fecha Segundo Débito", "Presentar" (en "Fechas del archivo") y "Entidad de cobro".
- Guardar una emisión (`guardarNuevoRegistro` en `FORM_SCRIPTS`): los avisos de `fechaDesde` y `fechaHasta`
  nombran "Fecha Primer Débito" y "Fecha Segundo Débito".
- Click de `btnActualizarComprobantes`: el aviso de `fechaPresentar` nombra "Presentar" en "Fechas del archivo"
  (hoy habla de "fecha de presentacion de comprobantes", y ese campo no está en la solapa Comprobantes).
- `GuardarArchivo` en `FORM_SCRIPTS`: el aviso de modo sin seleccionar se ve con el acento correcto ("acción").
- Click de `btnCombinar` y de `btnActualizarComprobantes`: la validación de Entidad de cobro compara
  `selBanco` con `null`, pero el control vacío devuelve `""`, así que el aviso nunca aparecía (sin entidad, Combinar
  mostraba el aviso del comercio y Actualizar comprobantes seguía de largo). La condición pasa a detectar el
  control vacío, y el aviso de entidad aparece.

Fuera de alcance: avisos sobre datos internos (`filtro`, `codEmision`), los `alert(error)`/`BSAlert(error)` y
los mensajes que devuelve un SP (`MENSAJE_ERROR`, `MENSAJE`).

## Capabilities

### New Capabilities
- `emisiondebitosautomaticos/avisos-validacion`: avisos que el formulario muestra al usuario cuando falta un dato
  antes de combinar, guardar, actualizar comprobantes o guardar el archivo de una emisión de débitos automáticos.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1005010253-emisiondebitosautomaticos/` (`abm/emisiondebitosautomaticos`,
  "Emisión de débitos automáticos"), tomado en el VCS para este change.
- **Eventos** (modificación de código existente editando su `.js` en `eventos/`, sin cambios de controles):
  - click (`COD_TIPO_EVENTO` 2) de `btnCombinar` (`COD_PROCESO_SISTEMA_CONTROL` 100201904);
  - click de `btnActualizarComprobantes` (100201802);
  - `FORM_SCRIPTS` (funciones `guardarNuevoRegistro` y `GuardarArchivo`).
- **BD**: sin cambios de esquema ni scripts en `db-scripts/`.
- **Webservices/dependencias**: ninguno nuevo ni modificado; nada que declarar en `dependencias.json`.
