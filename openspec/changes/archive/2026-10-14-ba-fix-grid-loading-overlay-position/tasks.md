## 1. `resolverContenedorGrilla`: cubrir el bloque completo de la grilla

- [x] 1.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, cambiar
      `resolverContenedorGrilla` para que resuelva `$contenedor.find(".dataTables_wrapper")`
      directo (fallback a `$contenedor` si no existe) en vez de `$scroll.closest(".row")`; comentar
      el código reemplazado con fecha + desarrollador en vez de borrarlo. **Corrección post-test:**
      el primer intento gateaba en `.dataTables_scroll` (igual que el código original) y resultó ser
      un no-op real para las grillas de "Portal de Tickets" -- ese elemento solo existe con
      `scrollX`/`scrollY` nativo de DataTables, y acá el scroll horizontal lo da un hack de CSS
      aparte (ver `design.md`, Decision 1) -- detectado por el test Playwright nuevo (sección 6), que
      falló con la versión gateada y pasó con la resolución directa a `.dataTables_wrapper`.
      Verificado invocando `mostrarSpinnerCarga` sobre la grilla de `misTicketsInterno` (test
      automatizado) y confirmando que `.spinner-carga-overlay` queda como hijo directo de
      `.dataTables_wrapper`, cubriendo header + body + paginación.

## 2. Centrado del ícono "caballo" durante scroll horizontal

- [x] 2.1 Sin cambio de código adicional: resuelto por la task 1.1 (al resolver el overlay hasta
      `.dataTables_wrapper`, que nunca es el elemento con `overflow-x:auto`, el overlay queda fuera
      de la caja que scrollea y no se desplaza -- ver `design.md`, Decision 2). Verificar por
      inspección del DOM/CSS que `.spinner-carga-overlay` es hijo de `.dataTables_wrapper` y que
      ese elemento no tiene `overflow-x:auto` (el que scrollea es su descendiente
      `.dataTables_scrollBody`/`.row:nth-child(2)`), confirmando que el overlay no puede moverse con
      el scroll interno.

## 3. CSS: sin reglas nuevas de posicionamiento fijo

- [x] 3.1 Revisado `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`: `.spinner-carga-overlay`
      (`position: absolute !important`, sin `width`/`height`/`top`/`left` propios -- hereda el
      `width:100%; height:100%; top:0; left:0` inline del `#spinner-grilla` clonado) no entra en
      conflicto al aplicarse ahora sobre `.dataTables_wrapper` -- sigue cubriendo el 100% del
      contenedor resuelto, solo que ese contenedor ahora es más grande (header + body + paginación
      en vez de solo el `.row` de body). `.spinner-carga-grilla-altura-minima` (`border-top: none`,
      `border-radius: 0 0 0.5rem 0.5rem`) fue pensada para bordear el `.row` de body por debajo del
      header -- al aplicarse ahora sobre el wrapper completo, el borde envuelve header + body +
      paginación en vez de solo el body durante la primera carga (sin filas). No es un conflicto
      estructural (no rompe el layout ni el centrado), pero es un matiz cosmético -- se deja
      pendiente de confirmar visualmente junto con la task 4 (si se ve mal, es un ajuste de CSS
      aparte, no bloquea el fix de posicionamiento). No se modifica el CSS sin esa confirmación.
      Sin cambios en el resto de los usos no-grilla del overlay (`#spinner`, variante de puntos).

## 4. Verificación visual en formularios afectados

- [x] 4.1 Verificación manual en `misTicketsInterno`: mostrar el overlay "caballo" sobre la grilla
      principal, confirmar que cubre header + body + paginación y que el ícono permanece centrado
      al scrollear horizontalmente. Confirmado por el desarrollador (revisado, "quedó genial").
- [x] 4.2 Verificación manual en `dashboardTicketsInterno`: mismo chequeo que 4.1 sobre su grilla con
      overlay "caballo". Confirmado por el desarrollador (revisado, "quedó genial").

## 5. Z-index del overlay por debajo de modales

- [x] 5.1 Agregar `z-index: 1000 !important;` a la regla `.spinner-carga-overlay` en
      `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (mismo mecanismo que ya usa esa regla
      para pisar `position:fixed` inline), documentando con un comentario fecha + desarrollador por
      qué (hereda `z-index:100000` del `#spinner`/`#spinner-grilla` original, por encima de
      `.modal`/`.modal-backdrop`). Verificar inspeccionando el `computedStyle` del overlay clonado
      (`#_GRID_GRID_MISTICKETS .spinner-carga-overlay`) y confirmando `z-index: 1000`.

## 6. Testing automatizado (Playwright)

- [x] 6.1 `playwright/specs/misTicketsInterno.spec.js` ya tiene specs de este formulario -- se
      agregaron ahí 2 tests nuevos:
      - `el overlay "caballo" queda dentro de .dataTables_wrapper (no de .dataTables_scroll) al
        recargar por un filtro`: verifica que `.spinner-carga-overlay` queda como hijo directo de
        un elemento `.dataTables_wrapper` y fuera de `.dataTables_scroll`. **Importante, detectado
        durante la implementación:** este test tiene que ejercitar un RE-fetch (cambiar un filtro
        con la grilla ya renderizada), no la primera carga -- en la primera carga de
        `misTicketsInterno` DataTables todavía no inicializó (confirmado con un dump real del DOM:
        0 elementos `.dataTables_wrapper` en toda la página en ese momento), así que
        `resolverContenedorGrilla` cae correctamente en su fallback (`$contenedor` tal cual, sin
        `.dataTables_wrapper` disponible todavía) -- un primer intento de este test sobre la
        primera carga fallaba por este motivo, no por un bug de la implementación.
      - `el overlay "caballo" nunca queda con z-index por encima del de un modal`: verifica
        `computedStyle(...).zIndex` del overlay clonado.
      No se agregó ningún caso de scroll horizontal fino (seguiría dependiendo de layout real del
      navegador) -- ese aspecto queda cubierto por la verificación manual de la sección 4.
