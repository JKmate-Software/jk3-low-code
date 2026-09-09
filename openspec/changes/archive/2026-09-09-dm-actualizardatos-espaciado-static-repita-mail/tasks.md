## 1. Espaciado del panel de datos personales

- [x] 1.1 Con `modificar_control` sobre `CONTROL_FORM_10001708` (`abm/actualizardatos`), cambiar
      `CLASE` a `"g-3 px-3 pt-3"` — verificar comparando `CLASE` del control antes y después con
      `obtener_estado_formulario` o la lectura puntual del control.
- [x] 1.2 Ejecutar `compilar_y_previsualizar` y, con lectura fresca de `form.html` (buscar el `ID`
      `CONTROL_FORM_10001708` puntual, no listar todo el árbol), confirmar que el contenedor quedó
      con `class="CONTROL_CONTAINER row g-3 px-3 pt-3"`.

## 2. Campos no editables como STATIC

- [x] 2.1 Con `modificar_control`, cambiar `COD_TIPO_CONTROL` a `6` (STATIC) en los cuatro
      controles: `NOMBRE_` (`10001695`), `DIRECCION_` (`10001700`), `NRO_DOCUMENTO_` (`10001705`) y
      `FECHA_NACIMIENTO_` (`10001696`) — verificar cada uno con la lectura puntual del control tras
      la llamada.
- [x] 2.2 Ejecutar `compilar_y_previsualizar` y, con lectura fresca de `form.html`, confirmar que
      los cuatro `ID` puntuales se renderizan como STATIC (no como `<input>`) y anotar qué etiqueta
      HTML y qué método jQuery (`.text()`, `.html()`, u otro) corresponde para asignarles valor —
      ver design.md > Decisión 2 (verificación en apply, no supuesta de antemano).
      **Hallazgo**: un STATIC en esta plantilla se sigue renderizando como
      `<input type="text" ... class="form-control-static form-control-plaintext " readonly />`
      (no un `<span>`/`<div>`) — sigue siendo un `<input>`, solo que `readonly` en vez de
      `disabled`. jQuery `.val()` sigue funcionando exactamente igual que antes (getter/setter
      nativo de `<input>`), así que `CargarDatos()` NO necesita cambiar de método — ver ajuste en
      2.4.
- [x] 2.3 En `eventos/1000110197-FORM_SCRIPTS.js`, dentro de `InicioFormulario()`, comentar (con
      fecha y autor, no borrar sin rastro) las 4 líneas `$("#<ID>").prop("disabled", true);` sobre
      `NRO_DOCUMENTO_`, `DIRECCION_`, `FECHA_NACIMIENTO_` y `NOMBRE_` — verificar que el archivo
      guardado ya no ejecuta ese `.prop()` sobre esos 4 IDs.
      Comentadas con `// Comentado 2026-09-09 - Diego Medina - ...` en vez de borradas.
- [x] 2.4 En la misma `CargarDatos()`, ajustar las líneas `$("#NOMBRE_").val(...)`,
      `$("#DIRECCION_").val(...)`, `$("#FECHA_NACIMIENTO_").val(...)` y
      `$("#NRO_DOCUMENTO_").val(...)` al método jQuery correcto para un STATIC, según lo verificado
      en 2.2 — verificar abriendo el formulario compilado y confirmando visualmente que los cuatro
      campos muestran el valor cargado del cliente (no quedan vacíos).
      **Sin cambio de código**: 2.2 confirmó que STATIC sigue siendo un `<input readonly>`, así que
      `.val()` sigue siendo el método correcto — las 4 líneas de `CargarDatos()` quedan igual que
      antes. Pendiente de confirmación visual (ver 5.2).
- [x] 2.5 Con `modificar_control`, agregar `CLASE: "bg-transparent"` a los mismos cuatro
      controles STATIC (`NOMBRE_`, `DIRECCION_`, `NRO_DOCUMENTO_`, `FECHA_NACIMIENTO_`). Ejecutar
      `compilar_y_previsualizar` y, con lectura fresca de `form.html`, confirmar que los cuatro
      `ID` puntuales tienen la clase `bg-transparent` agregada.
      Confirmado: los 4 quedaron con `class="form-control-static form-control-plaintext
      bg-transparent" readonly`. **Insuficiente**: el desarrollador confirmó que una regla
      existente con `!important` (que no hay que tocar) sigue pisando el fondo — ver 2.6.
- [x] 2.6 `bg-transparent` no alcanzó (regla existente con `!important` de mayor especificidad
      efectiva). Se agregó, dentro del `<style>` ya existente del control HTMLBOX
      `CONTROL_FORM_10001871` (modal "Foto de Perfil", siempre presente en el DOM en ambas ramas),
      una regla por selector de ID + `!important`:
      `#NOMBRE_, #DIRECCION_, #NRO_DOCUMENTO_, #FECHA_NACIMIENTO_ { background-color: transparent
      !important; }`. Se probó primero una propiedad `ESTILO` en `modificar_control` (no existe en
      el esquema de este control — no se persistió en `form.json`, sin efecto) antes de optar por
      el HTMLBOX, a pedido explícito del desarrollador. `compilar_y_previsualizar` y lectura fresca
      de `form.html`: confirmado que el `<style>` quedó agregado dentro del HTMLBOX.

## 3. Repita Mail como espejo automático de Mail

- [x] 3.1 En `CargarDatos()` (`eventos/1000110197-FORM_SCRIPTS.js`), agregar
      `$("#EMAILREPITE_").val(data[0].EMAIL);` inmediatamente después de la línea que carga
      `$("#EMAIL_").val(data[0].EMAIL);` — verificar abriendo el formulario compilado con un
      cliente que ya tenga mail cargado y confirmando que Repita Mail no queda vacío.
      Código agregado; verificación visual pendiente en 5.3.
- [x] 3.2 En `eventos/1000110197-10001706-EMAIL_BLUR.js`, agregar
      `$("#EMAILREPITE_").val(email);` (reutilizando la variable `email` que el handler ya lee de
      `$(this).val()`), después de la validación de formato existente — verificar editando Mail en
      el formulario compilado, saliendo del campo (blur) y confirmando que Repita Mail se actualiza
      al mismo valor.
      Código agregado; verificación visual pendiente en 5.3.
- [x] 3.3 Confirmar que Repita Mail sigue siendo editable manualmente por el usuario (no se le
      agrega ningún `disabled`) y que la validación `EMAIL === EMAILREPITE` en `validar()` sigue
      intacta, sin cambios de código en esa función — verificar leyendo `validar()` tras los
      cambios de 3.1/3.2 y confirmando que no fue tocada.
      Confirmado: `EMAILREPITE_` no recibió ningún `disabled`/`readonly` (sigue siendo
      `COD_TIPO_CONTROL` INPUT TEXT sin cambios) y `validar()` no fue tocada.

## Testing automatizado (Playwright)

- [x] 4.1 **No hace falta** — decisión explícita del desarrollador: el testing de este change se
      hace manual en el entorno de la empresa, no con Playwright. Se había escrito un primer
      intento de `playwright/specs/actualizardatos.spec.js`, pero `abm/actualizardatos` usa sesión
      de paciente (`Session('Asegurado')`/`_usuario.ALIAS`, no login admin) — el login de
      `abrirFormulario` (`credenciales.default`/`porFormulario`, sin entrada para este formulario
      en `playwright/local/DESARROLLO.json`) no llega a una sesión con datos de cliente reales, los
      5 tests fallaron por `element(s) not found` (el formulario no pintó los controles esperados
      con esa sesión) — mismo tipo de limitación ya documentada en el change archivado
      `2026-09-09-dm-ingreso-reclamo-cards-margen-icono`. Se eliminó el spec sin terminar en vez de
      dejarlo fallando en el repo.

## Verificación manual

- [x] 5.1 Espaciado del panel: confirmar visualmente con el desarrollador (captura o descripción
      explícita) que los controles ya no se ven pegados entre sí ni contra el borde del panel.
      Confirmado por el desarrollador: "quedo perfecto los ajustes".
- [x] 5.2 Campos no editables: confirmar visualmente que Nombre, Dirección, Nro. Documento y Fecha
      de Nacimiento se muestran como texto (no como input), con fondo transparente, y siguen
      mostrando el dato correcto del cliente logueado.
      Confirmado por el desarrollador: "ya quedo correcto visualmente".
- [x] 5.3 Repita Mail: confirmar con el desarrollador, probando con un cliente real, que Repita
      Mail se completa solo al abrir el formulario y se actualiza al editar Mail, y que el guardado
      sigue funcionando con ambos campos coincidiendo.
      Confirmado por el desarrollador: "quedo perfecto los ajustes".
