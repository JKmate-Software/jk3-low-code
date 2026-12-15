**Tarea JKmate:** #6120 -- Ramón Oviedo - Anulación de precontratos: combo Coordinador muestra vendedor y error "input string" al llenar grilla

## Why

En el formulario de Anulación de precontratos (cliente RAMON OVIEDO, COD_CLIENTE 501793) el botón `BTN_BUSCAR` falla con el error "input string" cuando el usuario no elige Vendedor (o Sucursal), y el combo `COORDINADORES` no tiene ningún efecto sobre la búsqueda: el usuario elige un coordinador y la grilla no refleja esa elección (o directamente falla). Hay que hacer que la búsqueda respete los filtros tal como el usuario los entiende.

Diagnóstico (verificado en DESARROLLO):
- `BTN_BUSCAR_CLICK` valida con `BSAlert` pero **no corta** la ejecución, y envía `""` a los parámetros `Integer` `COD_SUCURSAL` / `COD_VENDEDOR_ING` del webservice `PROC_PRE_CONTRATOS_A_ANULAR` (COD_METODO_WEBSERVICE 1118559) → error de conversión "input string".
- `BTN_BUSCAR_CLICK` nunca lee `#COORDINADORES`.
- El combo `COORDINADORES` (dataset `PROC_GET_VENDEDORES_JEFES`) está bien: los coordinadores **son** los jefes de equipo (`EQUIPO_VENDEDORES.COD_JEFE_EQUIPO`), por eso aparecen nombres de vendedores. Confirmado por el desarrollador.
- La validación de fecha nunca dispara (`moment("", ...).format()` devuelve `"Invalid date"`, no `""`) y `FORM_ONLOAD` fija `30/MM/YYYY` del mes anterior, que es una fecha inválida cuando el mes anterior es febrero.
- El SP `PROC_PRE_CONTRATOS_A_ANULAR` ya soporta lo necesario: `NULL` en `COD_SUCURSAL`/`COD_VENDEDOR_ING` = "todos", y si `COD_VENDEDOR_ING` es un jefe de equipo incluye los contratos de todo su equipo.
- En `GRILLA_CONTRATOS`, la columna 14 (`CONTROL_GRID_11116964_14`) muestra el campo `COMERCIALIZADORA` con el título "Sucursales" (engañoso), y el campo `NOMBRE_SUCURSAL` que el SP ya devuelve no se muestra en ninguna columna.

## What Changes

- `BTN_BUSCAR_CLICK`: Fecha y Sucursal pasan a ser obligatorias con validación que corta la búsqueda; Vendedor y Coordinador son opcionales. El valor enviado en `COD_VENDEDOR_ING` es el Vendedor si está elegido, si no el Coordinador, y si no hay ninguno se omite (`undefined` → `NULL` en el SP = todos los vendedores de la sucursal). Nunca se envía `""` a un parámetro numérico.
- `FORM_ONLOAD`: la fecha por defecto pasa a ser el último día real del mes anterior.
- `GRILLA_CONTRATOS`: la columna `CONTROL_GRID_11116964_14` (`COMERCIALIZADORA`) pasa a titularse "Comercializadora"; se agrega una columna "Sucursal" (campo `NOMBRE_SUCURSAL`) en posición 15, a continuación, no editable, mismas propiedades que el resto.
- Sin cambios en combos, webservices, SP ni esquema de BD (el SP ya devuelve `NOMBRE_SUCURSAL`).

## Capabilities

### New Capabilities
- `anulacion_pre_contratos/busqueda-precontratos-a-anular`: reglas de filtros (fecha, sucursal, vendedor, coordinador) de la búsqueda de precontratos pendientes de anular.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/111161043-anulacion_pre_contratos/`
  - `eventos/111161043-11116963-BTN_BUSCAR_CLICK.js` (evento existente, edición directa del `.js`)
  - `eventos/111161043-FORM_ONLOAD.js` (evento existente, edición directa del `.js`)
- **Tools MCP para cambio estructural**: `modificar_columna_grilla` (título de `CONTROL_GRID_11116964_14`) y `agregar_columna_grilla` (nueva columna `NOMBRE_SUCURSAL` en `GRILLA_CONTRATOS`, control 11116964), más `compilar_y_previsualizar` al final.
- **Cambios de BD**: sin cambios de esquema. `PROC_PRE_CONTRATOS_A_ANULAR`, `PROC_GET_VENDEDORES_JEFES` y `PROC_GET_VENDEDORES` no se modifican (no aplica `JKMT_DONDE_SE_USA`).
- **Dependencias nuevas en `dependencias.json`**: ninguna (`PROC_PRE_CONTRATOS_A_ANULAR` ya está declarado).
- **Fuera de alcance**: filtro en cascada Coordinador → Vendedor; limpiar el `CAMPO_FILTRO: "CAMPO"` del control `VENDEDOR`; excluir de `PROC_GET_VENDEDORES_JEFES` a los jefes de equipos dados de baja (2 casos en DESARROLLO, SP compartido).
