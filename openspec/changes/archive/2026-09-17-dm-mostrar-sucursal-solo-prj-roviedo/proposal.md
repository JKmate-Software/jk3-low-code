## Why

En `abm/crm_cotizacion_productos`, el select ajax "Sucursal" (`selSucursal`) se muestra siempre, sin importar el proyecto (PRJ) activo. El negocio necesita que ese control solo tenga sentido — y por lo tanto solo se muestre — cuando el precompilador activo es `PRJ_ROVIEDO`; para cualquier otro PRJ debe quedar oculto.

## What Changes

- El control `selSucursal` (label + input) se oculta al cargar el formulario cuando el precompilador activo NO es `PRJ_ROVIEDO`.
- Cuando el precompilador activo es `PRJ_ROVIEDO`, el control permanece visible (comportamiento actual, sin cambios).
- No se modifica el filtro (`PCOD_USUARIO`) ni ningún otro comportamiento del select — solo su visibilidad.

## Capabilities

### New Capabilities
- `crm_cotizacion_productos/visibilidad-select-sucursal-por-prj`: define para qué PRJ el select ajax "Sucursal" del formulario debe mostrarse u ocultarse.

### Modified Capabilities
(ninguna — no hay spec previa archivada para este formulario)

## Impact

- **Formulario/control afectado**: `JK3-ADA/Forms/111741626-crm_cotizacion_productos` — control `selSucursal` (`COD_PROCESO_SISTEMA_CONTROL` 1117411069, tipo select ajax).
- **Tool MCP para el cambio estructural**: ninguna — no cambia ninguna propiedad de `selSucursal` en base (título, dataset, filtro se mantienen igual); el ocultamiento es puramente de UI vía JS de evento.
- **Evento a editar** (ya existente, se edita el `.js` directo): `JK3-ADA/Forms/111741626-crm_cotizacion_productos/eventos/111741626-FORM_SCRIPTS.js`, función `inicializarValores()` (línea ~38, junto al seteo de filtros de `JKSelectInstances["selSucursal"]`). Se agrega una condición `if (!existePrecompilador("PRJ_ROVIEDO")) $("#selSucursal").parent().hide();`, siguiendo el mismo patrón ya usado en esa misma función para `btnEnviarCotizacion` (línea ~35-36).
- **Cambios de BD**: sin cambios de esquema — no requiere ningún script en `db-scripts/`.
- **Dependencias nuevas**: ninguna — no se agrega ni modifica ningún webservice/browser/reporte declarado en `dependencias/dependencias.json`. `existePrecompilador` ya se usa dos veces en este mismo archivo (líneas 171 y 344), no es una función nueva.
