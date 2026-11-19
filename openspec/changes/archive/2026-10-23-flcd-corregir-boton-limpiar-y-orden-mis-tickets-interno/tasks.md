## 1. Reubicar controles (estructura)

- [x] 1.1 `mover_control` sobre `CONTROL_FORM_1704278` ("Ordenar por"): nuevo padre `CONTROL_FORM_17042222`
      (sale de `panel-mas-filtros`/170772604), ORDEN antes de `btn-mas-filtros`/`BTN_LIMPIAR`, mismo
      `RESPONSIVE: "col-12 col-md-3 col-xl-2"` (ver design.md - Decisions).
- [x] 1.2 `mover_control` sobre `BTN_LIMPIAR` (17042224): nuevo padre `CONTROL_FORM_17042222` (sale de
      `CONTROL_FORM_17042223`), ORDEN inmediatamente adyacente a `btn-mas-filtros`, mismo
      `RESPONSIVE: "col-auto align-self-center"`.
- [x] 1.3 `compilar_y_previsualizar` del formulario `170421179-misTicketsInterno` y confirmar
      `exitoso: true`.
- [x] 1.4 Verificación en frío de `form.json`: `CONTROL_FORM_1704278` y `BTN_LIMPIAR` aparecen con
      `COD_PROCESO_SIST_CONTROL_PADRE` = `17042222`.
- [x] 1.5 Verificación en frío de `form.html`: "Ordenar por" se renderiza fuera del bloque con clase
      `collapse` (visible sin desplegar "Más filtros"); "Limpiar" se renderiza al lado o inmediatamente
      debajo de "Más filtros".

## 2. Corregir reset de "Ordenar por" en Limpiar

- [x] 2.1 Editar `eventos/170421179-17042224-BTN_LIMPIAR_CLICK.js`: cambiar
      `$('#CONTROL_FORM_1704278').val('5')` por `$('#CONTROL_FORM_1704278').val('6')` y reemplazar el
      comentario "Orden por defecto en Abiertos (design.md - Decisions)" por uno que referencie el
      default vigente (última actualización más reciente, value 6).

## 3. Label de "Más filtros" según estado abierto/cerrado

- [x] 3.1 Editar `eventos/170421179-FORM_SCRIPTS.js`, función `actualizarBotonMasFiltros()`: agregar
      la base del texto según `$('#panel-mas-filtros').hasClass('show')` ("Ocultar filtros" si está
      abierto, "Más filtros" si está cerrado), conservando el sufijo `(N)` cuando
      `obtenerCantidadFiltrosOcultosActivos()` sea mayor a 0 (ver design.md - Decisions para las 4
      combinaciones exactas).
- [x] 3.2 En el mismo archivo, agregar un listener `shown.bs.collapse`/`hidden.bs.collapse` sobre
      `#panel-mas-filtros` que llame a `actualizarBotonMasFiltros()`, cerca del handler de click
      existente de `#btn-mas-filtros` (línea ~579-581).

## 4. Compilación final y verificación

- [x] 4.1 `compilar_y_previsualizar` del formulario `170421179-misTicketsInterno` tras los cambios de
      las secciones 2 y 3 (los eventos ya existentes no requieren esta tool para persistirse, pero sí
      para refrescar `form.html` si se verificó algo de la sección 1 en el medio).

## 5. Testing

- [x] 5.1 Verificación manual del desarrollador (FLEHMANN) contra `abm/misTicketsInterno`: confirmó que
      quedó bien (sin acceso del agente a la URL de la instancia para probarlo con Claude in Chrome).
- [~] 5.2 Testing automatizado (Playwright): `abm/misTicketsInterno` ya está cubierto por el smoke
      genérico de `playwright/specs/_smoke.spec.js` vía `playwright/formularios.json` (confirma que el
      formulario abre y sus controles responden) -- no se necesita un spec puntual nuevo, ya que este
      change no agrega un paso previo (solapa, modal) que el smoke genérico no pueda inferir. Correr
      con `npm test -- -g "misTicketsInterno"`. NO ejecutado en esta sesión: no hay ningún
      `playwright/local/<Entorno>.json` configurado en esta máquina. Omitido a pedido del desarrollador
      (FLEHMANN, 2026-10-23), que ya validó manualmente (5.1).
