## Context

Ver `proposal.md` - Why. El formulario `dashboardTicketsCliente` ya tiene un bloque persistente
"Novedades y noticias" (`CONTROL_FORM_1704231`, capability `dashboardTicketsCliente/accesos-rapidos`)
que no se toca. Este change agrega un elemento distinto (modal de onboarding, disparo único por
login) en el mismo formulario. No hay backend/BD involucrados: todo el estado de "ya la vi" vive del
lado cliente, dentro del navegador del usuario logueado.

## Goals / Non-Goals

**Goals:**
- Definir el mecanismo concreto para detectar "primera vez tras este login" sin tocar esquema de BD
  ni el formulario de login.
- Dejar claro qué controles/eventos se crean dentro de `dashboardTicketsCliente` y cómo interactúan.

**Non-Goals:**
- No se define el mecanismo para actualizar los links de YouTube de los slides 2 y 3 (fuera de
  alcance, ver `proposal.md`).
- No se toca el formulario de login (`loginAtencionTickets`/`loginclientes`) ni se agrega lógica ahí.

## Decisions

### Mecanismo de "primera vez tras login": `sessionStorage` con clave fija, sin depender de un token de sesión
Se evaluó usar una clave de `sessionStorage`/`localStorage` derivada de un identificador de sesión o
token de login (para que un nuevo login genere automáticamente una clave distinta), pero el cliente
JK3 no expone hoy al JS de eventos ningún identificador de sesión/login estable y accesible sin hacer
una llamada a servidor extra solo para este propósito -- agregar una sería sobre-ingeniería para un
requisito puramente de UX.

En su lugar, se usa `sessionStorage` (no `localStorage`) con una clave fija, ej.
`novedades_bienvenida_vista`, seteada en el evento `onClick` de "Omitir"/"Finalizar". `sessionStorage`
se limpia automáticamente cuando se cierra la pestaña/el navegador, lo cual ya cubre el caso de uso
real: un login nuevo en la práctica implica pasar de nuevo por la pantalla de login en una sesión de
navegador (pestaña) que, o bien es nueva, o bien tuvo un logout explícito.

Para el caso de logout explícito seguido de un nuevo login **en la misma pestaña** (sin cerrarla), se
depende de que el flujo de logout ya limpie el estado de sesión del cliente (comportamiento existente
del framework JK3, fuera del alcance de este change) -- si en la práctica esa limpieza no incluyera
`sessionStorage` y un tester detecta que la modal no reaparece tras un logout/login en la misma
pestaña, la corrección (agregar la limpieza puntual de esta clave al evento de logout) queda anotada
como tarea condicional en `tasks.md`, a confirmar durante la implementación viendo el comportamiento
real de la instancia.

**Alternativas consideradas:**
- *Flag en tabla de usuario (BD)*: descartado por sobre-ingeniería -- requiere DDL/columna nueva y
  script en `db-scripts/` para un requisito que la propia tarea de origen (#6052) delega
  explícitamente a un mecanismo simple del lado cliente.
- *`localStorage` con clave fija*: descartado porque persiste indefinidamente entre logins (no se
  limpia al cerrar pestaña ni con un logout que no la borre explícitamente), violando el criterio de
  "se muestra de nuevo en cada login".

### Estructura de controles: un único `MODAL` con contenido dinámico vía JS, no 3 sub-paneles
El carrusel se implementa con un solo control `MODAL` conteniendo un `HTMLBOX` (video), un control de
texto para título, uno para descripción y un indicador de dots -- el avance de slide actualiza esos
mismos controles vía JS (`$("#ID").html(...)`/`.val(...)`) en el `onClick` de "Siguiente", en vez de
crear 3 juegos de controles (uno por slide) y mostrar/ocultar. Menos controles para mantener y evita
tener que sincronizar 3 copias del mismo layout.

## Risks / Trade-offs

- [`sessionStorage` no se limpia en un logout que no lo espera] → Mitigación: verificar en
  implementación (tarea condicional en `tasks.md`); si el framework JK3 ya limpia el estado de cliente
  en logout, no hace falta ningún cambio adicional.
- [El mismo link de YouTube hardcodeado en los 3 slides puede resultar confuso para QA/usuario hasta
  que se reemplacen los links reales] → Mitigación: ya documentado como Fuera de alcance explícito en
  `proposal.md`, visible también en la propia tarea #6052.
