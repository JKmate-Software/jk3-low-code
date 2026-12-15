## 1. Cambio de títulos

- [x] 1.1 Verificar con un grep sobre `eventos/` y `FORM_SCRIPTS.js` del formulario que ningún código
      dependa del texto "Encabezado" o "Articulo" de estos controles (si aparece, reportarlo antes de
      seguir).
- [x] 1.2 `modificar_control` sobre `PANEL_ENCABEZADO` (11258290): `TITULO` = "Datos del servicio".
- [x] 1.3 `modificar_control` sobre `MODAL_INDUM_ARTICULO` (11258318): `TITULO` = "Indumentaria".
- [x] 1.4 (agregado a pedido del desarrollador durante apply) En `eventos/1125813958-FORM_SCRIPTS.js`,
      `agregarIndumentariaDesdeModal()`: mensaje de validación `BSAlert("Elegi un articulo de
      indumentaria.")` -> `BSAlert("Elegi una indumentaria.")`, para alinearlo con la etiqueta nueva.
      Edición directa del evento existente; releído en frío (13 funciones intactas).

## 2. Compilación y verificación

- [x] 2.1 `compilar_y_previsualizar` del formulario (codProceso 1125813958) y esperar
      `exitoso: true`.
- [x] 2.2 Releer en frío `form.json`/`form.html` buscando los `ID` `PANEL_ENCABEZADO` y
      `MODAL_INDUM_ARTICULO`: confirmar los títulos nuevos y que `ID`, `RESPONSIVE`, padre y eventos
      (`MODAL_INDUM_ARTICULO_CLICKBUSCAR`/`CLICKLIMPIAR`) siguen iguales.

## 3. Testing

- [ ] 3.1 Testing automatizado (Playwright): el formulario ya está en `playwright/formularios.json`,
      lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`); sin spec nuevo. Correr
      `npm test -- -g "observacionesRetiroExtinto"` (con `--project=PLENITEST` si corresponde)
      desde la carpeta real, no desde `Z:`. La falla preexistente "google is not defined" de la
      plantilla no es regresión.
      Pendiente: este checkout no tiene `node_modules` (no se puede instalar vía `Z:`) y no se
      conoce la carpeta real; queda para correr desde ahí. La prueba de 3.2 tampoco vio errores de
      consola salvo "google is not defined" (preexistente).
- [x] 3.2 (hecho con un script `playwright-core` + Chrome local fuera del repo, Claude in Chrome no
      estaba conectado; PLENITEST, http://telemedicina.jakemate.net:15200, 2026-11-19) Resultado:
      `#PANEL_ENCABEZADO-TITLE` = "Datos del servicio"; label de `MODAL_INDUM_ARTICULO` =
      "Indumentaria"; "Agregar" sin elegir nada muestra "Elegi una indumentaria."; la lupa abre el
      "Buscador de registros" con el catálogo de indumentaria. Capturas revisadas.
      Texto original de la task: Testing con Claude in Chrome: abrir el formulario, confirmar el título "Datos del servicio"
      del primer panel, abrir "Agregar indumentaria", confirmar la etiqueta "Indumentaria" y que la
      búsqueda abre `BrowserIndumentariaFormIndumentaria`.
