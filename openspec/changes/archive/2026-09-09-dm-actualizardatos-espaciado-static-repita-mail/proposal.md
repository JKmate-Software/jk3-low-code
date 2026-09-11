## Why

En `abm/actualizardatos`, el panel de datos personales se ve con sus controles pegados entre sí
por falta de gutter de Bootstrap, expone como inputs de texto editables cuatro campos que en
realidad el formulario ya trata como no editables (los deshabilita por JS al cargar), y el campo
"Repita Mail" queda siempre vacío porque nunca se sincroniza con "Mail" — lo que además hace que la
validación de coincidencia de mails nunca pueda pasar sin que el usuario la tipee a mano. Los tres
problemas afectan la misma pantalla y fueron diagnosticados en la misma exploración, por lo que se
resuelven juntos.

## What Changes

- Agregar gutter y padding de Bootstrap al panel `CONTROL_FORM_10001708` (`class="row g-3 px-3
  pt-3"`) para separar visualmente los controles entre sí y contra el borde de la sección — mismo
  patrón raíz y misma resolución que el change ya archivado
  `2026-09-09-dm-ingreso-reclamo-cards-margen-icono`.
- Convertir a STATIC (no editable por naturaleza, en vez de INPUT deshabilitado por JS) los cuatro
  controles que el formulario ya deshabilita permanentemente al cargar: Nombre (`NOMBRE_`),
  Dirección (`DIRECCION_`), Nro. Documento (`NRO_DOCUMENTO_`) y Fecha de Nacimiento
  (`FECHA_NACIMIENTO_`).
- Limpiar en `eventos/1000110197-FORM_SCRIPTS.js` las cuatro líneas `.prop("disabled", true)` sobre
  esos controles, que quedan obsoletas una vez que son STATIC, y ajustar cómo `CargarDatos()` les
  asigna su valor si el control STATIC no expone `.val()` igual que un INPUT (a confirmar en
  design.md).
- Hacer que "Repita Mail" (`EMAILREPITE_`) sea un espejo permanente de "Mail" (`EMAIL_`): se
  sincroniza en la carga inicial de datos y ante cualquier edición posterior de "Mail" por parte del
  usuario. La validación existente de coincidencia entre ambos campos se mantiene sin cambios.
- Fondo transparente para los cuatro controles STATIC (`NOMBRE_`, `DIRECCION_`, `NRO_DOCUMENTO_`,
  `FECHA_NACIMIENTO_`), igual al de la pantalla, en vez del fondo que la plantilla les da por
  defecto. Resuelto con CSS scoped por ID dentro del HTMLBOX ya existente
  `CONTROL_FORM_10001871` (ver design.md — `CLASE: "bg-transparent"` no alcanzó a pisar una regla
  existente con `!important`, que no se toca).

## Capabilities

### New Capabilities
- `actualizardatos/espaciado-panel-datos-personales`: separación visual (gutter + padding) entre los
  controles del panel de datos personales y contra el borde de la sección.
- `actualizardatos/campos-no-editables-datos-personales`: Nombre, Dirección, Nro. Documento y Fecha
  de Nacimiento se muestran como texto no editable (STATIC) en vez de inputs deshabilitados por JS.
- `actualizardatos/confirmacion-mail-automatica`: "Repita Mail" se completa y actualiza
  automáticamente con el valor de "Mail", tanto al cargar el formulario como ante cualquier edición
  posterior.

### Modified Capabilities
(ninguna — no hay capabilities existentes registradas para este formulario)

## Impact

**Código/formulario afectado:**
- `JK3-ADA/Forms/1000110197-actualizardatos/eventos/1000110197-FORM_SCRIPTS.js` — quitar las 4 líneas
  `.prop("disabled", true)` sobre `NOMBRE_`/`DIRECCION_`/`NRO_DOCUMENTO_`/`FECHA_NACIMIENTO_` en
  `InicioFormulario()`; ajustar en `CargarDatos()` cómo se les asigna valor si STATIC no soporta
  `.val()`; agregar `$("#EMAILREPITE_").val(data[0].EMAIL);` en `CargarDatos()`.
- `JK3-ADA/Forms/1000110197-actualizardatos/eventos/1000110197-10001706-EMAIL_BLUR.js` (o el evento
  que design.md determine) — agregar la réplica en vivo de `EMAIL_` hacia `EMAILREPITE_`.
- Control `CONTROL_FORM_10001708` (DIV, panel de datos personales) — cambia su `CLASE` para agregar
  gutter y padding de Bootstrap.
- Controles `NOMBRE_` (`10001695`), `DIRECCION_` (`10001700`), `NRO_DOCUMENTO_` (`10001705`) y
  `FECHA_NACIMIENTO_` (`10001696`) — cambia su `COD_TIPO_CONTROL` de INPUT TEXT/INPUT DATE2 a STATIC,
  y su `CLASE` agrega `bg-transparent` (no alcanza solo, ver siguiente ítem).
- Control HTMLBOX `CONTROL_FORM_10001871` (modal "Foto de Perfil", `TEXTO`) — agrega una regla CSS
  scoped por ID (`#NOMBRE_, #DIRECCION_, #NRO_DOCUMENTO_, #FECHA_NACIMIENTO_ { background-color:
  transparent !important; }`) dentro de su `<style>` ya existente, sin tocar el resto del contenido.

**Tools MCP para el cambio estructural:**
- `modificar_control` sobre `CONTROL_FORM_10001708` para el `CLASE` con gutter/padding.
- `modificar_control` sobre cada uno de los 4 controles para cambiar su `COD_TIPO_CONTROL` a STATIC.
- `modificar_control` sobre los mismos 4 controles para agregar `CLASE: "bg-transparent"`
  (insuficiente, ver design.md).
- `modificar_control` sobre el control HTMLBOX `CONTROL_FORM_10001871` para agregar la regla CSS
  scoped por ID que sí resuelve el fondo transparente.
- `compilar_y_previsualizar` después de la tanda de cambios de control, protocolo obligatorio de
  este repo, y lectura fresca de `form.html`/`form.json` para verificar cada `ID` puntual.

**Cambios de BD:** sin cambios de esquema — este change no toca ninguna tabla, procedure, vista ni
trigger.

**Dependencias nuevas a declarar en `dependencias.json`:** ninguna — el webservice usado
(`getDatosClienteXDoc`) ya está declarado en
`JK3-ADA/Forms/1000110197-actualizardatos/dependencias/dependencias.json`.
