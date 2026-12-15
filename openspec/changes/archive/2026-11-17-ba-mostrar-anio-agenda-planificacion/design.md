## Context

Ver `proposal.md` - Why. El panel "Agenda / planificación" está clonado (no compartido en código)
en tres formularios JK3 (`detalleTicket`, `detalleTicketInterno`, `misTareas`); cada uno tiene su
propia copia de `cargarInformacionAgenda(datos)` en su `FORM_SCRIPTS.js`, y los tres llaman al
mismo helper `formatearFechaCompleta(fecha)` (función global de la plataforma, no persistida en
el VFS del formulario) en el mismo patrón:

```js
const textoFechaHasta = esMismoDia
    ? formatearHora(agenda.FECHA_HASTA)
    : formatearFechaCompleta(agenda.FECHA_HASTA);
...
<span>${formatearFechaCompleta(agenda.FECHA_EVENTO)}</span>
```

`formatearFechaCompleta` no admite parámetro para incluir el año, así que no se puede resolver
tocando esa función (es de plataforma, no de este formulario).

## Goals / Non-Goals

**Goals:**
- Agregar el año al string de fecha devuelto, solo cuando el año de esa fecha puntual sea distinto
  al año actual, sin modificar `formatearFechaCompleta` ni `formatearHora`.
- Mismo comportamiento y mismo nombre de función wrapper en los tres formularios, para minimizar
  divergencia (mismo criterio que ya se usó al clonar el panel completo en
  `ba-unificar-paneles-agenda-mistareas-detalleticket`).

**Non-Goals:**
- No se extrae a un módulo JS compartido entre formularios (JK3 no soporta eso, ver
  `jk3-javascript-conventions`); cada formulario mantiene su propia copia de la función wrapper,
  como ya es el patrón establecido en este repo.
- No se toca `formatearHora` ni el criterio de `esMismoDia`.

## Decisions

- **Wrapper local `formatearFechaConAnioSiCorresponde(fecha)` en cada `FORM_SCRIPTS.js`**, que
  llama a `formatearFechaCompleta(fecha)` e inserta el año (`new Date(fecha).getFullYear()`) solo
  si ese año es distinto a `new Date().getFullYear()`. Se reemplazan las dos invocaciones directas
  a `formatearFechaCompleta` dentro de `cargarInformacionAgenda` por esta función, siguiendo la
  convención del repo de encapsular en función propia en vez de inlinear la condición en el
  callsite. Alternativa descartada: modificar el helper de plataforma `formatearFechaCompleta` —
  no es código de este formulario, y cambiarlo afectaría a todo formulario que lo use, fuera del
  alcance de este change.
  - **Corrección durante implementación**: `formatearFechaCompleta` no devuelve solo la fecha —
    devuelve fecha y hora combinadas en un único string con separador `" · "` (ej.
    `"mié 24 oct · 15:00"`). Agregar el año al final del string (como se planteó originalmente)
    deja el resultado mal ordenado (`"mié 24 oct · 15:00 2018"`, confirmado en prueba en vivo por
    el desarrollador). El wrapper real busca ese separador con `indexOf(" · ")` e inserta el año
    justo antes (`"mié 24 oct 2018 · 15:00"`), con fallback a agregarlo al final si el separador no
    aparece en el string.
- **Mismo nombre de función en los tres formularios** (`formatearFechaConAnioSiCorresponde`), para
  que una futura corrección o QA cruzado entre los tres paneles sea directa de ubicar.

## Risks / Trade-offs

- [Tres copias de la misma función wrapper en tres formularios] → un bug encontrado después en uno
  no se corrige automáticamente en los otros dos; mitigación: verificar visualmente los tres
  paneles con una agenda de año distinto al actual antes de dar el change por terminado (ver
  `tasks.md`).
- [`formatearFechaCompleta` es un helper de plataforma sin definición visible en el VFS de ningún
  formulario] → no se puede inspeccionar su implementación exacta de antemano; en la práctica el
  helper devuelve fecha+hora combinadas con separador `" · "`, lo que obligó a corregir el diseño
  original (ver "Corrección durante implementación" arriba) — el wrapper ahora sí depende de ese
  separador conocido, con fallback a concatenar al final si no aparece, por si el formato cambiara.
