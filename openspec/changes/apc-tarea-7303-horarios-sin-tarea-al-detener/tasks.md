# Tasks

## 1. Procedure SET_DESCANSO_HORARIOS_DESA (DESARROLLO)

- [ ] 1.1 Extraer el DDL vigente de `SET_DESCANSO_HORARIOS_DESA` (`extract_ddl` de `jk3-CREAR`,
  envuelto en `SET TERM`) a `db-scripts/misTareas/rollback/set-descanso-horarios-sin-tarea-rollback.sql`,
  antes de aplicar nada. Verificar que el cuerpo tenga el bloque `ESTA_DESCANSO` + `INSERT` sin
  condición de pausa (el estado anterior al change).
- [ ] 1.2 Aplicar `db-scripts/misTareas/pendientes/set-descanso-horarios-sin-tarea.sql` (D1-D3 de
  `design.md`) según el flujo de `jkmate-apply` (ok explícito, `firebird-desarrollo`, parámetro
  `change`). Verificar con `extract_ddl` que el cuerpo nuevo quedó vigente y que la firma no cambió.
- [ ] 1.3 Probar en DESARROLLO los cuatro casos de `specs/misTareas/horarios-siempre-con-tarea/spec.md`
  con datos de un desarrollador de prueba: dos tareas en curso y se detiene una (no se inserta nada,
  `RESULTADO = 1`); única tarea con pausa (queda el descanso); descanso ya abierto (no se duplica);
  única tarea sin pausa (`RESULTADO = 0`, `MENSAJE`, horario y estado sin cambios). Verificar con
  `SELECT` sobre `HORARIOS_DESARROLLADORES` antes y después de cada caso que no aparece ningún
  registro nuevo con `COD_ASIGNACION_JK3 IS NULL`. Si hacen falta datos de prueba, van en
  `db-scripts/misTareas/datos-prueba/`.

## 2. misTareas: mostrar el rechazo del procedure

- [ ] 2.1 Tener montado `170421183-misTareas` (hoy no está en `JK3-ADA/Forms/`): tomarlo con
  `jkmate-form-checkout` y leer su `AGENTS.md`. Verificar que existe
  `eventos/170421183-17042411-CONTROL_FORM_17042411_CLICK.js` y que coincide con la versión del
  2026-12-14 citada en `design.md`.
- [ ] 2.2 En `CONTROL_FORM_17042411_CLICK.js`, función `cerrarHorarioYFinalizar`: el callback de éxito
  de `SET_DESCANSO_HORARIOS_DESA` valida la respuesta (vacía o `RESULTADO != 1` →
  `$("#modal-detener").hide()`, `BSAlert(MENSAJE || "No se pudo detener la tarea")`,
  `recargarTareas()`). Si `RESULTADO = 1`, sigue igual que hoy (D4). Escribir el evento completo y
  releerlo en frío contra el original: no se pierde código de la rama `modoFinalizarDirecto` ni de la
  pausa directa.
- [ ] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar con una lectura nueva de
  `form.html` que contiene la validación de `RESULTADO` en el handler de `CONTROL_FORM_17042411`.
- [ ] 2.4 Ampliar `playwright/specs/misTareas.spec.js`, junto a los tests de "Motivo de pausa"
  (~línea 334), con dos casos: (a) `SET_DESCANSO_HORARIOS_DESA` responde `RESULTADO = 0` con `MENSAJE`
  → se ve el `BSAlert` con ese texto y se recarga el tablero; (b) responde `RESULTADO = 1` → el modal
  se cierra sin aviso. Correr `npm test -- -g "misTareas"` y verificar que pasan los nuevos y los de
  regresión existentes (selector "Motivo de pausa", `modoFinalizarDirecto`).

## 3. Control horarios desarrolladores: regresión

- [ ] 3.1 Verificar que `abm/control_horarios_desarrolladores` (`btnAceptarFinalizar_CLICK`) sigue
  funcionando sin cambios de código. Correr `npm test -- -g "control_horarios_desarrolladores"` (smoke
  genérico de `playwright/formularios.json`) y verificar que al finalizar una tarea con motivo, sin
  otra en curso, queda abierto el descanso elegido y no se muestra ningún `BSAlert` vacío.

## 4. Limpieza de datos en producción (manual, fuera de DESARROLLO)

- [ ] 4.1 Revisar con el desarrollador los scripts de `db-scripts/misTareas/otras-bases/`
  (`t7303-prod-01-respaldo.sql` a `t7303-prod-04-revision-manual.sql`; criterio en `design.md`, D5) y
  dejar registrado en la tarea #7303 que se corren a mano en producción, solo después de que el SP
  corregido esté vigente ahí. Verificar que ningún script tenga caracteres fuera de `ISO8859_1`.
- [ ] 4.2 (Producción, a mano, cuando el SP esté vigente) Correr `t7303-prod-01-respaldo.sql`, pegar
  en la tarea #7303 el listado por clase y nota, correr `t7303-prod-02-eliminar-con-otra.sql` y
  verificar el control de cantidades antes del `COMMIT`. El desarrollador confirma el resultado; el
  agente no ejecuta nada en producción.
- [ ] 4.3 (Producción, a mano) Revisar con `t7303-prod-04-revision-manual.sql` los `SIN_OTRA` y los de
  nota no estándar, y decidir en la tarea #7303 qué se hace con cada grupo. Si hace falta tocarlos,
  agregar `t7303-prod-05-*.sql` con su respaldo. Verificar al final que
  `SELECT COUNT(*) FROM HORARIOS_DESARROLLADORES WHERE COD_ASIGNACION_JK3 IS NULL` da 0, o que los
  que quedan están justificados en la tarea.

## Testing automatizado (Playwright)

- `misTareas`: `npm test -- -g "misTareas"`. Cubre los casos nuevos de 2.4 y la regresión del selector
  "Motivo de pausa" y `modoFinalizarDirecto`.
- `control_horarios_desarrolladores`: `npm test -- -g "control_horarios_desarrolladores"` (smoke
  genérico; ya está en `playwright/formularios.json`).
- El comportamiento del procedure (1.3) se verifica con `SELECT` en DESARROLLO: Playwright no ve la BD.

## Workflow follow-up

- Archivar con `jkmate-archive`: sube a migraciones el `CREATE OR ALTER` de
  `SET_DESCANSO_HORARIOS_DESA` y envía `170421183-misTareas` si sigue tomado.
- La limpieza de producción (4.2-4.3) puede quedar pendiente al archivar si el SP todavía no llegó a
  producción. En ese caso, anotarlo en el comentario de cierre de la tarea.
