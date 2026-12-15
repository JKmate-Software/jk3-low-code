## 1. Chat unificado (eliminar panel "Comentario interno")

- [x] 1.1 En `abm/misTareas`, mover los controles `#textarea-comentario`, `#BUTTON_ADJ_ARCHIVOS` y
  `#BUTTON_ENVIAR` (hoy dentro del panel `CONTROL_FORM_17042380`) al bloque donde se renderiza
  `#contenedor-mensajes` (dentro de `CONTROL_FORM_17042384`), usando `mover_control`/
  `modificar_control` según corresponda; eliminar el card `CONTROL_FORM_17042380` como panel
  independiente con `eliminar_control` (o, si se decide reusar su contenedor, remover solo su
  header/título de "Comentario interno"). Verificar con `compilar_y_previsualizar` +
  lectura fresca de `form.html` que no queda ningún card titulado "Comentario interno" y que el
  compositor aparece junto al hilo de mensajes.
- [x] 1.2 Revisar el JS en `170421183-FORM_SCRIPTS.js` que referencia `CONTROL_FORM_17042380`/el
  layout anterior y ajustarlo al nuevo contenedor; verificar que enviar un mensaje desde el nuevo
  layout sigue llamando a `PROC_INSERT_MENSAJES_ASIGNACION` y refrescando `#contenedor-mensajes`.

## 2. Validación de envío sin texto / sin adjunto

- [x] 2.1 En el handler de `#BUTTON_ENVIAR` (evento `170421183-17042390-BUTTON_ENVIAR_CLICK.js`),
  quitar la validación que exige texto cuando hay un adjunto seleccionado; verificar manualmente
  que se puede enviar un adjunto sin escribir texto.
- [x] 2.2 Agregar validación: si no hay texto en `#textarea-comentario` NI adjunto seleccionado,
  mostrar `BSNotify()` pidiendo completar alguno de los dos y no ejecutar ningún webservice de
  inserción; verificar que al presionar enviar vacío aparece el aviso y no se crea ningún registro.

## 3. Modal de adjuntos separado (patrón `detalleTicket`)

- [x] 3.1 Revisar en `detalleTicket` el patrón del modal de adjuntos (estructura HTML, controles y
  eventos) para replicarlo en `misTareas` — usar `obtener_estado_formulario`/lectura de
  `form.html` de `detalleTicket` si está montado; si no está tomado en esta instancia, pedir al
  desarrollador el detalle del patrón antes de continuar (no inventar un diseño distinto).
- [x] 3.2 Crear el nuevo modal de adjuntos en `misTareas` con `crear_control` (contenedor modal +
  input de archivo + botón de subida + listado), reutilizando `INPUT_ADJ`/`BTN_AGREGAR_AD` o
  recreándolos dentro del nuevo modal según el patrón de `detalleTicket`.
- [x] 3.3 Cablear la apertura del nuevo modal al click de `#BUTTON_ADJ_ARCHIVOS` (evento JS
  correspondiente) y verificar con `compilar_y_previsualizar` que abre el modal en vez del flujo
  inline anterior.
- [x] 3.4 ~~Eliminar los controles del flujo de adjuntos inline que quedan obsoletos
  (`CONTROL_FORM_17042425`, `CONTROL_FORM_17042421`, grilla `CONTROL_FORM_17042422`) con
  `eliminar_control`/`eliminar_columna_grilla`; verificar con lectura fresca de `form.json` que ya
  no existen.~~ No aplicable: en 3.2 se eligió la rama de reuso (permitida explícitamente por esa
  misma task) en vez de recrear los controles — `CONTROL_FORM_17042425`/`17042421`/`17042422` no
  quedaron obsoletos, son el contenido real del nuevo modal `modal-adjuntar-archivos-tarea`.
  Confirmado con el desarrollador antes de continuar.
- [x] 3.5 Agregar el contador de adjuntos en `#BUTTON_ADJ_ARCHIVOS` del modal principal,
  actualizándolo al agregar un adjunto desde el nuevo modal (usando `GET_ARCHIVO_ASIGNACION` para
  obtener el total); verificar que el contador se actualiza sin recargar todo el modal.

## 4. Espaciado del botón "Derivar a otro desarrollador"

- [x] 4.1 Ajustar el margen/padding superior de `#CONTROL_FORM_17042393` dentro del panel
  `CONTROL_FORM_17042385` para que no choque con el borde superior del card; verificar visualmente
  con `capturar_vista_previa_formulario` tras `compilar_y_previsualizar`.

## 5. Fix nombre/alias en Planificación (BD)

- [x] 5.1 Redactar el script SQL que modifica `GET_HORARIOS_ASIGNACION` para reemplazar
  `(SELECT FIRST 1 US.ALIAS FROM USUARIOS US WHERE US.COD_DESARROLLADOR = H.COD_DESARROLLADOR)`
  por el equivalente con `COALESCE(NOMBRE, ALIAS)` y escribirlo en
  `db-scripts/misTareas/pendientes/ba-fix-nombre-alias-get-horarios-asignacion.sql` (no ejecutar
  directo contra la base).
- [x] 5.2 Mostrarle el script al desarrollador y esperar confirmación explícita antes de
  ejecutarlo; si el agente puede ejecutarlo (`query_database`), hacerlo recién tras la confirmación
  y mover el archivo a `db-scripts/misTareas/aplicados/` con prefijo `AAAAMMDD-`. Si no puede
  ejecutarlo, pedirle al desarrollador que lo corra manualmente y mover el archivo a `aplicados/`
  solo cuando confirme que lo aplicó.
- [x] 5.3 Tras aplicar el script, verificar que `#contenedor-historial` muestra el nombre (no el
  alias) para un usuario con `NOMBRE` cargado, y el alias para uno sin nombre.
- [x] 5.4 Revisar visualmente `abm/control_horarios_desarrolladores` y `abm/panel_desarrolladores`
  (consumidores detectados con `JKMT_DONDE_SE_USA`, riesgo BAJO) para confirmar que no se rompe
  nada al mostrar `COALESCE(NOMBRE, ALIAS)` en vez de solo `ALIAS`. Confirmado por el
  desarrollador: no se rompió nada.
- [x] 5.5 (no prevista originalmente) Durante 5.4 se detectó que `PROC_GET_MENSAJES_ASIGNACION` y
  `PROC_GET_TAREAS_ASOCIADAS` -- que `proposal.md` daba por correctos -- en realidad mostraban el
  login/username (`DESARROLLADORES.NOMBRE`) en vez del nombre real (`USUARIOS.NOMBRE`): tenían
  `COALESCE(NOMBRE, ALIAS)` pero sobre la tabla equivocada (`DESARROLLADORES`, donde `NOMBRE`
  guarda el username), no sobre `USUARIOS` (donde vive el nombre real), a diferencia de
  `PROC_GET_AGENDAS_TICKET_ADMIN` que sí joinea `USUARIOS` y por eso mostraba bien
  `USUARIO_AGENDA`. Confirmado con `query_database` de solo lectura antes de escribir el fix.
  Scripts en `db-scripts/misTareas/aplicados/20261030-ba-fix-nombre-real-proc-get-mensajes-
  asignacion.sql` y `20261030-ba-fix-nombre-real-proc-get-tareas-asociadas.sql` (agregan
  `LEFT JOIN USUARIOS` y priorizan su `NOMBRE`/`ALIAS`, sin tocar `COLOR_PERFIL_JK` ni la firma de
  salida) -- confirmados y ejecutados por el desarrollador.

## 6. Estilo del botón "Ver más"

- [x] 6.1 Actualizar el estilo CSS de `.btn-vermas` para un look más minimalista, sin tocar
  `verMas()`/`actualizarBotonesVerMas()`; verificar que expandir/colapsar `#descripcion-ticket` y
  `#contenedor-adjuntos-ticket` sigue funcionando igual.

## 7. Título del modal con ID destacado

- [x] 7.1 Modificar el JS que setea `.modal-title` de `#modal-detalle-tarea` para incluir
  `COD_ASIGNACION_JK3` en negrita junto al texto "Detalle de tarea"; verificar abriendo el detalle
  de una tarea puntual y confirmando que el ID se ve destacado.

## 8. Borde de color por prioridad en el modal

- [x] 8.1 Identificar la paleta de colores por prioridad ya usada en el sistema (buscar en el JS
  del tablero kanban de `misTareas` o `search_objects`/`dependencias.json` si no es evidente) y
  reutilizarla para colorear el borde de `.modal-content` de `#modal-detalle-tarea` según
  `PRIORIDAD`; verificar visualmente con tareas de distinta prioridad.

## 9. Estado vacío en Agenda y Planificación

- [x] 9.1 Revisar cómo `detalleTicket`/`detalleTicketInterno` muestran el mensaje de "sin agendas"
  para listas vacías y replicar el mismo patrón en `#agenda-lista` cuando
  `PROC_GET_AGENDAS_TICKET_ADMIN` no devuelve filas.
- [x] 9.2 Replicar el mismo patrón en `#contenedor-historial` cuando `GET_HORARIOS_ASIGNACION` no
  devuelve filas; verificar abriendo una tarea sin horarios ni agenda.

## 10. Loaders de "dots" en todo el modal

- [x] 10.1 Localizar el componente de "dots" de carga ya usado en el dashboard principal y en
  `misTicketsInterno` (buscar en sus eventos/CSS) y reemplazar el spinner actual en los componentes
  del modal de detalle (descripción/adjuntos del ticket, chat, Planificación, Agenda, "Otras tareas
  del ticket"); verificar visualmente que todos muestran el mismo loader mientras cargan.

## 11. Compilación y verificación final

- [x] 11.1 Tras completar todos los cambios estructurales (grupos 1, 3, 4), ejecutar
  `compilar_y_previsualizar` una sola vez y confirmar `exitoso: true`.
- [x] 11.2 Releer en frío `form.json`/`form.html` buscando los IDs puntuales tocados (no listar el
  árbol completo) para confirmar que cada control quedó como se esperaba.

## 12. Testing automatizado (Playwright)

- [x] 12.1 Actualizar/crear `playwright/specs/misTareas.spec.js` (o el spec existente del
  formulario) agregando casos: enviar mensaje con adjunto y sin texto, intentar enviar vacío y
  verificar el `BSNotify()`, abrir el modal de adjuntos nuevo y confirmar que el contador se
  actualiza, y verificar que el título del modal muestra el ID de la tarea.
- [x] 12.2 Agregar un caso que abra una tarea sin horarios/agenda y confirme el mensaje de lista
  vacía en ambos paneles.

## 13. Verificación manual

- [x] 13.1 Con el desarrollador: confirmar visualmente (captura o descripción explícita) el borde
  de color por prioridad, el estilo del botón "ver más", el espaciado del botón "derivar" y los
  loaders de "dots" en los distintos componentes del modal — aspectos de layout/estilo no cubiertos
  por Playwright. Confirmado en vivo durante la sesión, incluyendo varias correcciones de ida y
  vuelta (modal de adjuntos vacío por `d-none` residual, borde/título filtrándose a los modales
  anidados `modal-derivar`/`modal-agenda-tarea`, contador de adjuntos, header de "sin agendas").
