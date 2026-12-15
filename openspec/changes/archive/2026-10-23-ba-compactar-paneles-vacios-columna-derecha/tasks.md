## 1. detalleTicketInterno — helper JS y estilos

- [x] 1.1 Agregar en el `SCRIPT` del formulario `170421176-detalleTicketInterno` la función
  `aplicarEstadoPanelColumnaDerecha(idCard, hayContenidoReal, hayBotonVisible, textoSinInformacion)`
  (ver `design.md` — Decisions) y verificar que compila sin errores de sintaxis tras
  `compilar_y_previsualizar`.
- [x] 1.2 Modificar con `modificar_control` el `TEXTO` de `CONTROL_FORM_1704235` para: agregar el
  icono a los headers de `#card-presupuesto`, `#card-cotizaciones-internas`, "Agenda /
  planificación", "Facturación" e "Historial / trazabilidad"; agregar el `<span>` de "sin
  información" (oculto por defecto) en cada header; y agregar un bloque `<style>` con la clase CSS
  `.panel-sin-borde` dentro del propio `CONTROL_FORM_1704235`. Verificar con
  `compilar_y_previsualizar` + lectura fresca de `form.html` buscando el nuevo markup.
- [x] 1.3 Invocar `aplicarEstadoPanelColumnaDerecha` al final de cada función de renderizado
  existente que pobla `#contenedor-presupuesto`, `#contenedor-cotizaciones-internas` y
  `#agenda-lista`, pasando el resultado del permiso `detalle_ticket_interno/permiso-presupuestar-usuario`
  para el caso de `#btn-asociar-presupuesto`. Verificar que cada caso (2, 3, 4) de
  `specs/detalle_ticket_interno/compactacion-paneles-columna-derecha/spec.md` se observa
  correctamente en vista previa.
  - Nota (feedback en vivo del desarrollador, no reflejado todavía en el spec escrito): el mensaje
    de "sin información" en el header debe mostrarse siempre que no haya contenido real, aunque el
    panel tenga un botón visible (antes solo se mostraba si tampoco había botón). Aplica a
    Presupuesto, Cotizaciones internas y Agenda — recomendable actualizar
    `specs/detalle_ticket_interno/compactacion-paneles-columna-derecha/spec.md` (Escenario
    "Presupuesto asociado con permiso y sin presupuesto") para reflejar este criterio.
  - Fix adicional (feedback en vivo): el wrapper `border-top` del botón de acción (ej.
    "Asociar presupuesto") es un bloque aparte del contenedor de contenido — ocultar solo
    `.parent()` del botón (como hacía el código antes de este change) dejaba ese borde superior
    visible sin nada debajo cuando el botón estaba oculto por permiso/estado final. Se agregó la
    clase `wrapper-boton-columna-derecha` a ese wrapper (Presupuesto, Cotizaciones internas y
    Agenda, por consistencia) y `aplicarEstadoPanelColumnaDerecha` ahora oculta/muestra ese wrapper
    completo según `hayBotonVisible`, reemplazando los `.parent().hide()` sueltos sobre
    `#btn-asociar-presupuesto`.
  - Segunda vuelta de este mismo fix: el primer intento usaba `.toggle()`/estilos inline, que no
    alcanzan a ocultar un elemento con la clase Bootstrap `d-flex` (`!important`) — el botón
    "Asociar presupuesto" seguía visible cuando había presupuesto cargado. Se invirtió el criterio
    por pedido del desarrollador: `.wrapper-boton-columna-derecha` viene oculto por defecto
    (`display: none` propio, sin `!important`, agregado al `<style>` del `CONTROL_FORM_1704235`) y
    el `d-flex` estático se sacó del HTML — ahora `aplicarEstadoPanelColumnaDerecha` usa
    `toggleClass("d-flex", hayBotonVisible)`, que sí gana por tener su propio `!important` cuando
    se agrega.

## 2. detalleTicket — helper JS y estilos

- [x] 2.1 Agregar en el `SCRIPT` del formulario `170421168-detalleTicket` la misma función
  `aplicarEstadoPanelColumnaDerecha` (sin el parámetro de botón, ya que este formulario no muestra
  botones de acción en estos paneles) y verificar que compila sin errores tras
  `compilar_y_previsualizar`.
- [x] 2.2 Modificar con `modificar_control` el `TEXTO` de `CONTROL_FORM_1704235` (formulario
  `170421168-detalleTicket`) para agregar el icono a los headers de `#card-presupuesto` y "Agenda /
  planificación", agregar el `<span>` de "sin información" en cada header, y agregar la clase CSS
  `.panel-sin-borde`. Verificar con `compilar_y_previsualizar` + lectura fresca de `form.html`.
- [x] 2.3 Invocar `aplicarEstadoPanelColumnaDerecha` al final de las funciones existentes que
  pueblan `#contenedor-presupuesto`/`#presupuesto-vacio` y `#agenda-lista`. Verificar que cada caso
  (2, 4 — este formulario no tiene caso 3, sin botones) de
  `specs/detalle_ticket/compactacion-paneles-columna-derecha/spec.md` se observa correctamente en
  vista previa.

## 3. Verificación cruzada y testing

- [x] 3.1 Revisar si existen otros paneles equivalentes de columna derecha no contemplados en
  `CONTROL_FORM_1704235` de ninguno de los dos formularios (ver nota en `proposal.md` — Objetivos) y,
  si aparece alguno, aplicarle el mismo criterio antes de cerrar la tarea.
  - Se encontró "Historial / trazabilidad" en `170421176-detalleTicketInterno` (sin botón, con
    fallback de texto "No hay historial disponible" dentro del body) — se le aplicó el mismo
    criterio (`#card-historial`, icono, header compacto sin borde + "Sin historial" cuando no hay
    hitos). No está contemplado en el spec escrito de `detalle_ticket_interno` (que solo documenta
    escenarios para Presupuesto/Cotizaciones/Agenda) — recomendable agregarlo al spec.
  - "Facturación" (mismo formulario) está permanentemente oculto (`style="display:none;"`, feature
    no habilitada) — se le agregó el icono al header por consistencia, pero no se le aplicó la
    lógica de compactación dado que nunca se muestra.
- [x] 3.2 Verificación manual (con captura, a confirmar por el desarrollador): en
  `/abm/detalleTicketInterno`, un ticket sin presupuesto y sin permiso de presupuestar muestra
  `#card-presupuesto` compacto sin borde; un ticket con permiso y sin presupuesto muestra el botón
  sin borde; un ticket con presupuesto asociado mantiene el layout actual con borde.
  - Confirmado por el desarrollador en vivo contra la instancia real (incluyó una vuelta extra: se
    detectó y corrigió el bug del wrapper `d-flex`/`!important` que dejaba visible el botón
    "Asociar presupuesto" cuando sí había presupuesto cargado — ver notas en 1.3).
- [x] 3.3 Verificación manual (con captura, a confirmar por el desarrollador): en `/abm/detalleTicket`,
  un ticket sin presupuesto y sin eventos agendados muestra ambos paneles compactos sin borde; un
  ticket con presupuesto y/o eventos agendados mantiene el layout actual con borde.
  - Confirmado por el desarrollador.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/detalleTicketInterno.spec.js` (crearlo si no existe) con
  casos que verifiquen, por fixture de ticket (sin presupuesto, con presupuesto, sin/con
  cotizaciones internas, sin/con agenda): presencia/ausencia del borde superior
  (`.panel-sin-borde`) y del texto "sin información" en el header de cada panel de columna derecha.
  - Se agregó también el caso de "Historial / trazabilidad" (panel sin spec escrito, ver nota de la
    task 3.1) y un test de icono fijo por panel. No se cubrió el estado de
    `#btn-asociar-presupuesto`/`.wrapper-boton-columna-derecha` por panel (depende del permiso
    `detalle_ticket_interno/permiso-presupuestar-usuario`, fuera del alcance de este change — ver
    proposal.md "No hay cambios de lógica de negocio ni de permisos"), solo borde + mensaje, que es
    lo que pide esta task.
- [x] 4.2 Actualizar `playwright/specs/detalleTicket.spec.js` (crearlo si no existe) con los mismos
  casos equivalentes para `#card-presupuesto` y el panel "Agenda / planificación" en
  `/abm/detalleTicket`.
  - Corridos ambos specs completos contra la instancia CREAR (toolchain externo, sin `npm install`):
    las 12 pruebas nuevas de "compactación de paneles vacíos de columna derecha" (5 en
    detalleTicket.spec.js, 7 en detalleTicketInterno.spec.js, incluyendo Historial) pasaron. De los
    72 tests totales de ambos archivos hubo 20 fallas preexistentes, ninguna relacionada con este
    change (vincular tarea, cotización interna, paginación de chat, avatar de agenda, hito de
    asignación/mensaje editado, badge de estado) — no se tocaron, quedan fuera del alcance de esta
    tarea.
