**Tarea JKmate:** #6020 -- Bloquear con aviso mover la tarea de descanso activa fuera de EN_CURSO en misTareas

## Why

En `170421183-misTareas`, cuando la tarea `EN_CURSO` es de descanso (`ES_DESCANSO` verdadero) y el
desarrollador la arrastra a otra columna, hoy se abre el mismo `modal-detener` que se usa para sacar
una tarea de trabajo -- incluyendo, si es la única activa, el selector obligatorio "Motivo de pausa"
que resolvió `forzar-descanso-al-finalizar-unica-tarea`. Ese flujo no tiene sentido para un descanso:
no existe "reemplazar un descanso por otro descanso". La regla real es que para salir de un descanso
hay que iniciar una tarea de trabajo llevándola a `EN_CURSO`, no mover la tarea de descanso misma.

## What Changes

- En el handler `onEnd` del Sortable de `170421183-FORM_SCRIPTS.js` (bloque "CASO 1: sacar tarea de
  EN_CURSO hacia otra columna"), cuando la tarea arrastrada tiene `ES_DESCANSO` verdadero
  (`window.tareasMap[idTareaArrastrada].ES_DESCANSO`), bloquear el movimiento antes de abrir
  `modal-detener`.
- Mostrar un `BSNotify` de advertencia ("Siempre debe haber una tarea activa. Inicia otra tarea antes
  de salir del descanso.") y devolver la tarjeta a la columna `EN_CURSO` sin persistir ningún cambio.
- No se invoca `SET_DESCANSO_HORARIOS_DESA` ni ningún otro webservice de cambio de estado en ese
  intento bloqueado.
- El comportamiento de sacar una tarea de TRABAJO de `EN_CURSO` (única activa o no) no cambia -- sigue
  gobernado por `forzar-descanso-al-finalizar-unica-tarea`.

## Capabilities

### New Capabilities
- `misTareas/bloqueo-mover-descanso-activo`: bloquea con aviso el intento de mover fuera de
  `EN_CURSO` una tarea de descanso activa, sin abrir `modal-detener`.

### Modified Capabilities
(sin cambios de requirements en capabilities existentes -- `forzar-descanso-al-finalizar-unica-tarea`
sigue aplicando solo a tareas de trabajo, sin modificación de su contrato)

## Impact

- Código/formulario afectado: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`,
  handler `onEnd` del Sortable, bloque "CASO 1: sacar tarea de EN_CURSO hacia otra columna" (línea
  ~687). Es un evento ya existente -- se edita el `.js` directo, sin tools MCP de estructura.
- Tools MCP: ninguna (no crea/modifica controles ni eventos nuevos).
- Cambios de BD: sin cambios de esquema. No requiere script en `db-scripts/`.
- Dependencias nuevas: ninguna -- no agrega webservice/browser/reporte.
