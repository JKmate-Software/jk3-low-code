## Context

Ver `proposal.md` - Why. El bloqueo de edición en modo Consulta se aplicaba hasta ahora con
`setTimeout` + selector jQuery disparado una sola vez desde `FORM_ONLOADRECORD.js`, sobre la
fila completa de `GRILLA_ESCANEOS` (incluyendo el ícono `#eye`). Ese mecanismo compite con el
redibujado de la grilla al abrir la pestaña Documentos: el `setTimeout` corre una vez, pero
filas nuevas o reconstruidas después de ese punto quedan sin el bloqueo aplicado.

## Goals / Non-Goals

**Goals:**
- Dejar el ícono "Ver documento" (`#eye`) siempre clickeable, sin importar `ABMForm.estado`.
- Mantener bloqueados en modo Consulta: celdas editables de la fila, ícono "Eliminar fila"
  (`#minus`) y el desplegable del combo "Tipo de documento".
- Que el bloqueo se aplique de forma confiable a cualquier fila existente en cualquier
  momento, no solo a las que existen en el instante del `setTimeout`.
- Dar feedback visual (opacidad reducida) en `#minus` cuando está bloqueado, para que no se
  perciba como un control activo.

**Non-Goals:**
- No se toca el bug de guardado de `GRILLA_ESCANEOS` (`SIS_INSERTAR_REGISTRO` /
  `FECHA_HORA_CARGA`) ni la posible pérdida de datos detectada durante las pruebas -- ver
  "Hallazgos aparte" en `tasks.md`, quedan fuera de este change.
- No se limpia el código inerte preexistente (`.prop('disabled')` sobre elementos `<i>` en
  `FORM_ONLOADRECORD.js`) -- no tiene efecto real en el navegador pero tampoco interfiere con
  el fix; tocarlo es un cambio no relacionado.

## Decisions

**Toggle de clase CSS en el contenedor en vez de bloqueo por fila vía `setTimeout`.**
`FORM_ONLOADRECORD.js` pasa a agregar/quitar la clase `grilla-solo-lectura` en el contenedor
de `GRILLA_ESCANEOS` según `ABMForm.estado`, y una regla `<style>` (inyectada una sola vez
desde `FORM_SCRIPTS.js`) aplica `pointer-events: none` a los elementos bloqueados de
cualquier fila descendiente de ese contenedor mientras la clase esté presente. Al ser una
regla CSS declarativa en vez de una manipulación puntual del DOM, se reaplica sola a
cualquier fila que exista en cualquier momento, sin depender de timing.

*Alternativa considerada y descartada*: acotar el selector jQuery original (que aplicaba
`pointer-events: none` a toda la fila) para que excluya `#eye`, manteniendo el mismo
mecanismo de `setTimeout`. Fue el primer intento de fix -- resolvió el reporte original
(`#eye` bloqueado) pero no el problema de fondo: seguía sin bloquear de forma confiable
`#minus` ni las celdas editables en la práctica, porque el `setTimeout` de una sola vez
seguía compitiendo con el redibujado de la grilla. Confirmado en vivo con Playwright
(`pointer-events` nunca pasaba a `none`, ni siquiera transitoriamente) y por el desarrollador
(el botón eliminar seguía disparando el diálogo de confirmación en modo Consulta).

**Selector de la regla `<style>` incluye `button`, no solo `input, select, textarea`.**
El combo "Tipo de documento" no es un `<select>` nativo sino un widget de búsqueda propio
(`<input>` + dos `<button>` desplegar/limpiar). Sin `button` en el selector, el desplegable
quedaba operable en modo Consulta pese a la clase `grilla-solo-lectura`. Agregado a pedido
del desarrollador tras probar el fix en vivo.

**`#eye` queda explícitamente excluido del bloqueo, en ambos mecanismos.** Es el requisito
central del change (`verDocumento()` no depende del estado del formulario) -- se excluye
tanto del selector de la nueva regla `<style>` como de cualquier lectura del bloque
preexistente `.prop('disabled')` que ya lo trataba aparte.

**`#minus` con `opacity: 0.65` mientras está bloqueado, `opacity: 1` en Edición.** Mismo tono
que usa el sistema para un botón deshabilitado (ej. "Cargar"). Alternativa descartada: dejar
el ícono con su apariencia normal aunque no responda al click -- el desarrollador lo probó en
vivo y pidió el cambio porque un ícono con aspecto "activo" que no responde es confuso para
el usuario.

## Risks / Trade-offs

- [La regla `<style>` es global a `GRILLA_ESCANEOS` dentro del formulario, no por fila
  individual] → Mitigado porque el propio contenedor con la clase `grilla-solo-lectura` es lo
  que scopea el bloqueo; no hay forma de que una fila quede en un estado mixto respecto a las
  demás.
- [Cambiar el mecanismo de bloqueo (de JS por fila a CSS por clase) es un cambio más amplio
  que el reportado originalmente] → Mitigado: verificado en vivo con Playwright que both el
  comportamiento nuevo (bloqueo confiable) y el explícitamente no tocado (`#eye` en ambos
  modos, `#minus`/combo en Edición) quedan cubiertos por los 4 casos de
  `playwright/specs/proveedores.spec.js` (4/4 passed).

## Migration Plan

- Edición directa de eventos ya existentes (`FORM_ONLOADRECORD.js`, `FORM_SCRIPTS.js`) -- no
  requiere tools MCP de estructura ni cambios de esquema de BD.
- Correr `compilar_y_previsualizar` después de guardar cada `.js` para que la instancia tome
  el cambio (corrido dos veces durante la implementación: tras el primer intento de fix y tras
  el rediseño final por clase CSS).
- Sin rollback especial: revertir el contenido de los dos `.js` a su versión anterior y volver
  a compilar alcanza, ya que no hay cambios de datos ni de dependencias asociados.
