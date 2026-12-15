## 1. Control nuevo: checkbox de vista reducida

- [x] 1.1 Crear el control checkbox `chk_modo_reducido` (`COD_TIPO_CONTROL` 2 - INPUT CHECK) con
  la tool MCP `crear_control`, dentro de `CONTROL_FORM_17042222`, con `ORDEN` mayor a 130
  (después de `filtro-fecha-hasta`, `17042266`), y verificar su creación releyendo el `ID` del
  control nuevo en `form.json` tras compilar.
- [x] 1.2 Crear el evento `change` del control con `crear_evento_control` (ver punto 2 para su
  lógica) y verificar que el archivo `eventos/` correspondiente al nuevo evento existe.
- [x] 1.3 Ejecutar `compilar_y_previsualizar` y, con la respuesta `exitoso: true`, releer en frío
  `form.json`/`form.html` buscando el `ID` de `chk_modo_reducido` para confirmar que quedó
  ubicado después de `filtro-fecha-hasta` dentro de `CONTROL_FORM_17042222`.

## 2. Lógica de render en modo reducido

- [x] 2.1 En `eventos/170421179-FORM_SCRIPTS.js`, declarar en `SCRIPT` una variable de módulo
  (ej. `ultimosResultadosCrudos`) que cachee la última respuesta cruda usada para armar
  `resultados`, asignándola en el punto donde hoy se arma ese array antes de
  `FuncionesGrillas.llenarGrillaConPost("GRID_MISTICKETS", ...)`, y verificar con un `console.log`
  temporal (removido antes de cerrar la tarea) que la variable se puebla en cada carga/filtro de
  la grilla.
- [x] 2.2 Extraer el armado de `resultados` a una función reutilizable que reciba el flag de modo
  reducido (leído de `chk_modo_reducido`) y aplique, solo cuando está tildado: `NRO` sin prefijo
  `#T-`; truncado con `...` por ancho máximo en `vw` + `data-bs-toggle="tooltip"`/`title` con el
  texto completo en `ASUNTO`, `CLIENTE`, `RESPONSABLE` y `AGENDA`; ocultar el ícono `icon-calendar` en
  `AGENDA`; quitar el prefijo "hace" del resultado de `tiempoTranscurrido(...)` en `ACTUALIZADO`
  (regex `/^hace\s+/i`); reemplazar "SIN ASIGNADO" por "-" en
  `RESPONSABLE`/`CLIENTE`/`AGENDA`/`TIPO_SISTEMA`/`PRIORIDAD`.
  Verificar llamando la función con el checkbox tildado y destildado y comparando el HTML
  resultante contra los escenarios de `specs/misTicketsInterno/vista-reducida-grilla/spec.md`.
- [x] 2.3 Implementar el handler del evento `change` de `chk_modo_reducido` (creado en 1.2) para
  que reconstruya `resultados` a partir de `ultimosResultadosCrudos` con la función de 2.2 y
  vuelva a llamar `FuncionesGrillas.llenarGrillaConPost("GRID_MISTICKETS", ...)`, sin reinvocar el
  webservice. Verificar togglear el checkbox dos veces seguidas sin disparar ninguna llamada de
  red nueva (revisar la pestaña Network del navegador).
- [x] 2.4 Agregar la reinicialización de tooltips Bootstrap
  (`$('[data-bs-toggle="tooltip"]').tooltip()`) inmediatamente después de cada llamada a
  `FuncionesGrillas.llenarGrillaConPost("GRID_MISTICKETS", ...)` (tanto en la carga/filtro normal
  como en el toggle de 2.3), y verificar que el tooltip aparece al hacer hover sobre una celda
  truncada después de un re-render.
- [x] 2.5 Agregar las clases/estilos CSS de truncado (`max-width: <N>vw`, `white-space: nowrap`,
  `overflow: hidden`, `text-overflow: ellipsis`) para las columnas afectadas, respetando
  `RESPONSIVE` con clases Bootstrap (no estilos en línea con anchos fijos en px), y verificar
  abriendo y cerrando el sidebar del sistema con el checkbox tildado que el truncado sigue
  aplicándose sin romper el layout (ver design.md: el límite es relativo al viewport, no se
  recalcula con el ancho real de la celda).

## 3. Independencia del mecanismo de filtros

- [x] 3.1 Revisar la función que cuenta filtros activos para `BTN_LIMPIAR` en
  `eventos/170421179-FORM_SCRIPTS.js` y confirmar (o ajustar si hiciera falta) que no incluye a
  `chk_modo_reducido` en el conteo. Verificar tildando el checkbox y comprobando que el contador de
  `BTN_LIMPIAR` no cambia.
- [x] 3.2 Revisar el evento `BTN_LIMPIAR_CLICK` y confirmar que no resetea ni lee el estado de
  `chk_modo_reducido`. Verificar tildando el checkbox, presionando `BTN_LIMPIAR` y comprobando que
  el checkbox sigue tildado y la grilla sigue en modo reducido.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar (o crear si no existe) `playwright/specs/misTicketsInterno.spec.js` con casos
  que cubran: checkbox destildado por defecto sin cambios de formato; checkbox tildado aplicando
  NRO sin prefijo, truncado + tooltip en `ASUNTO`/`CLIENTE`/`RESPONSABLE`/`AGENDA`, `AGENDA` sin
  ícono, `ACTUALIZADO` sin prefijo "hace", y "SIN ASIGNADO" mostrado como "-"; y que presionar
  `BTN_LIMPIAR` con el checkbox tildado no lo destilda ni lo cuenta en su contador.

## 5. Verificación manual

- [x] 5.1 Verificación manual del comportamiento visual del truncado + tooltip (incluida la AGENDA
  de 2 líneas sin ícono) y de que el layout no se rompe al abrir/cerrar el sidebar con el checkbox
  tildado (el truncado usa un límite en `vw` relativo al viewport, no a la celda, por lo que no se
  recalcula con el sidebar — ver design.md) (caso visual/layout no cubierto por Playwright), con
  captura o descripción explícita confirmada por el desarrollador.
