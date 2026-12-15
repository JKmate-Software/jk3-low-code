## 1. Base de datos

- [x] 1.1 Escribir el script de creación de la tabla `ETIQUETAS_PERSONALES` (columnas
  `COD_ETIQUETAS_PERSONALES`, `COD_USUARIO`, `NOMBRE`, `COLOR`, `FECHA_ALTA`), su generador
  `GEN_ETIQUETAS_PERSONALES` y constraints `PK_ETIQUETAS_PERSONALES`/
  `FK_ETIQUETAS_PERSONALES_USUARIOS`, en
  `db-scripts/misTareas/pendientes/crear-etiquetas-personales.sql` (nunca ejecutar DDL directo) y
  verificar que el archivo quede en `pendientes/` a la espera de confirmación del desarrollador.
- [x] 1.2 Escribir en el mismo script (o uno adicional en `pendientes/`) los 3 stored procedures
  `PROC_LIST_ETIQUETAS_PERSONALES`, `PROC_INS_ETIQUETA_PERSONAL`, `PROC_DEL_ETIQUETA_PERSONAL`
  siguiendo el contrato `RESULTADO`/`MENSAJE_ERROR` de `firebird-conventions`, y verificar que
  `PROC_DEL_ETIQUETA_PERSONAL` valide que `P_COD_ETIQUETAS_PERSONALES` pertenezca a `P_COD_USUARIO`
  antes de eliminar (devolviendo `RESULTADO = 0` si no es el dueño).
- [x] 1.3 Mostrarle el script completo al desarrollador y esperar confirmación explícita antes de
  aplicarlo; una vez confirmado y aplicado (por el agente vía `query_database` o manualmente por el
  desarrollador), mover el archivo a `db-scripts/misTareas/aplicados/<AAAAMMDD>-crear-etiquetas-personales.sql`.

## 2. Webservices

- [x] 2.1 Dar de alta los 3 webservices con `crear_webservice_desde_procedure` (uno por SP:
  `PROC_LIST_ETIQUETAS_PERSONALES`, `PROC_INS_ETIQUETA_PERSONAL`, `PROC_DEL_ETIQUETA_PERSONAL`),
  linkeados al formulario `170421183-misTareas` en la misma llamada, y verificar con
  `listar_webservices_del_formulario` que los 3 aparecen linkeados.
- [x] 2.2 Declarar los 3 webservices nuevos en
  `JK3-ADA/Forms/170421183-misTareas/dependencias/dependencias.json` y verificar que el archivo
  quedó actualizado con los 3 nombres y rutas `.md`.

## 3. Controles del formulario

- [x] 3.1 Crear el botón "Etiquetas" en la barra superior con `crear_control`, en el mismo
  contenedor que los botones de filtros/refrescar, y verificar su `ID` y propiedades en una lectura
  fresca de `form.json` tras compilar.
- [x] 3.2 Crear el modal "Etiquetas" con `crear_control` (contenedor modal + título + texto muted +
  input de nombre con asterisco rojo + fila de 7 controles de color + botón "Crear etiqueta" +
  contenedor de listado de badges), aplicando anchos vía `RESPONSIVE` (clases Bootstrap, sin estilos
  en línea), y verificar en `form.html` que cada control renderiza el tag esperado. **Ajustes
  pedidos por el desarrollador durante la sesión**:
  - El selector de color pasó de 7 a 8 círculos (se agregó uno "sin color" con ✕, preseleccionado
    por defecto, y se sacó el texto "(opcional)" del label); el `HTMLBOX` del selector usa
    `col-auto` (no `col-md-12`) y `BTN_CREAR_ETIQUETA` usa `col-auto ms-auto my-auto` (no
    `col-auto mt-2`).
  - El modal pasó a clase `modal-md`. El subtítulo ("Creá etiquetas personales...") se sacó por
    completo a pedido del desarrollador (se probaron dos variantes -- reubicarlo vía CSS/JS en
    `.modal-header`, que rompía su layout por defecto, y luego replicar el patrón de
    `#modal-detalle-tarea` con `<strong>` + texto corto -- ninguna de las dos convenció): se eliminó
    el control `HTML_ETIQUETAS_SUBTITULO` y el título del modal quedó el default sin tocar
    (`TITULO: "Etiquetas"`, sin ningún JS que reescriba `.modal-title`).
- [x] 3.3 Compilar con `compilar_y_previsualizar`, esperar `exitoso: true`, y revisar con una lectura
  fresca de `form.json`/`form.html` que el botón y el modal aparecen correctamente antes de continuar
  con los eventos.

## 4. Eventos del formulario

- [x] 4.1 Crear el evento de click del botón "Etiquetas" con `crear_evento_control` (abre el modal e
  invoca el webservice de listado vía `WebserviceJKMT.Ejecutar()`, filtrado por el `COD_USUARIO` de
  sesión) y verificar que al abrir el modal se listan las etiquetas propias.
- [x] 4.2 **Desviación técnica respecto al texto original**: `HTMLBOX` (`COD_TIPO_CONTROL` 29, tipo
  usado para los círculos de color) no figura en `relaciones_controles` de `esquema-eventos.json` --
  no admite ningún evento propio del VFS, así que `crear_evento_control` no es aplicable a cada
  círculo individual (son markup HTML dentro de un único control, no controles JK3 propios). Se
  implementó como un binding delegado de jQuery (`$(document).on('click', '#SELECTOR_COLOR_ETIQUETA
  .circulo-color-etiqueta', ...)`) agregado directo en `170421183-FORM_SCRIPTS.js`, que marca el
  círculo seleccionado con un check y desmarca los demás, sin llamar a ningún webservice.
- [x] 4.3 Crear el evento de click de "Crear etiqueta" con `crear_evento_control` (valida que el
  nombre no esté vacío mostrando `BSNotify` y cancelando la llamada si falta; si es válido, invoca el
  webservice de alta con nombre + color opcional, y al responder agrega la etiqueta al listado sin
  recargar) y verificar ambos casos (con y sin nombre).
- [x] 4.4 Misma desviación técnica que 4.2 (el botón "x" también es markup dentro del `HTMLBOX` del
  listado, no un control JK3 propio): implementado como binding delegado
  (`$(document).on('click', '#CONTENEDOR_ETIQUETAS .btn-eliminar-etiqueta', ...)`) en
  `170421183-FORM_SCRIPTS.js`, que invoca el webservice de baja para esa etiqueta puntual y, al
  responder con éxito, la quita del listado sin recargar.
- [x] 4.5 Compilar con `compilar_y_previsualizar`, esperar `exitoso: true`, y revisar con una lectura
  fresca de `form.html` que los 4 eventos quedaron asociados a los controles correctos.

## 5. Plantilla "Portal de Tickets"

- [x] 5.1 Confirmar con el desarrollador si `.texto-critica` debe unificarse con la clase
  `.text-critica` ya existente en `plantilla.css` o si conviven ambos prefijos (ver design.md -
  Risks / Open Questions), antes de agregar la clase para "critica". **Resuelto**: unificar bajo
  `.text-<color>`, usando el valor de la propiedad `color` (texto) de cada badge, no su `background`
  (corrige el requirement de `spec.md`, ver design.md actualizado).
- [x] 5.2 Agregar/corregir las 7 clases `.text-<color>` (`.text-critica`, `.text-ambar`, `.text-azul`,
  `.text-amarillo`, `.text-rojo`, `.text-verde`, `.text-morado`) en `plantilla.css`, cada una con
  el mismo valor hex que la propiedad `color` de su `.badge-<color>` correspondiente (se corrigieron
  `.text-critica`/`.text-morado`/`.text-ambar`, que ya existían con otro valor), y se verificó
  comparando cada par de valores en el archivo.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Agregar casos en `playwright/specs/misTareas.spec.js` (crear el archivo si no existe)
  cubriendo: el botón "Etiquetas" abre el modal; crear una etiqueta sin nombre dispara la validación
  y no persiste; crear una etiqueta con nombre y color la agrega al listado con la clase `badge-*`
  correcta; eliminar una etiqueta la quita del listado; dos usuarios distintos no ven las etiquetas
  del otro. El archivo ya existía (4 casos nuevos + 1 de aislamiento por usuario agregados en
  `test.describe('etiquetas personales por usuario (ba-mistareas-etiquetas-personales)')`, al final
  del archivo). El caso de aislamiento verifica, a nivel E2E/UI, que dos sesiones reales distintas
  (`abrirMisTareas`/`abrirMisTareasComoAdmin`) envían cada una su propio `P_COD_USUARIO` a
  `PROC_LIST_ETIQUETAS_PERSONALES` (que sean valores distintos entre sí) -- que el SP filtre
  correctamente por ese valor es responsabilidad del SP, no de un E2E de UI.
- [x] 6.2 Correr la suite de Playwright para `misTareas` y verificar que los casos nuevos pasan
  (solo tras confirmación del desarrollador antes de ejecutar la suite completa). Corrido acotado
  con `--grep "ba-mistareas-etiquetas-personales"` (a pedido del desarrollador, no la suite completa
  del spec): los 5 casos nuevos pasan (1.1m).

## 7. Verificación manual

- [x] 7.1 Con el desarrollador, confirmar visualmente (captura o descripción explícita) que los 7
  círculos de color del selector coinciden visualmente con los colores de los `badge-*` existentes
  en el resto del formulario. Confirmado explícitamente por el desarrollador: "ya hice toda la
  verificación manual".
