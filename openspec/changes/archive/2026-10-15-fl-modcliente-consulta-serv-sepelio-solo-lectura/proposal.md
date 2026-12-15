**Tarea JKmate:** #6347 — Modal modCliente de consulta_serv_sepelio: pasar a solo lectura, derivar edicion a ABM resumido

## Why

La modal `modCliente` de `abm/consulta_serv_sepelio` deja editar en línea los datos de cliente y
solicitante (nombre, teléfono, email, etc.) y el botón "Actualizar" los graba directo vía
`Actualizar_Cliente_Solicitante`. Esto es confuso: el usuario puede terminar modificando el
registro de una persona (que puede estar compartido con otros servicios/contratos) desde una
pantalla de consulta puntual, en vez de pasar por el ABM de clientes. Además, hoy existen tres
mecanismos distintos que ya hacen "reemplazar cliente/solicitante por otro" de forma redundante
(el botón "Cambiar Cliente" y los eventos `CLICKBUSCAR` de cada campo de texto de cliente, y los
tres eventos `CLICKBUSCAR` de los campos de solicitante sin un botón equivalente), lo que conviene
unificar al mismo tiempo que se bloquea la edición directa.

## What Changes

- Los datos de cliente y solicitante en `modCliente` pasan a ser de solo lectura (no editables).
- **BREAKING**: se elimina el botón "Actualizar" (`CONTROL_FORM_100381169`) y su evento, que hoy
  graba directo los campos editados vía `Actualizar_Cliente_Solicitante` — deja de tener sentido
  una vez que los campos no se pueden editar en línea.
- **BREAKING**: se eliminan los eventos `CLICKBUSCAR`/`CLICKLIMPIAR` de los campos individuales de
  cliente (`txtApePatCli`, `txtNomCli`, `txtNroDocCli`) y de solicitante (`txtApePatSol`,
  `txtNomSol`, `txtNroDocSol`) — su lógica de "buscar y reemplazar" queda concentrada en los dos
  botones de reemplazo (ver abajo) en vez de duplicada por campo.
- El botón existente "Cambiar Cliente" (`CONTROL_FORM_100381957`) se renombra a "Reemplazar
  cliente" y conserva su lógica actual (búsqueda vía `buscarClienteBrow` + `Actualizar_Cliente_SS`).
- Se agrega un botón nuevo "Reemplazar solicitante", análogo al de cliente, que concentra la
  lógica hoy duplicada en los tres eventos `CLICKBUSCAR` de solicitante (búsqueda vía
  `buscarClienteBrow` + `Actualizar_Solicitante_SS`).
- Se agrega un mecanismo (botón/link) para cliente y para solicitante que abre el ABM de clientes
  resumido en un iframe dentro de una modal, replicando el patrón de `btnModDifunto` /
  `#iframe_clienteresumido` / `#MODAL_CLIENTER` de `abm/llamada_dat_per`, para quien necesite
  modificar un dato de esa persona (teléfono, email, etc.) que ya no se edita en línea.
- Se agrega una indicación visual en la modal de si el cliente y el solicitante son la misma
  persona (hoy solo hay un texto de ayuda estático en el control `CONTROL_FORM_100381964`).
- El botón "Nuevo Cliente" (`CONTROL_FORM_100381958`, abre `/abm/clientes` en una ventana nueva)
  no se modifica — cubre un caso distinto (alta de un cliente nuevo) fuera del alcance de este
  change.

## Capabilities

### New Capabilities
- `consulta_serv_sepelio/modcliente-solo-lectura`: la modal `modCliente` muestra cliente y
  solicitante en modo solo lectura, con reemplazo unificado por botón y derivación de la edición
  al ABM de clientes resumido vía iframe.

### Modified Capabilities
(ninguna — `modCliente` no tiene spec previa; no hay otra capability con requirements afectados)

## Impact

- **Formulario**: `abm/consulta_serv_sepelio` (`COD_PROCESO_SISTEMA` 1000110352), modal `modCliente`
  (`COD_PROCESO_SISTEMA_CONTROL` 100381156).
- **Controles a modificar** (tools MCP `modificar_control`/`eliminar_control`, no edición directa
  de `form.json`):
  - Cliente: `txtApePatCli` (100381157), `txtNomCli` (100381159), `txtApeMatCli` (100381160),
    `txtNroDocCli` (100381163), `txtTelFijCli` (100381158), `txtTelCelCli` (100381167),
    `txtEmaCli` (100381228), `txtRucCli` (dentro del HTMLBOX `CONTROL_FORM_100381956`),
    `ddlTipoDocCliente` (11253246), `txtNom2Cli` (100383060) → solo lectura.
  - Solicitante: `txtApePatSol` (100381162), `txtNomSol` (100381168), `txtApeMatSol` (100381164),
    `txtNroDocSol` (100381165), `txtTelFijSol` (100381166), `txtTelCelSol` (100381161),
    `txtEmaSol` (100381229), `ddlTipoDocSol` (11253247), `txtNom2Sol` (100383061) → solo lectura.
  - `CONTROL_FORM_100381957` ("Cambiar Cliente") → renombrar TITULO a "Reemplazar cliente".
  - `CONTROL_FORM_100381169` ("Actualizar") → eliminar.
- **Controles a crear** (tool MCP `crear_control`): botón "Reemplazar solicitante"; botón/link
  "Modificar cliente" y "Modificar solicitante" (abren el iframe); iframe + modal contenedora
  (`#iframe_clienteresumido` / modal nueva, siguiendo `abm/llamada_dat_per`); indicador visual de
  "mismo cliente y solicitante".
- **Eventos a eliminar** (`eventos/`): los 6 archivos `*_CLICKBUSCAR.js`/`*_CLICKLIMPIAR.js` de los
  campos de cliente y solicitante listados arriba, y `1000110352-100381169-CONTROL_FORM_100381169_CLICK.js`.
- **Eventos a crear**: evento `CLICK` para "Reemplazar solicitante" (adaptando la lógica hoy en
  `TXTNOMSOL_CLICKBUSCAR` y análogos, con `Actualizar_Solicitante_SS`); eventos `CLICK` para los
  botones/links que abren el iframe de modificación.
- **Webservices/SP involucrados**: `Actualizar_Cliente_SS` y `Actualizar_Solicitante_SS` (sin
  cambios, se siguen llamando desde los botones de reemplazo) — `Actualizar_Cliente_Solicitante`
  deja de usarse desde este formulario al eliminar "Actualizar" (no se borra el SP, solo se
  elimina este consumidor).
- **Base de datos**: sin cambios de esquema previstos (no se detectó la necesidad de crear/alterar
  tabla, procedure, vista, trigger, índice ni insertar datos para este change).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — `buscarClienteBrow` ya está
  linkeado (se usa hoy en los eventos existentes); el iframe apunta a `/abm/clientes_resumido`, que
  no es un objeto JK3 a linkear (es una URL de otro formulario, mismo mecanismo que
  `abm/llamada_dat_per`).
- **Formulario de referencia** (solo lectura, no se modifica): `abm/llamada_dat_per`
  (`COD_PROCESO_SISTEMA` 100384994), patrón `btnModDifunto` / evento
  `100384994-11258173-BTNMODDIFUNTO_CLICK.js`.
