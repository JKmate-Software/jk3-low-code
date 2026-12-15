## 1. Tooltips en modo reducido

- [x] 1.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (función que arma
  `#sidebar-nav`, ~línea 178), inicializar un tooltip de Bootstrap (`$(...).tooltip()`) por cada
  ítem del menú, con `title` = nombre de la sección y `data-placement="right"`, habilitado
  (`enable`) solo cuando el sidebar está en modo reducido y deshabilitado (`disable`, sin
  destruir la instancia) cuando está expandido. Verificar manualmente: con el sidebar colapsado,
  el hover sobre cada ícono muestra el tooltip con el nombre correcto de su sección.
- [x] 1.2 Verificar que al expandir el sidebar los tooltips quedan deshabilitados (no se
  superponen con el texto ya visible del ítem).

## 2. Ancho dinámico del sidebar expandido

- [x] 2.1 Agregar en `plantilla.js` una función que, tras el render del menú, mida con jQuery el
  `scrollWidth` de cada ítem visible en `#sidebar-nav` (`.sidebar-titulo`/`a`) y determine el
  máximo.
- [x] 2.2 Sumar al máximo medido una constante de padding nombrada (no mágica, ver design.md -
  Decisions) y aplicar ese valor como ancho del sidebar expandido, reemplazando el ancho fijo
  actual.
- [x] 2.3 Verificar manualmente en una resolución 1366x768 que el sidebar expandido no ocupa más
  ancho del necesario para mostrar "Estadísticas de equipo" completo, con el padding aplicado.
- [x] 2.4 Verificar manualmente con una sesión de rol no-admin (menos ítems visibles, ver
  `playwright/specs/portalTicketsSidebar.spec.js` para sesiones de prueba disponibles) que el
  ancho se recalcula en base al conjunto de ítems realmente visible, no al de la sesión admin.

## 3. Transición animada de colapso/expansión

- [x] 3.1 Reemplazar el corte abrupto actual por una transición CSS (`transition` sobre `width` y
  `opacity`) en las clases de expandido/colapsado del sidebar, siguiendo la decisión de
  design.md de no usar `.animate()` de jQuery.
- [x] 3.2 Verificar manualmente que al colapsar y expandir el sidebar el texto de las opciones se
  oculta/aparece de forma gradual, sin corte abrupto, y que la navegación (clicks en los ítems)
  sigue funcionando igual que antes en ambos estados.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/portalTicketsSidebar.spec.js` (o agregar un spec nuevo si
  corresponde) con un caso que verifique que, en modo reducido, el atributo/tooltip de título del
  ícono de un ítem conocido (ej. `a[href="/abm/agendaEvento"]`) coincide con el nombre de su
  sección.
- [x] 4.2 Agregar un caso que mida el ancho renderizado del sidebar expandido y verifique que es
  mayor al ancho del texto de la opción más larga visible pero no excesivamente mayor (dentro de
  un rango que incluya el padding esperado), evitando un assert exacto en píxeles frágil ante
  cambios menores de fuente.

## 5. Verificación manual

- [x] 5.1 El desarrollador confirma visualmente (captura o descripción explícita) la fluidez de
  la transición de colapso/expansión y la ausencia de parpadeos o saltos de layout, algo que
  Playwright no puede evaluar de forma confiable.
