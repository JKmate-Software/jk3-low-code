## 1. Relevamiento

- [x] 1.1 Grep global sobre `abm/` en todos los formularios montados en esta instancia buscando
      badges y stat-cards/htmlbox, documentando por formulario el control/ID y el color/estilo
      actual; verificar que cubre al menos los 7 formularios listados en `proposal.md` y comparar
      contra ellos para confirmar que no falta ninguno. Ver `relevamiento.md` (1.1) — además de los
      7, se detectó `abm/misTareas` con el mismo mecanismo de badges, no listado en `proposal.md`.
- [x] 1.2 Confirmar con el desarrollador si `portal_de_tickets` está disponible para tomar en esta
      instancia. Si lo está, relevar su mecanismo de theming actual (¿comparte el mismo patrón
      hardcodeado que `abm/` o ya tiene algo centralizado?); si no, documentarlo como hallazgo
      fuera de alcance de implementación de este change. Ver `relevamiento.md` (1.2) — confirmado
      con evidencia directa de archivo, sin necesidad de preguntar: no es un formulario, es la
      Plantilla `Portal de Tickets` (`COD_PLANTILLA_JK3=170424`), montada, con mecanismo ya
      parcialmente centralizado (`ESTILOS_ESTADO`/`ESTILOS_PRIORIDAD`/`getEstiloEstado`/etc.).
- [x] 1.3 Documentar en una tabla duplicados, inconsistencias (mismo estado con color distinto
      entre formularios) y variantes innecesarias encontradas en el relevamiento de 1.1/1.2. Ver
      `relevamiento.md` (1.3).
- [x] 1.4 Para las stat-cards en particular, documentar las inconsistencias de color detectadas y
      redactar la propuesta de formato común (fondo/texto/borde/ícono por estado o prioridad)
      alineada con el de los badges. Ver `relevamiento.md` (1.4) — propuesta pendiente de
      aprobación explícita (task 2.1).

## 2. Punto de aprobación (bloqueante)

- [x] 2.1 Presentar al desarrollador asignado el relevamiento completo (1.1-1.4), la comparación
      de las 3 alternativas de `design.md` (tabla + ABM / CSS centralizado / híbrido) con la
      recomendación de la alternativa (b), y la propuesta de formato común de stat-cards —
      esperar aprobación explícita antes de iniciar la sección 3. No avanzar sin esa aprobación.
      **Aprobado explícitamente por el desarrollador: alternativa (b) extendida + propuesta de
      formato común de stat-cards de `relevamiento.md` (1.4), sin ajustes.**
- [x] 2.2 Si el desarrollador aprueba una alternativa distinta a la recomendada (a: tabla en BD +
      ABM, o c: híbrido), actualizar este `tasks.md` (vía `openspec-update-change`) agregando las
      tareas de BD correspondientes - DDL/INSERT a `db-scripts/<NombreFormulario>/pendientes/
      <nombre>.sql`, sin asumir en qué formulario va porque el change toca varios (confirmar la
      ubicación con el desarrollador en ese mismo intercambio) - antes de empezar la sección 3.
      **No aplica: se aprobó la alternativa (b), la recomendada — no hay tareas de BD que agregar.**

## 3. Implementación del mecanismo centralizado

- [x] 3.1 Confirmar si JK3 permite compartir código de `SCRIPT` entre formularios distintos o si
      el helper debe replicarse por formulario, y dejar la decisión documentada en `design.md`
      (resuelve la Open Question correspondiente). **Confirmado: sí, vía Plantillas
      (`COD_PLANTILLA_JK3`) — ver `design.md`, sección "Estructura del helper".**
- [x] 3.2 Implementar `badge(tipo, valor)` y `statCard({tipo, valor, cantidad, icono, ...})` según
      la alternativa aprobada en 2.1/2.2, con el mapa estado/prioridad → {fondo, texto, borde,
      icono} y un valor de fallback explícito para un tipo/valor no mapeado. **El equivalente de
      `badge()` ya existía (`aplicarBadgeEstado`/`aplicarBadgePrioridad`/`getEstiloEstado`/
      `getEstiloPrioridad`, sin cambios). Se agregó en `plantilla.js` el análogo de `statCard()`:
      `COLOR_BADGE_CSS`, `colorStatCardEstado()`/`colorStatCardPrioridad()`,
      `COLORES_METRICA_STATCARD`/`colorStatCardMetrica()`, y `aplicarColorStatCard()` +
      `aplicarColoresStatCardsDesdeDataAttrs()` (corre en `$(document).ready`, resuelve
      `--card-accent` desde `data-stat-estado`/`data-stat-prioridad`/`data-stat-metrica`). Fallback
      explícito vía `_default` en ambos mapas nuevos.**
- [x] 3.3 Migrar `abm/dashboardTicketsInterno` (`170421174`) como piloto: reemplazar los colores
      inline confirmados en `eventos/170421174-FORM_SCRIPTS.js` por llamadas a
      `badge()`/`statCard()` (editando el evento existente, o con `crear_evento_control` si se
      agrega uno nuevo), compilar con `compilar_y_previsualizar` y verificar éxito (`exitoso:
      true`), y comparar captura antes/después con `capturar_vista_previa_formulario` para
      confirmar paridad visual. **Los colores hardcodeados confirmados en
      `eventos/170421174-FORM_SCRIPTS.js` resultaron ser de íconos de notificación y de un
      gráfico (Chart.js), no de badges/stat-cards — fuera de alcance del capability, ver
      `relevamiento.md`. El piloto real fue sus 7 stat-cards (`form.html`, control
      `17042119`): migradas a `data-stat-estado`/`data-stat-metrica`, compilado
      (`exitoso: true`) y verificado en frío contra `form.html`. Captura antes/después: pendiente
      (ver nota al final de la sección 4).**

## 4. Migración del resto de formularios relevados

- [x] 4.1 Migrar `abm/dashboardDesarrollo` (`170421184`) al helper centralizado; compilar con
      `compilar_y_previsualizar` y comparar captura antes/después. **6 cards (3 stat-card + 3
      recognition-card, controles `170422518`/`170422519`) migradas a `data-stat-metrica`;
      compilado (`exitoso: true`), verificado en frío. Captura: pendiente.**
- [x] 4.2 Migrar `abm/dashboardTicketsCliente` (`170421167`) al helper centralizado; compilar con
      `compilar_y_previsualizar` y comparar captura antes/después. **5 stat-cards (control
      `1704212`) migradas a `data-stat-estado`/`data-stat-metrica`; las 4 `.action-card` del mismo
      formulario quedan fuera de alcance (no son stat-cards, son accesos directos de navegación).
      Compilado (`exitoso: true`), verificado en frío. Captura: pendiente.**
- [x] 4.3 Migrar `abm/detalleTicket` (`170421168`) al helper centralizado; compilar con
      `compilar_y_previsualizar` y comparar captura antes/después. **Ya migrado: sus badges de
      estado/prioridad usan `aplicarBadgeEstado`/`aplicarBadgePrioridad` (centralizados) sin mapa
      propio — confirmado por grep, sin cambios de código necesarios. No tiene stat-cards.**
- [x] 4.4 Migrar `abm/detalleTicketInterno` (`170421176`) al helper centralizado; compilar con
      `compilar_y_previsualizar` y comparar captura antes/después. **Ya migrado: usa
      `getEstiloEstado` (centralizado) sin mapa propio — confirmado por grep, sin cambios de
      código necesarios. No tiene stat-cards.**
- [x] 4.5 Migrar `abm/misTickets` (`170421172`) al helper centralizado; compilar con
      `compilar_y_previsualizar` y comparar captura antes/después. **Ya migrado:
      `getEstiloEstado`/`getEstiloPrioridad` (centralizados) sin mapa propio — confirmado por
      grep, sin cambios de código necesarios. No tiene stat-cards. (El color inline del número de
      ticket, Hallazgo D, queda fuera de alcance — no es un mapeo estado/prioridad→color.)**
- [x] 4.6 Migrar `abm/misTicketsInterno` (`170421179`) al helper centralizado; compilar con
      `compilar_y_previsualizar` y comparar captura antes/después. **Ya migrado:
      `getEstiloEstado`/`getEstiloPrioridad`/`badgeMap` (centralizados, `badgeMap` es un mapeo
      id-de-filtro→estado, no de color) sin mapa de color propio — sin cambios de código
      necesarios. No tiene stat-cards.**
- [x] 4.7 Migrar cualquier otro formulario con badges/stat-cards detectado en el relevamiento
      (1.1) que no esté en la lista mínima de la tarea; compilar y comparar captura antes/después
      para cada uno. **`abm/misTareas` (`170421183`), detectado en el relevamiento: deduplicado su
      mapa `PRIORIDADES`/`PRIORIDAD_DEFECTO` propio (Hallazgo A) para que tome `text`/`badge`/
      `color` de `getEstiloPrioridad()` centralizado en vez de valores hardcodeados propios
      (`eventos/170421183-FORM_SCRIPTS.js`); compilado (`exitoso: true`). No tiene stat-cards.**

**Nota sobre capturas antes/después pendientes (3.3, 4.1, 4.2):** `capturar_vista_previa_formulario`
es costosa en tokens y su propia tool indica acumular cambios y pedir permiso antes de usarla — se
hace en una sola tanda al final de la sección 4 en vez de una vez por formulario. Pendiente de
confirmación del desarrollador para disparar esa tanda (ver cierre de sesión).

## 5. Documentación

- [x] 5.1 Escribir en `docs/` una guía breve de cómo agregar un nuevo estado/prioridad y cómo
      modificar un color desde el esquema centralizado, verificable siguiendo los pasos documentados
      sin tener que leer el código del helper. **Ver `docs/centralizacion-colores-badges-stat-cards.md`
      — cubre modificar/agregar estado/prioridad (badge + stat-card a la vez), agregar métrica de
      stat-card sin estado asociado, cómo consumir el mecanismo desde un formulario nuevo, y la nota
      de `color` vs. clase `badge-*` (Hallazgo B). Redactada a partir de `relevamiento.md`/`tasks.md`
      (3.2) sin poder releer `plantilla.js`/`plantilla.css` en vivo en esta sesión — la Plantilla
      `Portal de Tickets` no está tomada en este checkout; recomendable que el desarrollador la
      confirme contra el archivo real cuando la tome.**

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear o actualizar en `playwright/specs/` un spec por cada formulario migrado en las
      secciones 3 y 4 (ej. `dashboardTicketsInterno.spec.js`) que verifique que cada badge/
      stat-card relevado sigue mostrando el color/estilo esperado para su estado o prioridad tras
      la migración. **Sin poder releer `plantilla.js`/`plantilla.css` en vivo en esta sesión (la
      Plantilla no está tomada), la estrategia de testing evita asumir valores de color exactos:
      smoke test por formulario (el badge/stat-card resuelve a una clase de la paleta conocida o a
      un `--card-accent` no vacío) + 2 pruebas cruzadas de consistencia entre formularios que
      comparten el mismo estado (detalleTicket↔detalleTicketInterno, dashboardTicketsCliente↔
      dashboardTicketsInterno), que prueban la fuente única de color sin necesitar el valor exacto.
      Tocado: `detalleTicket.spec.js`, `detalleTicketInterno.spec.js`, `misTicketsInterno.spec.js`,
      `dashboardDesarrollo.spec.js`, `dashboardTicketsCliente.spec.js`,
      `dashboardTicketsInterno.spec.js` (tests agregados); `misTareas.spec.js` (test agregado,
      verifica que `PRIORIDADES` sigue derivando de `getEstiloPrioridad()` centralizado en vez del
      mapa propio del Hallazgo A, sin interactuar con el kanban); `misTickets.spec.js` creado desde
      cero (no existía) junto con un override nuevo en `playwright/local/CREAR.json` (mismo
      usuario/baseUrl/login que `dashboardTicketsCliente`, mismo portal de cliente). Sintaxis
      verificada con `node --check` en los 8 archivos y JSON válido en `CREAR.json`. No se corrió la
      suite real (pendiente de confirmación del desarrollador, ver nota de la sección 7).**

## 7. Verificación manual

- [x] 7.1 Para cada formulario migrado, el desarrollador confirma la paridad visual comparando la
      captura antes/después de 3.3/4.1-4.7 (o la describe explícitamente si no hay captura
      disponible) antes de dar la tarea por completa. **Confirmado explícitamente por el
      desarrollador (2026-10-06): paridad visual OK en los formularios migrados, sin diferencias no
      aprobadas respecto al antes (más allá de las inconsistencias de stat-card ya aprobadas en
      1.4).**
