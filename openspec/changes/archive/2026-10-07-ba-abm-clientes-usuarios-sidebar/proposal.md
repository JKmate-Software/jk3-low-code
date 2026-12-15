**Tarea JKmate:** #6217 - Agregar ABM de Clientes y ABM de Usuarios al sidebar + datagrid CLIENTES_USUARIOS

## Why

El Portal de Tickets no tiene accesos directos en el sidebar a los ABM administrativos de Clientes
y Usuarios, que ya existen como formularios (`abm/clientes` y `abm/usuarios`). Además, el ABM de
Usuarios no muestra la relación usuario-cliente (tabla `CLIENTES_USUARIOS`), que hoy solo puede
consultarse por fuera del formulario.

## What Changes

- Agregar en el sidebar del Portal de Tickets (plantilla `Portal de Tickets`), visible solo para
  usuarios admin, dos accesos directos: "Clientes" (`/abm/clientes`) y "Usuarios" (`/abm/usuarios`).
- El formulario `abm/clientes` **no se modifica** — ya existe y cubre el ABM completo de CLIENTES;
  este change solo agrega su entrada de navegación.
- En el formulario existente `abm/usuarios` (`1111111512-usuarios`), agregar un datagrid nuevo que
  liste los registros de `CLIENTES_USUARIOS` asociados al usuario que se está editando.

## Capabilities

### New Capabilities
- `usuarios/datagrid-clientes-usuarios`: datagrid de `CLIENTES_USUARIOS` relacionados al usuario,
  dentro del formulario ABM de Usuarios ya existente.
- `portal_de_tickets/sidebar-admin-clientes-usuarios`: dos ítems de navegación admin-only en el
  sidebar del Portal de Tickets, hacia `abm/clientes` y `abm/usuarios`.

### Modified Capabilities
(ninguna — no se altera el comportamiento de `usuarios/color-perfil-fijo-usuario`,
`portal_de_tickets/sidebar-dashboards-admin` ni `portal_de_tickets/sidebar-mi-agenda`, se agregan
capabilities nuevas junto a ellas)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1111111512-usuarios/` (proceso `abm/usuarios`, tabla
  `USUARIOS`). Se agrega un control grilla (`TABLA_ASOCIADA = CLIENTES_USUARIOS`) con sus columnas,
  siguiendo el mismo patrón que las relaciones ya existentes en este formulario (ej. "Zonas
  Cobranzas", "Usuarios Estudios").
- **Tools MCP**: `crear_control` (contenedor + grilla) y `agregar_columna_grilla` (columnas del
  datagrid), seguido de `compilar_y_previsualizar` obligatorio antes de dar por terminado el cambio
  en este formulario.
- **Plantilla afectada**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` — edición directa de
  la función `crearListadoTiposReclamosMenu()` (no es un formulario Low-Code generado, es código
  fuente editable), agregando una nueva sección admin-only con el mismo markup (`nav-link` +
  `sidebar-icon` + `span.ocultar-al-contraer`) y el mismo gate `esAdmin` que ya usa la sección
  "Dashboards" existente.
- **Formulario `abm/clientes`**: sin cambios — no está tomado en esta instancia y no hace falta
  tomarlo, solo se referencia su ruta desde el sidebar.
- **Cambios de BD**: sin cambios de esquema. `CLIENTES`, `USUARIOS` y `CLIENTES_USUARIOS` ya
  existen (confirmado en la tarea vía `search_objects`). No hay DDL ni INSERT directo involucrado.
- **Dependencias nuevas**: ninguna — el datagrid sobre `TABLA_ASOCIADA` no requiere declarar un
  webservice/browser/reporte adicional, igual que los demás datagrids ya presentes en este
  formulario.
