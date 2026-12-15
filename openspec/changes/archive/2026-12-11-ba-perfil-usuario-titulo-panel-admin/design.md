## Context

`abm/perfil_usuario_tickets` (`JK3-ADA/Forms/170771190-perfil_usuario_tickets`) ya tiene los
controles de foto de perfil (`PERFIL_FOTO`, `PERFIL_MODAL_FOTO`) y un evento `FORM_onLoad.js`
existente. El formulario de referencia `abm/pruebaAdjuntos`
(`JK3-ADA/Forms/170421180-pruebaAdjuntos`) ya resolvió el mismo diseño de título + panel de datos,
con los controles `TITULO_PERFIL` (170772762) y `DATOS_PERSONALES_PANEL` (170772772, con hijos
`DATOS_PERSONALES_NOMBRE` 170772773, `DATOS_PERSONALES_ALIAS` 170772774,
`DATOS_PERSONALES_EMAIL` 170772775, `DATOS_PERSONALES_TELEFONO` 170772776), pero sin datos reales
cargados.

`misTareas/icono-perfil-condicional-admin` (capability ya archivada, formulario `abm/misTareas`)
confirma que el criterio de admin usado en el resto del sistema es `_usuario.ES_ADMIN === 1`.

La ubicación de la opción "Perfil" en el menú no se identificó: no aparece en ningún `eventos/*.js`
de los 20 formularios actualmente checkouteados en `JK3-ADA/Forms/` (ver proposal.md - Impact), por
lo que probablemente vive en una plantilla/layout general fuera del alcance de "formulario
individual", o en un objeto que todavía no está checkouteado en esta instancia.

## Goals / Non-Goals

**Goals:**
- Replicar el control de título y el panel de datos de `pruebaAdjuntos` en
  `perfil_usuario_tickets`, pero con datos reales (a diferencia del prototipo).
- Definir el contrato del SP/webservice nuevo que alimenta el panel.
- Dejar un procedimiento claro para localizar y condicionar la entrada de menú "Perfil".

**Non-Goals:**
- No se diseña ni se toca la lógica de carga/recorte de foto (`PERFIL_FOTO`/`PERFIL_MODAL_FOTO`).
- No se decide todavía el mecanismo técnico exacto para ocultar la entrada de menú (control
  condicional vs. JS de layout) hasta localizarla — ver Open Questions.

## Decisions

### Nombre y contrato del SP nuevo
`PROC_GET_DATOS_PERFIL_USUARIO` (29 caracteres, dentro del límite de 31 de Firebird 3) — prefijo
`PROC_GET_` por ser consulta simple de un solo registro (convención `firebird-conventions`).
Recibe `P_COD_USUARIO INTEGER` y devuelve `NOMBRE`, `ALIAS`, `EMAIL`, `TELEFONO`, más el contrato
estándar `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)` (es invocado directamente por el
webservice, no por otro SP). Alternativa descartada: extender `PROC_GET_PERFIL_USUARIO_ACTUAL` —
se descarta porque el Fuera de alcance de la tarea original pide expresamente no tocarlo, y porque
mezclaría dos panels con ciclos de cambio distintos (foto vs. datos personales) en un mismo
contrato.

**Revisión durante la implementación** (a pedido del desarrollador, evolución del contrato en 3
pasos sobre la misma base aplicada):
1. Primera versión: `NOMBRE` salía de `COALESCE(ALIAS, NOMBRE)` y, si `USUARIOS.COD_CLIENTE` no
   era null, de `CLIENTES.NOMBRE` — bug reportado (alias tapando el nombre real; razón social de
   `CLIENTES` en vez del nombre de la persona).
2. Fix: `NOMBRE` pasa a salir siempre de `USUARIOS.NOMBRE` directo, sin ningún fallback.
3. Ajuste final: se agrega `P_COD_CLIENTE INTEGER` **opcional** (sentinel `0`, nunca `NULL` —
   convención ya usada en el repo para parámetros opcionales de `WebserviceJKMT`, ver
   `project_webservicejkmt_descarta_claves_null`). Si el llamador pasa un `COD_CLIENTE > 0`,
   `NOMBRE`/`EMAIL`/`TELEFONO` salen de `CLIENTES` para ese cliente puntual (nombre real de
   persona, no de `USUARIOS`). Si pasa `0` (o no lo pasa), el comportamiento es el del paso 2:
   datos directos de `USUARIOS`, con `TELEFONO` de `EMPLEADOS` cuando el usuario es personal
   interno (`COD_EMPLEADO > 0` — también corregido para no entrar con `COD_EMPLEADO = 0`). El JS
   de `FORM_onLoad.js` manda siempre `P_COD_CLIENTE: _usuario.COD_CLIENTE || 0`.

### Webservice y evento
Se crea con `crear_webservice_desde_procedure(nombreProcedure: "PROC_GET_DATOS_PERFIL_USUARIO")` —
naming sin prefijo, igual al SP (convención `jk3-javascript-conventions`). Se linkea al formulario
y se agrega su invocación al `FORM_onLoad.js` **ya existente** (no se crea un evento nuevo), vía
`WebserviceJKMT.Ejecutar()`, para no duplicar lógica de inicialización del formulario.

### Reutilizar controles de pruebaAdjuntos, no clonarlos 1:1 por ID
`pruebaAdjuntos` es un formulario de prototipo/prueba — sus controles (`TITULO_PERFIL`,
`DATOS_PERSONALES_PANEL` y los 4 campos) se recrean en `perfil_usuario_tickets` con
`crear_control` usando el mismo texto/tipo/layout (`RESPONSIVE` con clases Bootstrap, nunca anchos
fijos), pero con IDs propios del formulario destino — los controles de JK3 no son compartibles
entre formularios.

### Ubicación de la opción "Perfil" en el menú: investigada, pero NO se restringe
Se localizó en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
`crearListadoTiposReclamosMenu()` (dos lugares: sidebar reducido de `propioLimitado` y sidebar
completo). **Corrección sobre el pedido original** (aclarado por el desarrollador durante la
implementación, tras ver la primera versión restringida): no hay que restringir el acceso al
formulario ni la opción de menú — todo usuario puede entrar a ver/editar sus propios datos. Lo que
sí se restringe por rol es la sección "Foto de perfil" dentro del formulario (ver capability
`foto-perfil-solo-admin`), con el mismo criterio `_usuario.ES_ADMIN === 1` que ya usa
`abm/misTareas`, aplicado en `FORM_onLoad.js` (oculta `#PERFIL_FOTO` con `d-none` y no registra sus
listeners ni invoca `cargarPerfilUsuarioActual()` cuando el usuario no es admin).

## Risks / Trade-offs

- [La entrada de menú "Perfil" puede vivir en un objeto fuera del alcance de "formulario
  Low-Code" (p. ej. layout .NET del shell)] → Mitigación: la tarea de investigación es el primer
  paso de `tasks.md`; si se confirma que está fuera del alcance de las tools MCP de JK3, se vuelve
  a consultar al desarrollador antes de tocar código fuera de este repo/alcance.
- [Nombre del SP cerca del límite de 31 caracteres] → Mitigación: ya verificado (29 caracteres),
  sin margen para sufijos adicionales si se necesitara una variante.
- [Dato sensible (email/teléfono) expuesto a cualquier usuario logueado en su propio perfil] →
  Mitigación: el SP filtra siempre por el `COD_USUARIO` del usuario autenticado (nunca un
  parámetro arbitrario), igual que ya hace `PROC_GET_PERFIL_USUARIO_ACTUAL`.

## Open Questions

- ¿Dónde vive exactamente la entrada de menú "Perfil" y qué mecanismo (control condicional, JS de
  layout, tabla de menú) determina su visibilidad? No cambia el contrato de las specs (que solo
  exigen "visible solo si ES_ADMIN === 1"), pero sí determina qué tools/archivos tocar en
  `tasks.md` — se resuelve como primer paso de implementación.
