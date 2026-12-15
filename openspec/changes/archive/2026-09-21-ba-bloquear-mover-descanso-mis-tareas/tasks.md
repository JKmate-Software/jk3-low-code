## 1. Implementación

- [x] 1.1 [REVISADA, ver design.md - Decisión 1] En
      `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, dentro de `onMove`
      (no `onEnd`: el enfoque original en `onEnd` se descartó tras probarlo contra DESARROLLO, ver
      abajo), agregar la detección de tarea de descanso via
      `window.tareasMap[idArrastrada].ES_DESCANSO` cuando `sourceStatus === 'EN_CURSO' &&
      targetStatus !== 'EN_CURSO'` y, si es verdadero, cancelar el drop devolviendo `false` (sin
      invocar `recargarTareas()` ni ningún webservice), marcando
      `evt.dragged.dataset.descansoBloqueado = 'true'` para que `onEnd` sepa mostrar el aviso.
      Verificación: lectura del diff - el `return false` ocurre antes de cualquier mutación de DOM o
      llamada a webservice, y Sortable nunca mueve el nodo real.
- [x] 1.2 [REVISADA, ver design.md - Decisión 4 obsoleta] Ya no hace falta reinsertar la tarjeta:
      al cancelar el drop en `onMove`, Sortable nunca la mueve del DOM de `EN_CURSO`, así que
      "volver visualmente a EN_CURSO" queda resuelto por construcción (motivo del cambio: revertir
      en `onEnd` con `evt.from.insertBefore(...)` dejaba los contadores de `EN_CURSO`/columna
      destino invertidos, por una carrera con `onAdd`/`actualizarContadores()` bajo
      `animation: 150` - reproducido y confirmado contra DESARROLLO). Verificación: Testing con
      Claude in Chrome (ítem 3.1).
- [x] 1.3 En `onEnd`, cuando `sourceStatus === targetStatus` (el caso donde `onMove` ya canceló el
      drop) y `evt.item.dataset.descansoBloqueado === 'true'`, mostrar
      `BSNotify("Siempre debe haber una tarea activa. Inicia otra tarea antes de salir del
      descanso.", "warning")`, reutilizando el patrón ya usado en el archivo (ej. línea ~1057).
      Verificación: Testing con Claude in Chrome (ítem 3.1).

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/misTareas.spec.js`, agregar un caso que arrastre la única tarea de
      descanso activa en `EN_CURSO` hacia otra columna y verifique: la tarjeta permanece/vuelve a
      `EN_CURSO`, aparece el `BSNotify` de advertencia, y `modal-detener` no se abre (cubre los dos
      primeros escenarios de `specs/misTareas/bloqueo-mover-descanso-activo/spec.md`).
- [x] 2.2 En el mismo archivo, agregar un caso de regresión que confirme que sacar la única tarea de
      TRABAJO de `EN_CURSO` sigue abriendo `modal-detener` con el selector "Motivo de pausa"
      obligatorio, sin cambios respecto del comportamiento actual (cubre el requirement "Sacar una
      tarea de trabajo de EN_CURSO no cambia").

## 3. Testing con Claude in Chrome

- [x] 3.1 Contra la instancia DESARROLLO, reproducido manualmente el caso reportado en la tarea
      JKmate #6020: iniciar una tarea de descanso (única activa en `EN_CURSO`) y arrastrarla a otra
      columna. Confirmado que la tarjeta vuelve a `EN_CURSO`, que se muestra el aviso, y que los
      contadores de `EN_CURSO`/columna destino quedan correctos (bug encontrado y corregido durante
      esta misma sesión - ver design.md, Decisión 1 y 1.b). El bloqueo ocurre en `onMove` antes de
      llegar a la lógica que invoca `SET_DESCANSO_HORARIOS_DESA`, así que esa llamada no se dispara
      por construcción. Confirmación explícita del desarrollador: "quedo bien ahora".
