## Context

`modal-detener` ya es un punto de convergencia de tres comportamientos distintos sobre el mismo
handler `onEnd` del Sortable en `170421183-misTareas`: el modo "Detener" base, el bloqueo por
`misTareas/forzar-descanso-al-finalizar-unica-tarea` (fuerza elegir descanso si era la única tarea
activa) y el bloqueo total por `misTareas/bloqueo-mover-descanso-activo` (no deja sacar una tarea de
descanso de `EN_CURSO`). Este change agrega un cuarto modo ("Finalizar") sin tocar el JS de los otros
dos. Ver `proposal.md - Why` para la motivación.

Los IDs exactos del selector de porcentaje y del control de nota del modal no están confirmados
todavía (el brief de la tarea #6105 lo señala explícitamente) — se relevan al arrancar `apply`, antes
de tocar el JS.

## Goals / Non-Goals

**Goals:**
- Determinar en qué punto del flujo de `onEnd` conviene detectar "columna destino terminal + avance
  <100%" sin duplicar lógica ya resuelta por las otras dos capabilities.
- Dejar claro el orden de precedencia cuando varias condiciones podrían aplicar a la vez (p. ej.
  arrastrar la única tarea activa hacia una columna terminal).

**Non-Goals:**
- No se rediseña `modal-detener` como componente (sigue siendo el mismo modal, solo cambia texto/
  estado de sus controles).
- No se toca el selector "Motivo de pausa" ni su lógica de bloqueo (`forzar-descanso-al-finalizar-
  unica-tarea`).
- No se toca el bloqueo de mover una tarea de descanso activa (`bloqueo-mover-descanso-activo`).

## Decisions

- **Punto de detección**: evaluar "columna destino ∈ {Finalizada, Finaliza desarrollo} AND
  `window.tareasMap[idTareaArrastrada].AVANCE` < 100" en el mismo lugar del handler `onEnd` donde hoy
  se decide abrir `modal-detener`, antes de fijar los textos/estado de sus controles. Alternativa
  descartada: agregar un modal nuevo — el brief de la tarea pide explícitamente reusar
  `modal-detener`, y duplicar el modal duplicaría también la lógica de "Motivo de pausa" que ya vive
  ahí.
- **Precedencia con `bloqueo-mover-descanso-activo`**: ese bloqueo actúa primero y corta el flujo
  (vuelve la tarjeta a `EN_CURSO`, `BSNotify` de advertencia) antes de que `modal-detener` llegue a
  abrirse — no hay conflicto porque una tarea de descanso activa nunca llega a la rama de este change.
- **Precedencia con `forzar-descanso-al-finalizar-unica-tarea`**: ese requisito solo aplica al selector
  "Motivo de pausa" (independiente del selector de porcentaje). Ambos modos pueden coexistir en la
  misma apertura de `modal-detener` (p. ej. arrastrar la única tarea activa hacia "Finalizada"): el
  modal debe mostrar el botón "Finalizar" + porcentaje bloqueado en 100 **y**, si aplica, exigir
  "Motivo de pausa" antes de confirmar. Ninguno de los dos requisitos previos necesita modificarse
  para esto — son ortogonales (controles distintos del mismo modal).
- **Bloqueo del selector de porcentaje**: usar el mecanismo estándar de disabled de jQuery sobre el
  control ya existente (`.prop('disabled', true)` o equivalente del tipo de control real, a confirmar
  en apply), no ocultarlo — el requisito pide que quede visible.

## Risks / Trade-offs

- [Los IDs de porcentaje/nota no confirmados podrían no ser controles simples (p. ej. un `SELECT
  AJAX` con lógica propia de refresco)] → Mitigación: relevar el control real con
  `obtener_estado_formulario`/lectura de `form.html` antes de escribir el JS, como primera tarea de
  apply. Confirmado en apply: `txtPorcentajeAvance` es un `<input type="number">` simple (control
  PORCENTAJE), no requiere cambio estructural.
- [Forzar el valor a 100 antes de que el usuario confirme podría chocar con validación server-side
  que espere el AVANCE original en algún caso borde] → Mitigación: verificar en apply qué webservice
  procesa la confirmación y qué valor de AVANCE espera cuando el destino es una columna terminal.
  Confirmado en apply, ver Decisión "Persistencia del cierre..." abajo — el riesgo real no era de
  validación sino de que el mecanismo elegido inicialmente nunca escribía el AVANCE en absoluto.

## Decisión de apply: persistencia del cierre cuando el origen no es EN_CURSO

Al implementar el CASO 3 (arrastre desde una columna que no es `EN_CURSO`) surgió un problema no
anticipado en la propuesta original: la tarea arrastrada, al no venir de `EN_CURSO`, no tiene ningún
registro abierto en `HORARIOS_DESARROLLADORES` — que es donde realmente vive `PORCENTAJE_FIN`/
`NOTA_FIN`. Dos opciones se evaluaron:

1. **(Elegida en una primera vuelta, descartada tras prueba real)** Persistir con
   `SET_ORDEN_KANBAN_ASIGNACION` (el mismo webservice que ya usaba el movimiento directo entre
   columnas antes de este change) — solo cambia `ESTADO_ASIGNACION`, nunca toca
   `HORARIOS_DESARROLLADORES`. El desarrollador confirmó manualmente que el porcentaje forzado a 100
   en el modal **no quedaba guardado** con este enfoque.
2. **(Elegida finalmente)** Antes de cerrar, iniciar la tarea con `SET_TAREA_HORARIOS_DESA` (el mismo
   webservice que usa "Iniciar tarea" en el modal `modal-iniciar`, con `COD_HORARIOS_DESARROLLADORES:
   -1` para no reemplazar ninguna tarea activa existente), y recién con el
   `COD_HORARIOS_DESARROLLADORES` recién creado (vía `GET_ACTUAL_HORARIOS_DES`) cerrarla con
   `SET_DESCANSO_HORARIOS_DESA` — el mismo mecanismo de cierre que ya usa el caso de origen
   `EN_CURSO`. La ventana en la que la tarea queda "activa" es interna (nunca se recarga el tablero
   entre el inicio y el cierre), así que no llega a mostrarse como una tarjeta en `EN_CURSO`.

Implementado en `CONTROL_FORM_17042411_CLICK.js` — la lógica de cierre (`GET_ACTUAL_HORARIOS_DES` +
`SET_DESCANSO_HORARIOS_DESA`) se extrajo a una función compartida (`cerrarHorarioYFinalizar`) que usan
tanto el caso `EN_CURSO` (horario ya activo) como el caso "Finalizar directo" (recién iniciado).
