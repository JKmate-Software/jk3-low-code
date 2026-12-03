# Design

## Context

`abm/turnos_inicio` (100385071, plantilla `COD_PLANTILLA_JK3` 10008) tiene esta estructura de nivel raíz:

| Orden | Control | Tipo | RESPONSIVE | Contenido |
|---|---|---|---|---|
| 0 | `CONTROL_FORM_100381983` | HTMLBOX | col-md-12 | `<style>` con todo el CSS del formulario, logo (90px) y `<script>` de qz-tray / jsrsasign (CDN) |
| 1 | `CONTROL_FORM_100382777` | DIV | col-md-7 | HTMLBOX `CONTROL_FORM_100382776` con `<img fondoTurnos.jpg style="width:100%">` |
| 3 | `CONTROL_FORM_100382778` | DIV | col-md-5 | 3 BUTTON clase `btn-turno`: 100381984, 100381985, 100381987 |
| 5 | `CONTROL_FORM_100381986` | DIV | col-md-3 | vacío |
| 6 | `CONTROL_FORM_100381988` | HTMLBOX | col-md-12 | scripts BrowserPrint / DevDemo |
| 9 | `MODBOT` | MODAL | col-md-12 | HTMLBOX `DIVTIPOS`, botonera dinámica `.botonm` |

El CSS actual fija `.btn-primary` / `.btn-default` en 100px de alto y 40px de letra, `.botonm` en 105px de alto, 30px de letra y 32% de ancho (3 por fila), y `.modal-dialog` en `max-width: 80%`. La regla del repo es que los anchos de columna se manejan solo con `RESPONSIVE`.

## Goals / Non-Goals

**Goals:**
- Apilar imagen y botonera en la vertical 1080x1920 sin tocar la horizontal.
- Tamaños táctiles en vertical, con todo visible sin scroll.

**Non-Goals:**
- Reorganizar el orden de los controles o crear/eliminar controles.
- Tocar eventos JS, la impresión o los scripts de CDN.

## Decisions

### 1. Apilado por ancho con `RESPONSIVE`, no por CSS
- `CONTROL_FORM_100382777`: `col-md-7` -> `col-md-12 col-xl-7`
- `CONTROL_FORM_100382778`: `col-md-5` -> `col-md-12 col-xl-5`

Por debajo de 1200px (la vertical de 1080 de ancho) cada DIV ocupa 12/12. Desde 1200px (la horizontal de 1920) vuelve a 7/5.
- **Alternativa descartada:** pisar el ancho de `.col-md-7` / `.col-md-5` dentro del `@media`, porque contradice la regla de layout solo por `RESPONSIVE` y afectaría a cualquier otro control con esas clases.
- **Alternativa descartada:** `col-md-12` fijo, porque apilaría también en horizontal (el desarrollador eligió mantener la horizontal).
- **Precondición:** la plantilla 10008 debe cargar Bootstrap 4/5 (que tiene `col-xl-*`, desde 1200px). Se verifica al aplicar en el HTML renderizado. Con Bootstrap 3 el equivalente es `col-lg-*` (también desde 1200px) y la task usa esa clase.

### 2. Tamaños en `@media (orientation: portrait)` dentro del HTMLBOX existente
Se agrega un bloque `<style>` con `@media (orientation: portrait)` al final del `TEXTO` de `CONTROL_FORM_100381983`, sin alterar el resto del contenido (estilos actuales, logo y `<script>` de CDN). La orientación (y no el ancho) es el disparador de los tamaños, como pidió el desarrollador.

Contenido orientativo (los valores finos se ajustan con la revisión visual):

```css
@media (orientation: portrait) {
  #CONTROL_FORM_100382776 img { max-height: 45vh; object-fit: contain; }
  .btn-turno { width: 100% !important; height: 160px !important; font-size: 48px !important; margin-bottom: 20px; }
  .modal-dialog { max-width: 95%; }
  .botonm { width: 48%; height: 140px; font-size: 36px !important; }
}
```

- Va con `!important` donde el CSS actual ya lo usa, para ganar la especificidad.
- El `<img>` tiene `style="width:100%"` en línea: el `max-height` con `object-fit` lo acota sin tocar ese HTMLBOX.
- **Alternativa descartada:** un HTMLBOX nuevo solo para el CSS vertical. Agrega un control más sin beneficio, y el CSS del formulario ya está centralizado en `CONTROL_FORM_100381983`.

### 3. Modificación del `TEXTO` completo
`modificar_control` reemplaza la propiedad entera. Se parte del `TEXTO` actual leído en frío de `form.json`, se le concatena el bloque nuevo y se verifica, después de compilar, que el contenido previo (los dos `<style>`, el `<img>` del logo y los dos `<script>`) siga presente byte a byte.

## Risks / Trade-offs

- [Plantilla sin `col-xl`] -> Verificar la versión de Bootstrap en el HTML renderizado antes de modificar `RESPONSIVE`; usar `col-lg-*` si es BS3.
- [Pantallas de entre 768 y 1199px en horizontal (tablets) quedan apiladas] -> Aceptado: el uso real es el kiosco vertical 1080 y la horizontal 1920.
- [Pérdida de contenido del HTMLBOX al reescribir `TEXTO`] -> Verificación en frío contra el `TEXTO` original (Decisión 3).
- [Valores de tamaño estimados sin ver la pantalla] -> Revisión visual del desarrollador y un ajuste fino si hace falta.
- [Riesgos previos, fuera de alcance] -> Clave privada de QZ Tray embebida en `FORM_SCRIPTS` y scripts desde `cdn.jsdelivr.net`: se dejan anotados en la tarea #7107 para tratarlos aparte.

## Migration Plan

Sin migración de datos. Rollback: volver `RESPONSIVE` a `col-md-7` / `col-md-5` y el `TEXTO` de `CONTROL_FORM_100381983` al original (guardado en la task 1.1), con `modificar_control` y una nueva compilación.
