## Context

Ver `proposal.md` - Why. Los dos paneles ya están pintados por funciones JS separadas
(`cargarActividadReciente` y `pendientesPorResponsable`, en `170421174-FORM_SCRIPTS.js`),
invocadas desde el `onLoad` del formulario tras traer los datos por webservice. Hoy no existe
ningún código que sincronice sus alturas: el efecto visual actual viene solo de la clase `h-100`
en `CONTROL_FORM_17042128` combinada con el comportamiento por defecto de `align-items: stretch`
de la fila Bootstrap que contiene a ambos paneles.

## Goals / Non-Goals

**Goals:**
- Definir cómo medir la altura final renderizada de "Actividad reciente" y cómo aplicarla a
  "Pendientes por responsable" sin usar un valor fijo.
- Definir cuándo disparar esa medición/sincronización (carga inicial y resize).

**Non-Goals:**
- No rediseña el contenido ni el formato de las tarjetas dentro de cada panel.
- No toca los webservices que alimentan `cargarActividadReciente`/`pendientesPorResponsable`.
- No afecta el comportamiento en mobile (breakpoints donde los paneles ya se apilan en columna
  única y no hace falta igualar alturas).

## Decisions

**Remover `h-100` de `CONTROL_FORM_17042128` en vez de neutralizarlo con CSS adicional.**
Es la causa directa del estirado por fila; quitarlo devuelve al panel su altura natural sin
necesitar overrides (`!important`, `align-self: start`, etc.) que compitan con el layout
Bootstrap generado por la plataforma. Alternativa descartada: mantener `h-100` y forzar
`align-self: flex-start` -- funciona, pero deja una clase con intención contraria a la real
(`h-100` = "ocupa el 100% de la fila") y es más frágil ante cambios futuros del layout.

**Medir con `getBoundingClientRect().height` (o `.outerHeight()` de jQuery) sobre
`CONTROL_FORM_17042128` después de que `cargarActividadReciente` terminó de pintar, no con
`ResizeObserver`.** El disparo es puntual (recarga de datos + resize de ventana), no continuo, así
que alcanza con una función `sincronizarAlturaPaneles()` invocada explícitamente en los puntos
conocidos donde la altura puede cambiar. Alternativa descartada: `ResizeObserver` sobre
`CONTROL_FORM_17042128` -- más robusto ante cualquier cambio de altura (incluido el
redimensionamiento de fuente del navegador), pero agrega una API más al evento y complejidad de
desconexión (`onUnload`) para un caso de uso que ya está acotado a dos disparadores conocidos; se
puede migrar a `ResizeObserver` después si aparece un caso real que `resize` de ventana no cubra.

**Aplicar la altura al contenedor `#pendientes-responsable-lista` (no al panel/card completo de
"Pendientes por responsable").** Es el mismo elemento que hoy tiene el `max-height` fijo en línea
-- mantiene acotado el `overflow-y: auto` al listado interno, dejando el header/card del panel con
su padding normal, igual que el comportamiento actual.

**Corrección post-implementación:** el valor de `max-height` aplicado al listado NO es la altura
completa de `CONTROL_FORM_17042128` tal cual -- hay que descontarle el "cromado" propio de la card
de "Pendientes por responsable" (su propio `card-header` + padding del `card-body`, que
`CONTROL_FORM_17042128` no le suma al listado). Aplicar la altura completa del panel vecino
directamente al listado interno hace que la card de "Pendientes por responsable" termine siendo
`header + padding + max-height`, más alta que "Actividad reciente" -- exactamente el bug reportado
al probar la primera implementación. El cálculo correcto: `cromado = card129.outerHeight() -
listaPendientes.outerHeight(true)` (medido en el render actual, se cancela solo sin importar el
`max-height` previamente aplicado) y luego `maxHeightLista = alturaCard128 - cromado`. Así, cuando
el contenido de pendientes excede esa altura (dispara el scroll), la card completa de "Pendientes
por responsable" iguala exactamente la altura de "Actividad reciente"; cuando el contenido entra
completo, queda más baja (no se fuerza a estirar), consistente con que es un máximo, no una altura
fija.

**Disparar la sincronización al final de `pendientesPorResponsable` (una vez que ambos datasets ya
llegaron) y en el handler de `resize` de la ventana, con un debounce simple (~150-200ms) para no
recalcular en cada pixel durante el arrastre.** Cubre los dos escenarios de la spec (carga inicial,
resize de ventana) sin acoplar la sincronización a la lógica de negocio de cada función de carga.

## Risks / Trade-offs

- [Orden de llegada de los dos webservices no garantizado] → la sincronización se dispara al
  final de `pendientesPorResponsable`, que es quien necesita la altura de "Actividad reciente"; si
  ese webservice responde antes que el de actividad reciente, la medición leería una altura
  desactualizada (0 o placeholder). Mitigación: la implementación debe verificar que
  `cargarActividadReciente` ya haya pintado (por ejemplo, chequeando que
  `#actividad-reciente-lista` tenga contenido) antes de medir, y reintentar/reencolar la
  sincronización si no es así todavía.
- [Contenido dinámico post-sincronización] → si algo vuelve a modificar el contenido de
  "Actividad reciente" después de la sincronización inicial (no ocurre hoy, el dashboard no
  refresca en vivo), la altura sincronizada quedaría desactualizada. Fuera de alcance mientras el
  dashboard no tenga auto-refresh.
