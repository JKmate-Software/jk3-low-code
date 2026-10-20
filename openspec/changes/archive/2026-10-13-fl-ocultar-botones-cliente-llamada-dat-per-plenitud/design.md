## Context

`btnNuevoSolicitante` (`COD_PROCESO_SISTEMA_CONTROL` 11258140) y `btnNuevoCliente`
(`COD_PROCESO_SISTEMA_CONTROL` 11258146) son botones simples (`COD_TIPO_CONTROL` 25) sin lógica de
visibilidad propia -- hoy se renderizan siempre. Ver proposal.md por el motivo de negocio.

`btnModDifunto` es distinto: vive dentro del panel `divModDifunto`
(`COD_PROCESO_SISTEMA_CONTROL` 11258172), que **ya tiene** lógica de mostrar/ocultar propia, ajena a
la instalación:
- `eventos/100384994-FORM_ONLOAD.js` arranca ocultándolo (`$("#divModDifunto").addClass('d-none')`).
- `eventos/100384994-10038922-CONTROL_FORM_10038922_CLICK.js` (línea 77) y
  `eventos/100384994-FORM_SCRIPTS.js` (línea 552, dentro del callback de
  `BrowsersJKMT.Iniciar('buscarClienteBrow', ...)`) lo muestran (`removeClass("d-none")`) cuando el
  operador confirma o busca un cliente para el difunto.
- `eventos/100384994-FORM_SCRIPTS.js` función `limpiarDatosDifunto()` (línea 631) lo vuelve a ocultar.

Si solo se oculta `divModDifunto` en el `onLoad`, cualquiera de esos dos `removeClass("d-none")`
existentes lo reaparecería igual en PRJ_PLENITUD -- el chequeo de instalación tiene que replicarse en
esos dos puntos, no solo en el `onLoad`.

## Goals / Non-Goals

**Goals:**
- Ocultar `btnNuevoSolicitante`, `btnNuevoCliente` y `btnModDifunto`/`divModDifunto` cuando la
  instalación activa sea `PRJ_PLENITUD`, sin dejar una ventana en la que `divModDifunto` reaparezca
  por su lógica existente de búsqueda/confirmación del difunto.
- No afectar el resto del flujo (búsqueda de cliente del difunto, carga de sus datos en los campos
  `txtNomFin`/`txtApePatFin`/etc.) -- solo la visibilidad del botón de edición.

**Non-Goals:**
- No se toca el modal `clientes_resumido` ni los webservices que invoca (`PROC_...`,
  `getNombreXCodCliente`, etc.).
- No se generaliza el patrón a otros formularios -- solo `llamada_dat_per`.
- No se cambia la lógica de `bloquearCamposExtinto`/`btnLimpiarExtinto`, que sigue funcionando igual.

## Decisions

- **Detección de instalación:** `existePrecompilador("PRJ_PLENITUD")`, el mismo patrón multi-tenant ya
  usado en este mismo `onLoad` para `PRJ_AREVALO` (línea 15 de
  `eventos/100384994-FORM_ONLOAD.js`) y en el change ya archivado
  `fl-bloquear-tipo-servicio-plenitud` para otro formulario.
- **`btnNuevoSolicitante` / `btnNuevoCliente`:** ocultar con `.hide()` dentro de un bloque
  `if (existePrecompilador("PRJ_PLENITUD")) { ... }` agregado en
  `eventos/100384994-FORM_ONLOAD.js` -- son botones simples sin contenedor especial, análogo al bloque
  `PRJ_AREVALO` ya existente en el mismo archivo (usa `$("#ID").parent().hide()` para otros
  controles; acá al ser botones sueltos alcanza con `$("#btnNuevoSolicitante").hide()` /
  `$("#btnNuevoCliente").hide()` directo sobre el control, sin envolver el padre).
- **`btnModDifunto` / `divModDifunto`:** en vez de solo agregar el ocultamiento en el `onLoad` (ya
  ocurre ahí por defecto, ver Context), envolver los dos `removeClass("d-none")` que lo muestran
  (`CONTROL_FORM_10038922_CLICK.js` línea 77, `FORM_SCRIPTS.js` línea 552) con
  `if (!existePrecompilador("PRJ_PLENITUD")) { $("#divModDifunto").removeClass("d-none"); }` -- así el
  panel nunca se reactiva para esa instalación, sea cual sea el camino (confirmación de titular o
  búsqueda de cliente) que lo dispare.
- **Ubicación del cambio:** editar directo los tres archivos `.js` de eventos ya existentes
  (`eventos/100384994-FORM_ONLOAD.js`, `eventos/100384994-10038922-CONTROL_FORM_10038922_CLICK.js`,
  `eventos/100384994-FORM_SCRIPTS.js`) -- no se crea ni modifica ningún control, por lo que no aplica
  ninguna tool MCP de estructura.

## Risks / Trade-offs

- [Riesgo] Ocultar `btnNuevoSolicitante`/`btnNuevoCliente` con `.hide()` deja el espacio vacío en el
  layout (no colapsa como `parent().hide()` sobre un contenedor propio) → Mitigación: verificar
  visualmente en el preview (`abrir_vista_previa_formulario`/`capturar_vista_previa_formulario`) con
  PRJ_PLENITUD activo; si el espacio vacío se nota, ocultar el `<div>` padre (`divNuevoSolicitante` /
  el panel que contiene a `btnNuevoCliente`) en vez del botón suelto, igual que el bloque `PRJ_AREVALO`
  ya hace para sus propios controles.
- [Riesgo] Puede existir un tercer punto que haga `removeClass("d-none")` sobre `divModDifunto` no
  detectado en esta revisión (el repo no permite grep ilimitado, ver `AGENTS.md` del formulario) →
  Mitigación: durante el apply, antes de dar la tarea por cerrada, volver a buscar
  `divModDifunto` en los `.js` de `eventos/` del formulario para confirmar que no quedó ningún
  `removeClass` sin el guard.
