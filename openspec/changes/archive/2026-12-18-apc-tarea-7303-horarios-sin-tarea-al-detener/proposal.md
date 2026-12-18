**Tarea JKmate:** #7303 -- Corregir SET_DESCANSO_HORARIOS_DESA: genera registros de horas sin tarea al detener una tarea con otra en curso, y limpiar los datos

# Proposal

## Why

Al detener una tarea en `170421183-misTareas` mientras queda otra en curso, `SET_DESCANSO_HORARIOS_DESA`
inserta en `HORARIOS_DESARROLLADORES` un registro abierto con `COD_ASIGNACION_JK3` en `NULL`. El SP,
después de cerrar el reloj de la tarea, solo mira si hay un **descanso** abierto. No tiene en cuenta
otras tareas en curso ni que `COD_ASIGNACION_JK3_PAUSA` puede llegar en `NULL`. Esos registros suman
miles de horas que no son trabajo real; la facturista ya los había marcado como sospechosos. El change
`20261015-ba-fix-descanso-activo-finalizar-directo` dejó este caso como Non-Goal porque no se conocía
otro camino que llegara a ese `INSERT`. Ahora sabemos que lo hay, y es el más común: detener una de
dos tareas en curso.

Estado medido en DESARROLLO el 2026-12-17: 318 registros sin tarea, 7 desarrolladores, desde el
2026-08-28. De ellos, 195 empezaron con otra tarea en curso (1 sigue abierto) y 123 no. Hay
4 registros con una `NOTA_FIN` que no es vacía ni la automática de pausa. La tarea, con datos al
2026-12-04, contaba 957: las cifras se vuelven a medir en producción antes de limpiar.

## What Changes

- `SET_DESCANSO_HORARIOS_DESA` (misma firma):
  - Inserta la pausa (`COD_ASIGNACION_JK3_PAUSA`) solo si, después de cerrar el reloj indicado, al
    desarrollador no le queda **ningún** horario abierto con tarea (ni tarea ni descanso). Hoy la
    inserta siempre que no haya un descanso abierto.
  - Si no le queda ninguno y `COD_ASIGNACION_JK3_PAUSA` llega en `NULL`, devuelve `RESULTADO = 0` y un
    `MENSAJE`, sin grabar nada (la validación corre antes de cualquier `UPDATE`).
  - En el camino exitoso devuelve `RESULTADO = 1` y `MENSAJE = ''`. Hoy devuelve siempre
    `RESULTADO = 0`.
- `eventos/170421183-17042411-CONTROL_FORM_17042411_CLICK.js` (botón "Detener"/"Finalizar" de
  `modal-detener`): el callback de éxito de `SET_DESCANSO_HORARIOS_DESA` muestra `MENSAJE` con
  `BSAlert` cuando `RESULTADO != 1`. Hoy no lee la respuesta.
- Limpieza de datos en producción, a mano y con scripts aparte (DML; las migraciones solo llevan DDL).
  Va después de aplicar el SP corregido:
  - respaldo y listado de los registros con `COD_ASIGNACION_JK3 IS NULL`, clasificados;
  - se eliminan los que empezaron con otra tarea en curso y tienen `NOTA_FIN` vacía o automática;
  - los que no tenían otra tarea en curso, y los de `NOTA_FIN` no estándar, se listan para revisión
    manual (decisión del desarrollador), sin tocarlos.

## Capabilities

### New Capabilities
- `misTareas/horarios-siempre-con-tarea`: detener una tarea nunca deja en `HORARIOS_DESARROLLADORES` un
  registro sin tarea. Se conserva la regla de que siempre hay una tarea o un descanso activo, y un
  pedido que la rompería se rechaza con un mensaje visible.

### Modified Capabilities
(ninguna: `misTareas/forzar-descanso-al-finalizar-unica-tarea` y
`misTareas/preservar-descanso-activo-finalizar-directo` no cambian de comportamiento)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-17042411-CONTROL_FORM_17042411_CLICK.js`
    (función `cerrarHorarioYFinalizar`): leer `RESULTADO`/`MENSAJE`. Hoy el formulario no está montado
    en esta instancia: hay que tomarlo antes de implementar (`jkmate-form-checkout`).
  - `abm/control_horarios_desarrolladores` (`FORM_SCRIPTS`, `btnAceptarFinalizar_CLICK`): sin cambios
    de código. Ya muestra `MENSAJE` cuando viene con texto y siempre manda el motivo de pausa.
- **Tools MCP**: ninguna estructural (no hay controles, columnas ni eventos nuevos). El JS de un evento
  existente se edita en `eventos/` y se cierra con `compilar_y_previsualizar`.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE SET_DESCANSO_HORARIOS_DESA`, sin cambio de firma.
  Script en `db-scripts/misTareas/pendientes/`, respaldo en `rollback/`. Sin cambios de esquema.
  Limpieza de datos de producción en `db-scripts/misTareas/otras-bases/` (se corre a mano, nunca en
  DESARROLLO por este flujo).
- **Dependencias**: sin cambios en `dependencias/dependencias.json`.
- **Consumidores de `SET_DESCANSO_HORARIOS_DESA`** (`JKMT_DONDE_SE_USA`, webservice homónimo). Cambia
  la lógica interna con la misma firma, así que el riesgo es MEDIO:
  - `abm/misTareas` (riesgo MEDIO): lo usa `CONTROL_FORM_17042411_CLICK`; la mención en `FORM_SCRIPTS`
    es solo un comentario. Con otra tarea en curso deja de crearse el registro sin tarea. Si el tablero
    está desactualizado y no queda nada en curso, ahora ve un aviso en lugar de un registro huérfano.
  - `abm/control_horarios_desarrolladores` (riesgo MEDIO): `btnAceptarFinalizar_CLICK` siempre manda
    `COD_ASIGNACION_JK3_PAUSA`. Cambio de comportamiento: si el desarrollador tiene otra tarea en curso
    al finalizar una, ya no se abre además un descanso con el motivo elegido. El motivo se ignora y la
    otra tarea sigue siendo la activa.
  - Ningún browser, reporte ni combo lo usa. Ninguno lee `RESULTADO`, así que pasar de 0 a 1 en el
    éxito no afecta a los consumidores actuales.
