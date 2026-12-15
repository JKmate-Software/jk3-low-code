## Context

Ver proposal.md - Why/Impact. Dos piezas ya existentes se tocan:
- Formulario `abm/usuarios` (`JK3-ADA/Forms/1111111512-usuarios/`), que ya tiene varios datagrids
  de relación (`TABLA_ASOCIADA`) montados bajo tabs (`USUARIOS_ZONAS_COBRANZA`,
  `USUARIOS_PERFILES_SEGURIDAD`, `USUARIOS_ESTUDIOS_GESTIONA`, etc.), todos con el mismo patrón:
  `COD_USUARIO` oculto como clave + una columna visible tipo `SELECT` hacia la tabla relacionada.
- Plantilla `Portal de Tickets` (`JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`), cuyo sidebar
  ya tiene un precedente de sección admin-only (`sidebar-dashboards-admin`, spec existente) agregada
  dentro de `crearListadoTiposReclamosMenu()` condicionada por `esAdmin = _usuario.DE_CREAR === 1`.

`CLIENTES_USUARIOS` es una tabla puente simple: `COD_CLIENTE` + `COD_USUARIO`, PK compuesta, FK a
`CLIENTES` y a `USUARIOS` (ver `extract_ddl`). `CLIENTES.NOMBRE` es el campo de descripción natural
para el selector.

El formulario `abm/clientes` no está tomado en esta instancia y, por decisión explícita del
desarrollador, queda fuera de alcance — solo se referencia su ruta desde el sidebar.

## Goals / Non-Goals

**Goals:**
- Reusar el patrón ya existente de datagrid de relación dentro de `abm/usuarios`, sin introducir un
  mecanismo nuevo.
- Reusar el patrón ya existente de sección admin-only del sidebar (mismo gate `esAdmin`, mismo
  markup), sin introducir un segundo mecanismo de visibilidad condicional.

**Non-Goals:**
- No se modifica el formulario `abm/clientes`.
- No se crea ningún SP/webservice nuevo — el datagrid opera directo sobre `TABLA_ASOCIADA` como los
  demás datagrids de relación de este formulario.
- No se decide un mecanismo genérico de "menú" en base de datos (`MENUS`/`ITEMS_MENUS`/
  `JKMT_AGREGAR_NUEVO_FORM_A_MENU`) — confirmado con el desarrollador que el sidebar de este portal
  vive en la plantilla, no en esas tablas.

## Decisions

### 1. Datagrid de `CLIENTES_USUARIOS`: tab nueva en `abm/usuarios`, patrón idéntico a los existentes
Se agrega un `CONTROL_FORM` contenedor (tab, hermano de "Zonas Cobranzas"/"Perfiles de seguridad")
con un datagrid `TABLA_ASOCIADA = CLIENTES_USUARIOS`, columna `COD_USUARIO` oculta/clave (igual que
en `USUARIOS_ZONAS_COBRANZA`) y columna `COD_CLIENTE` visible como `SELECT AJAX` con
`DATASET = SELECT NOMBRE, COD_CLIENTE FROM CLIENTES ORDER BY NOMBRE`,
`CAMPO_CLAVE_DATASET = COD_CLIENTE`, `CAMPO_DESC_DATASET = NOMBRE`.
**Alternativa descartada**: crear un webservice/browser dedicado para buscar clientes — no se
justifica, ningún datagrid de relación existente en este formulario usa ese mecanismo para su
columna de selección.

### 2. Sidebar: nueva sección "Administración" admin-only, mismo patrón que "Dashboards"
Se agrega, dentro del bloque `${esAdmin ? ... : ''}` de `crearListadoTiposReclamosMenu()`, una
sección nueva (`<li class="sidebar-titulo ...">Administración</li>` + `<li class="nav-item
sidebar-item">` con los dos `<a class="nav-link">`) ubicada junto a la sección "Dashboards"
existente, en vez de agregar los dos ítems dentro de "Dashboards" (son conceptualmente distintos:
ABMs administrativos vs. estadísticas).
**Alternativa descartada**: meter los dos ítems en la sección "Dashboards" ya existente — se
descarta por mezclar conceptos (ABMs vs. dashboards) bajo un título que no los describe.

## Risks / Trade-offs

- [`plantilla.js` es compartida por todo el Portal de Tickets, no por formulario] → el cambio se
  limita a agregar un bloque nuevo dentro del `esAdmin ? ... : ''}` ya existente, sin tocar lógica
  de las secciones vigentes (cubierto por el requirement "Resto del sidebar sin cambios").
- [El datagrid nuevo no tiene validación de duplicados a nivel UI, solo la PK compuesta de BD] →
  aceptable: es el mismo comportamiento que ya tienen los demás datagrids de relación de este
  formulario (ninguno valida duplicados client-side).
