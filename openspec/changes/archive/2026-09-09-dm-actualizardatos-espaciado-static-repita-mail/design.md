## Context

Ver `proposal.md` (Why) para la motivación de los tres problemas. Contexto técnico relevante para
las decisiones de abajo:

- `abm/actualizardatos` conmuta dos UIs paralelas según `existePrecompilador("PRJ_PROMED")`
  (`InicioFormulario()` en `eventos/1000110197-FORM_SCRIPTS.js`). Este change toca únicamente la
  rama SIN `PRJ_PROMED`, que es la que usa el panel low-code real `CONTROL_FORM_10001708` — la rama
  con `PRJ_PROMED` usa un HTMLBOX separado y no forma parte de este pedido.
- El panel `CONTROL_FORM_10001708` se renderiza hoy como `class="CONTROL_CONTAINER row "` (bare
  row, sin gutter), anidado dentro de un `col-md-12` sin `.container`/`.container-fluid` propio.
  Mismo patrón raíz que el change ya archivado `2026-09-09-dm-ingreso-reclamo-cards-margen-icono`
  (capability `ingreso_reclamo/espaciado-tarjetas-categorias`), que lo resolvió agregando
  `g-3 px-3 pt-3` a la clase del contenedor.
- El catálogo real de tipos de control (`TIPOS_CONTROLES`) confirma `COD_TIPO_CONTROL = 6` como
  STATIC.

## Goals / Non-Goals

**Goals:**
- Resolver los tres problemas sin tocar la rama `PRJ_PROMED` ni el HTMLBOX decorativo asociado.
- Reutilizar el mecanismo de espaciado ya validado en `ingreso_reclamo` en vez de inventar uno
  nuevo.
- Mantener la validación de coincidencia de mails vigente, aunque el mirror la vuelva
  prácticamente siempre verdadera.

**Non-Goals:**
- No se toca la UI de la rama `PRJ_PROMED` (HTMLBOX `#112081381`) ni sus inputs sin guión bajo
  (`NOMBRE`, `EMAIL`, `EMAILREPITE`, etc.) — quedan fuera de alcance, no fueron mencionados por el
  desarrollador.
- No se limpia el typo sin relación `$("EMAIL")`/`$("EMAILREPITE")`/`$("NRO_DOCUMENTO")` (sin `#`)
  en `obtenervalores()` — detectado en la exploración, pero fuera de alcance de este change.
- No se quita ni se relaja la validación `EMAIL === EMAILREPITE` en `validar()`.

## Decisions

### 1. Espaciado vía `CLASE` del control DIV, no HTML a mano

Se cambia la propiedad `CLASE` de `CONTROL_FORM_10001708` a `"g-3 px-3 pt-3"` con
`modificar_control`, sin tocar su `RESPONSIVE` (`col-md-12`, sin cambios). El control se renderiza
como `class="CONTROL_CONTAINER row g-3 px-3 pt-3"`: `g-3` da gutter entre columnas hijas y
`px-3 pt-3` da padding propio del `.row` (no cancelado por el margen negativo del gutter, porque
son cajas distintas del mismo elemento) para que los controles de los costados no queden pegados
al borde del panel.

**Por qué el mismo valor que `ingreso_reclamo`**: es la misma causa raíz (bare `.row` sin gutter,
sin `.container` propio) verificada línea por línea contra `form.json`/`form.html` de este
formulario — no hay evidencia de que la plantilla base (`COD_PLANTILLA_JK3: 1117446`) se comporte
distinto acá. Si tras compilar y revisar visualmente el desarrollador ve que el espaciado no
alcanza o es excesivo, se ajusta el sufijo (`g-2`/`g-4`, `px-2`/`px-4`) sin volver a tocar nada más.

**Alternativa descartada**: agregar `margin`/`padding` inline a cada control hijo. Se descarta
porque viola la regla del repo de resolver espaciado con clases Bootstrap y no con estilos en
línea (`CLAUDE.md` > Layout), y porque sumar margen a un `col-md-X` que ya ocupa un ancho fijo
puede romper la cuenta de columnas por fila (mismo riesgo documentado en el change de
`ingreso_reclamo`).

### 2. Conversión a STATIC vía `modificar_control`, limpieza del `.prop("disabled", true)` obsoleto

Se cambia `COD_TIPO_CONTROL` de `NOMBRE_` (10001695), `DIRECCION_` (10001700), `NRO_DOCUMENTO_`
(10001705) y `FECHA_NACIMIENTO_` (10001696) de su tipo actual (1 = INPUT TEXT los primeros tres,
27 = INPUT DATE2 el último) a 6 (STATIC), vía `modificar_control`. Como consecuencia, las 4 líneas
`$("#<ID>").prop("disabled", true);` en `InicioFormulario()` quedan sin sentido (un STATIC no es
un `<input>` deshabilitable) y se eliminan del `.js`, comentadas con fecha y autor en vez de
borradas sin rastro (convención del repo para no perder historial de decisiones).

**Cómo `CargarDatos()` les asigna el valor una vez STATIC — verificación en apply, no supuesto
aquí**: no hay evidencia en este repo (ni documentación de convenciones, ni otro formulario
accesible en este VFS) de si un control STATIC sigue respondiendo a jQuery `.val()` igual que un
INPUT deshabilitado, o si requiere `.text()`/`.html()` u otro selector. Es un detalle de
implementación que no cambia el comportamiento observable (el campo debe mostrar el valor cargado,
sea cual sea el método) — se resuelve en la tarea de apply compilando primero los 4 controles,
leyendo el `form.html` recién compilado para ver cómo se renderiza un STATIC (`<span>`, `<div>`,
etc.) y ajustando `CargarDatos()` al método jQuery que corresponda antes de dar la tarea por
cerrada.

**Alternativa descartada**: dejarlos como INPUT TEXT/DATE2 deshabilitados (comportamiento actual).
Se descarta porque es exactamente el problema reportado — un input deshabilitado se sigue viendo
como un campo de formulario editable (borde, fondo, cursor de texto), generando confusión, mientras
que STATIC comunica visualmente "esto es solo lectura" sin ambigüedad.

### 3. Sincronización Mail → Repita Mail reutilizando el evento `EMAIL_BLUR` existente

Se agrega la réplica de valor en dos puntos, sin crear ningún evento nuevo:
- `CargarDatos()`: inmediatamente después de `$("#EMAIL_").val(data[0].EMAIL);`, agregar
  `$("#EMAILREPITE_").val(data[0].EMAIL);` — cubre la carga inicial.
- `eventos/1000110197-10001706-EMAIL_BLUR.js`: agregar `$("#EMAILREPITE_").val(email);` (usando la
  misma variable `email` que ya lee `$(this).val()` al inicio del handler) — cubre cualquier
  edición posterior del usuario.

**Por qué BLUR y no un evento en tiempo real (KEYUP/INPUT)**: el requisito de negocio es que
Repita Mail nunca quede desincronizado de Mail al momento de guardar, no que se actualice letra
por letra mientras el usuario tipea. `BLUR` ya dispara en dos casos que cubren ese requisito: (a)
cuando el usuario sale del campo Mail por cualquier medio (tab, click en otro control), y (b)
cuando hace click directo en "Guardar" con el foco todavía en Mail — un click en otro elemento
dispara `blur` en el input con foco antes de que se ejecute el handler del click, así que
`EMAILREPITE_` ya está sincronizado antes de que `validar()` compare ambos valores. Además, `BLUR`
es el evento que este control ya tiene declarado (`EMAIL_BLUR`, hoy solo valida formato) — no hace
falta declarar `crear_evento_control` para un evento nuevo, alcanza con editar el `.js` existente.

**Alternativa descartada**: evento `KEYUP`/`input` en tiempo real sobre `EMAIL_`. Se descarta
porque exige declarar un evento nuevo con `crear_evento_control` (el catálogo de eventos de este
control hoy solo tiene BLUR) para un beneficio que el negocio no pidió (mirror letra por letra) —
BLUR ya satisface el requisito real (Repita Mail sincronizado antes de guardar) con un cambio
mínimo sobre infraestructura existente.

**Repita Mail sigue editable** (decisión confirmada explícitamente con el desarrollador): no se
deshabilita, aunque cualquier valor que el usuario tipee ahí se sobreescriba en el siguiente blur
de Mail. No se le agrega ninguna advertencia visual — no fue pedido y agregarlo sería expandir
alcance sin pedido explícito.

### 4. Fondo transparente de los STATIC — `CLASE: "bg-transparent"` no alcanzó, resuelto con CSS scoped en un HTMLBOX existente

**Intento 1 (descartado en la práctica)**: agregar la clase utilitaria de Bootstrap
`bg-transparent` (vía `modificar_control`) a los 4 controles de la Decisión 2. Se aplicó y se
verificó que la clase quedaba en el HTML (`class="form-control-static form-control-plaintext
bg-transparent" readonly`), pero el desarrollador confirmó en el entorno real que el fondo seguía
sin verse transparente: hay una regla existente con `!important` en la plantilla que sigue
ganando — y que el desarrollador pidió explícitamente no tocar (es intencional para otro caso).

**Intento 2 (descartado, no existe)**: una propiedad `ESTILO` en `modificar_control` para inyectar
`style` inline con su propio `!important` (que sí suele ganarle a un `!important` de hoja de
estilos). No existe en el esquema de este control — `modificar_control` la aceptó sin error pero
`form.json` nunca la persistió, y no tuvo ningún efecto en el `form.html` compilado.

**Resuelto (Decisión final)**: agregar, dentro del `<style>` ya existente del control HTMLBOX
`CONTROL_FORM_10001871` (el modal "Foto de Perfil", presente en el DOM en ambas ramas — no depende
de `existePrecompilador("PRJ_PROMED")`), una regla con selector por ID + `!important`:
```css
#NOMBRE_, #DIRECCION_, #NRO_DOCUMENTO_, #FECHA_NACIMIENTO_ {
    background-color: transparent !important;
}
```
Un selector por ID tiene más especificidad que casi cualquier selector de clase/atributo, así que
gana incluso contra otra regla `!important` de menor especificidad, sin tocar ni la regla existente
ni el control HTMLBOX de la rama `PRJ_PROMED` (`CONTROL_FORM_112081381`, descartado como candidato
por mezclar el fix con contenido de una rama fuera de alcance — ver Non-Goals).

**Por qué HTMLBOX y no CSSBOX (tipo 31, también disponible en el catálogo)**: a pedido explícito
del desarrollador, que ya conocía que agregarlo a un HTMLBOX existente funciona en esta plataforma;
no se evaluó CSSBOX como control nuevo separado.

## Risks / Trade-offs

- [Un STATIC podría no soportar `.val()` de la misma forma que un INPUT, rompiendo `CargarDatos()`
  para los 4 campos convertidos] → Mitigación: verificar el método correcto contra el `form.html`
  recién compilado antes de cerrar la tarea (ver Decisión 2); no es un supuesto sin verificar en el
  código final.
- [El gutter `g-3 px-3 pt-3` podría verse distinto al espaciado que el desarrollador visualiza
  mentalmente] → Mitigación: son clases estándar de Bootstrap, ajustables después cambiando solo el
  sufijo numérico, sin tocar más código (mismo mecanismo ya usado en `ingreso_reclamo`).
- [Reutilizar `EMAIL_BLUR` para dos responsabilidades (validar formato + sincronizar Repita Mail)
  mezcla dos preocupaciones en el mismo handler] → Mitigación: ambas ya operan sobre el mismo valor
  (`email = $(this).val()`) en el mismo momento del ciclo de vida; no se declara un evento nuevo
  solo para separarlas, consistente con "eventos solo llaman funciones, sin lógica extensa inline"
  si en el futuro se quiere extraer a una función nombrada.
- [La validación `EMAIL === EMAILREPITE` en `validar()` prácticamente nunca va a fallar, quedando
  como código sin efecto real] → Aceptado explícitamente por el desarrollador — no es un riesgo a
  mitigar, es la consecuencia esperada de la decisión de producto (mirror permanente).
- [`bg-transparent` podría no alcanzar a pisar el fondo si la plantilla lo aplica con una regla más
  específica que la de Bootstrap, o sin `!important`] → Mitigación: verificar visualmente contra el
  `form.html` recién compilado (Decisión 4); si no alcanza, es un ajuste puntual de CSS a resolver
  con el desarrollador, no cambia el resto del change.

## Migration Plan

1. `modificar_control` sobre `CONTROL_FORM_10001708` (`CLASE: "g-3 px-3 pt-3"`).
2. `modificar_control` sobre `NOMBRE_`, `DIRECCION_`, `NRO_DOCUMENTO_`, `FECHA_NACIMIENTO_`
   (`COD_TIPO_CONTROL: 6`).
3. `compilar_y_previsualizar` y lectura fresca de `form.html` (buscar cada `ID` puntual) para
   confirmar clase del panel y tipo de control renderizado de los 4 STATIC.
4. Editar `eventos/1000110197-FORM_SCRIPTS.js`: quitar (comentando con fecha/autor) las 4 líneas
   `.prop("disabled", true)`; ajustar `CargarDatos()` para los 4 STATIC según lo verificado en el
   paso 3; agregar la línea de Repita Mail en `CargarDatos()`.
5. Editar `eventos/1000110197-10001706-EMAIL_BLUR.js` para agregar la réplica hacia
   `EMAILREPITE_`.
6. `modificar_control` sobre los mismos 4 controles STATIC para agregar `CLASE:
   "bg-transparent"`, `compilar_y_previsualizar` y lectura fresca de `form.html` para confirmar la
   clase agregada.
7. Verificación manual en el formulario: espaciado, los 4 campos no editables muestran su valor con
   fondo transparente, Repita Mail se completa solo al cargar y al editar Mail, y el guardado
   sigue funcionando.
8. Rollback: los `modificar_control` se revierten con la propiedad anterior (`CLASE` vacía,
   `COD_TIPO_CONTROL` original) vía otro `modificar_control`; los cambios de `.js` se revierten
   deshaciendo el commit correspondiente.
