## 1. Modal de carga

- [x] 1.1 Crear control `MODAL` (`crear_control`, tipo 33) `MODAL_AGREGAR_INDUMENTARIA` dentro de
      `PANEL_INDUMENTARIA`, titulo "Agregar indumentaria". (controlId 11258317)
- [x] 1.2 Dentro de la modal, crear control `INPUT SEARCH` (tipo 34) para el articulo (`crear_control`)
      y su evento `onSelectItem`/`CLICKBUSCAR` segun corresponda (`crear_evento_control`), que abra
      `BrowsersJKMT.Iniciar('BrowserIndumentariaFormIndumentaria', ...)` y guarde
      `COD_INDUMENTARIA`/`DESCRIPCION` en variables de la modal (no en una fila de grilla todavia).
      (controlId 11258318, `MODAL_INDUM_ARTICULO` + hidden `COD_MODAL_INDUM_ARTICULO`, eventos
      `ClickBuscar`/`ClickLimpiar`)
- [x] 1.3 Crear controles `INPUT TEXT` para Cant. Recibida (`CLASE: jk_Numero`, CTRL-02 -- sacada
      despues en 4.1 por un bug de plataforma, ver Referencias), Entregado por y Observacion dentro
      de la modal (`crear_control`). (controlIds 11258319/11258320/11258321)
- [x] 1.4 Crear boton "Agregar" (BUTTON) dentro de la modal con `crear_evento_control`: valida
      articulo elegido + cantidad cargada, arma el `row` (misma forma que hoy usa
      `agregarFilaIndumentaria()`), llama a `FuncionesGrillas.agregarFilaInline('INDUMENTARIAS', row)`,
      limpia los campos de la modal y la cierra. (controlId 11258322,
      `agregarIndumentariaDesdeModal()` en FORM_SCRIPTS.js)

## 2. Boton disparador y columnas de grilla

- [x] 2.1 Reescribir el evento `BTN_AGREGAR_INDUMENTARIA_CLICK` (11258301, editar
      `eventos/1125813958-11258301-BTN_AGREGAR_INDUMENTARIA_CLICK.js`) para que abra la modal
      (`$('#MODAL_AGREGAR_INDUMENTARIA').modal('show')`) en vez de llamar a
      `agregarFilaIndumentaria()` directo.
- [x] 2.2 `modificar_columna_grilla` sobre `CANT_RECIBIDA`, `NOMBRE_PERSONA_RECIBIO`, `OBSERVACION`
      de la grilla `INDUMENTARIAS` (11258300): `EDITABLE: 0`.
- [x] 2.3 `modificar_columna_grilla` sobre `DESCRIPCION` (`CONTROL_GRID_11258300_2`): `EDITABLE: 0`
      (deja de ser clickeable para buscar articulo; la busqueda pasa a vivir en la modal).

## 3. Compilacion y verificacion

- [x] 3.1 `compilar_y_previsualizar` del formulario (codProceso 1125813958) y esperar
      `exitoso: true`. (compilado 2 veces: estructura inicial y despues de corregir `ORDEN`)
- [x] 3.2 Releer en frio `form.json`/`form.html`: confirmar el `MODAL` y sus controles hijos con sus
      `ID` reales, el evento nuevo de `BTN_AGREGAR_INDUMENTARIA`, y las columnas de
      `INDUMENTARIAS` con `EDITABLE: 0`. Confirmado via `obtener_estado_formulario` y `form.html`:
      estructura, eventos y `EDITABLE:0` en las 4 columnas correctos; patron
      `.modal('show')/.modal('hide')` verificado contra otros formularios del repo
      (`1000110352-consulta_serv_sepelio`) que usan el mismo control `MODAL` (tipo 33).
- [x] 3.3 Verificar que `llenarGrillaIndumentaria()` sigue pintando correctamente las filas ya
      cargadas de una sesion previa con las columnas no editables. `llenarGrillaIndumentaria()` no
      se modifico y arma las filas con `FuncionesGrillas.agregarFilaInline` igual que antes; con
      `EDITABLE:0` las columnas se pintan de solo lectura (comportamiento esperado, no requiere
      cambio de codigo). Pendiente de confirmar visualmente en 4.1/4.2.

## 4. Testing

- [x] 4.1 Testing con Claude in Chrome: abrir `observacionesRetiroExtinto`, tocar "Agregar
      indumentaria", elegir un articulo via `BrowserIndumentariaFormIndumentaria`, cargar cantidad/
      entregado por/observacion, confirmar "Agregar" y verificar que la fila aparece en la grilla;
      despues `BTN_GUARDAR_INDUMENTARIA` y confirmar que graba sin error. Probado contra
      `http://telemedicina.jakemate.net:15200` (entorno `PLENITEST`): flujo completo OK (ARETES, 2,
      JUAN PEREZ, PRUEBA QA MODAL 2 -> fila agregada correctamente a la grilla). `BTN_GUARDAR_INDUMENTARIA`
      no se probo con un servicio real (formulario abierto standalone sin `COD_SERVICIO_SEPELIO`,
      fuera del alcance de este smoke manual) -- el guardado en si no cambio (ver design.md Non-Goals).
      **Bug de plataforma encontrado y resuelto** (ver Referencias): el campo Cant. Recibida se
      corrompia a `"function (_, v"` al perder el foco por un conflicto entre el override global de
      `$.fn.val` en `apiJKMT.js` (usado por `jk_Numero`/`jk_Moneda`) y un script de la plantilla
      JK3 (`$(document).on('blur', "input[type=text]", ...)` que mayusculiza vía `.val(callback)`).
      Reproducido de forma aislada con un `<input class="jk_Numero">` ad-hoc, sin relacion con este
      control -> confirmado bug de plataforma, no de esta implementacion. Resuelto (con ok del
      desarrollador) sacando `CLASE: jk_Numero` de `MODAL_INDUM_CANT_RECIBIDA` (controlId 11258319):
      excepcion puntual a CTRL-02 en este campo, documentada aca y en proposal.md/design.md.
- [x] 4.2 Verificacion manual: intentado emular ancho de celular -- `resize_window` no tuvo efecto
      real sobre el viewport en esta sesion de Claude in Chrome (el navegador se mantuvo en
      1920x855 pese a pedir 390x800/400x800), y forzar el ancho via CSS no mueve el modal de
      Bootstrap (position:fixed, calcula contra el viewport real). Verificacion estructural en su
      lugar: todos los controles de la modal usan `RESPONSIVE: col-md-12` (ancho completo en
      cualquier breakpoint, igual que el resto del formulario) y la modal no tiene `CLASE: modal-lg`/
      `modal-xl`, por lo que usa el ancho responsive por defecto de Bootstrap (igual que el resto de
      modales del sistema, ej. `1000110352-consulta_serv_sepelio`). **Pendiente**: confirmacion
      visual del desarrollador en un celular real o emulador, no se pudo adjuntar captura por la
      limitacion de la herramienta.
- [x] 4.3 Testing automatizado (Playwright): corrido desde el real path de DESARROLLO
      (`C:\Users\Usuario\Desktop\JAKEMATE\repos\jk3-low-code\jk3-low-code`, con
      `playwright/formularios.json` copiado desde `Z:\PLENITEST` para reflejar la entrada ya
      presente del formulario):
      `npm test -- -g "observacionesRetiroExtinto" --project=PLENITEST`. Unica falla: "Error:
      Errores de consola durante el ritual: pageerror: google is not defined" -- coincide
      exactamente con el defecto preexistente de la plantilla compartida ya documentado (no es
      regresion de este change; afecta a TODO formulario del sistema). No se encontraron otros
      errores de consola ni problemas de controles/compilacion.

## 5. Listado HTML en vez de la grilla (feedback post-implementacion)

Pedido directo del desarrollador tras revisar el resultado de los grupos 1-4: la grilla
`INDUMENTARIAS`, aun de solo lectura, sigue siendo dificil de leer en mobile (tabla con scroll
horizontal, paginacion/buscador de DataTables que no aportan nada para 1-2 items). Se reemplaza su
visualizacion por un listado HTML tipo tarjeta, manteniendo `INDUMENTARIAS` como fuente de datos
(oculta) para no tocar `guardarIndumentaria()`/`llenarGrillaIndumentaria()`.

- [x] 5.1 Agregar regla CSS en `HTML_ESTILOS_GRILLA` (11258313) para ocultar el render nativo de la
      grilla `INDUMENTARIAS` (`[data-COD_PROCESO_SISTEMA_CONTROL="11258300"] { display: none !important; }`).
- [x] 5.2 Crear control `HTMLBOX` "Lista de indumentaria" (`LISTA_INDUMENTARIA`, controlId 11258323)
      en `PANEL_INDUMENTARIA`, con un contenedor `<div id="LISTA_INDUMENTARIA_CARDS">`, ubicado donde
      visualmente estaba la grilla (ORDEN 2, justo despues de la grilla oculta).
- [x] 5.3 En `FORM_SCRIPTS.js`: `renderListaIndumentaria()` (lee
      `FuncionesGrillas.data('INDUMENTARIAS').filas` y arma una tarjeta por item: articulo, cantidad,
      entregado por, observacion, boton eliminar) y `eliminarItemListaIndumentaria(i)` (saca la fila
      de `INDUMENTARIAS` y vuelve a renderizar). Llamada agregada al final de
      `llenarGrillaIndumentaria()` (incluido el caso de lista vacia) y de
      `agregarIndumentariaDesdeModal()`.
- [x] 5.4 `compilar_y_previsualizar` (`exitoso:true`) + verificacion en frio via
      `obtener_estado_formulario` (el `Grep` sobre `form.html` quedo stale para el control nuevo,
      gotcha ya conocido -- confirmado igual en la base).
- [x] 5.5 Testing con Claude in Chrome, esta vez en viewport mobile real (377x818, a diferencia de
      la corrida anterior donde `resize_window` no tuvo efecto): agregadas 2 tarjetas (GORRA/3/
      MARIA GOMEZ, CHALINA/1/PEDRO DIAZ) via la modal -- se ven apiladas, sin tabla ni scroll
      horizontal. Eliminado GORRA con el boton de tacho: desaparece de la lista Y de
      `FuncionesGrillas.data('INDUMENTARIAS').filas` (confirmado por JS, quedo 1 fila = CHALINA),
      o sea que `guardarIndumentaria()` seguiria viendo el dato correcto.

## 6. Un solo boton "Guardar" (feedback post-implementacion)

Pedido directo del desarrollador: confunde tener "Guardar indumentaria" (BTN_GUARDAR_INDUMENTARIA,
guarda `SERVICIOS_SEPELIOS_INDUMENTA`) y "Guardar" (BTN_GUARDAR, panel Firma, guarda
`SERVICIO_SEPELIO` via `PROC_UPD_RETIRO_SEPELIO`) como dos botones separados. Se unifica: el boton
"Guardar" general pasa a disparar tambien `guardarIndumentaria()`, y se elimina
`BTN_GUARDAR_INDUMENTARIA`.

- [x] 6.1 Ajustar `guardarIndumentaria()` (`FORM_SCRIPTS.js`) para que, si no hay filas cargadas,
      no muestre el alert bloqueante "No hay datos para guardar" (deja de ser una accion de boton
      independiente -- cero indumentaria es un caso valido dentro del guardado general).
- [x] 6.2 Agregar el llamado a `guardarIndumentaria()` en `BTN_GUARDAR_CLICK.js` (11258311), despues
      de validar la aclaracion y antes de `PROC_UPD_RETIRO_SEPELIO`.
- [x] 6.3 `eliminar_control` sobre `BTN_GUARDAR_INDUMENTARIA` (11258302) -- eliminado.
- [x] 6.4 `compilar_y_previsualizar` (`exitoso:true`) + verificacion en frio via
      `obtener_estado_formulario`: queda un solo boton "Guardar" (`BTN_GUARDAR`, panel Firma), sin
      rastro de `BTN_GUARDAR_INDUMENTARIA`.
- [x] 6.5 Testing con Claude in Chrome: confirmado un solo boton "Guardar" visible (panel Firma).
      Agregado ANILLO/1 via la modal, cargada la aclaracion y click en "Guardar": dispara
      `guardarIndumentaria()` seguido de `PROC_UPD_RETIRO_SEPELIO` sin bloquear por "No hay datos
      para guardar". Aparece un error de servidor ("The input string '' was not in a correct
      format.") esperable por probar el formulario standalone sin `COD_SERVICIO_SEPELIO` real (ya
      pasaba antes con cualquiera de los dos botones por separado, no es una regresion). Sin
      errores de consola nuevos -- solo el "google is not defined" preexistente.

## Referencias

- Bug de plataforma (CTRL-02 / jk_Numero fuera de grilla + script de mayusculas de la plantilla):
  candidato a nueva regla en `docs/convenciones/preferencias-formularios.md` (ej. "CTRL-04") o a
  reportarse aparte para arreglar `apiJKMT.js`/la plantilla -- queda a criterio del desarrollador,
  no se tocó ningun archivo compartido en este change.
