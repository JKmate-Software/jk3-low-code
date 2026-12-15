## 1. Base de datos -- redactar el script (no ejecutar DDL directo)

- [x] 1.1 Escribir en `db-scripts/misTareas/pendientes/<fecha>-orden-kanban-asignacion.sql` el
  `ALTER TABLE ASIGNACION_JK3 ADD ORDEN_KANBAN INTEGER;` (nullable, sin backfill -- Decisión 4 de
  `design.md`). Verificar releyendo el script que no incluye ningún `UPDATE`/`INSERT` de backfill.
- [x] 1.2 En el mismo script, escribir el `CREATE OR ALTER PROCEDURE SET_ORDEN_KANBAN_ASIGNACION`
  (nombre y contrato `RESULTADO INTEGER`/`MENSAJE VARCHAR(300)` -- Decisión 1 de `design.md`) que recibe
  `COD_ASIGNACION_JK3`, estado destino (nullable -- si es `NULL` no cambia de columna) y posición destino, y
  aplica el algoritmo de reindexado contiguo con materialización perezosa de la Decisión 2, delegando el
  `UPDATE ESTADO_ASIGNACION` en `CAMBIAR_ESTADO_ASIGNACION` cuando corresponda cambio de columna (Decisión 3) y
  devolviendo el `ESTADO_ASIGNACION` efectivo resultante. Verificar releyendo el script que el procedure no usa
  `IN AUTONOMOUS TRANSACTION DO` ni captura excepciones con `WHEN ... DO` (regla de `firebird-conventions`, sin
  pedido explícito de excepción a esa regla).
- [x] 1.3 En el mismo script, escribir el `CREATE OR ALTER PROCEDURE SET_TAREA_HORARIOS_DESA` extendido para
  que, además del `UPDATE ASIGNACION_JK3 SET ESTADO_ASIGNACION = 'INICIADA'` incondicional ya existente al
  final del procedure (fija el estado de la tarea que arranca), asigne a esa fila el `ORDEN_KANBAN` más bajo
  de la columna `INICIADA` (reindexando esa columna si aplica materialización perezosa). **Nota:**
  `SET_INI_ASIGNACION` NO se toca -- se verificó (grep sobre `eventos/*.js` de `170421183-misTareas`) que
  ningún evento de este formulario lo invoca; extenderlo repetiría la suposición equivocada que causó el
  revert de BD del 2026-09-22 (`db-scripts/misTareas/aplicados/20260922-revertir-orden-kanban-asignacion.sql`).
  Verificar que el resto del procedure (el `UPDATE` condicional que cierra la tarea vieja vía
  `COD_HORARIOS_DESARROLLADORES`, el `INSERT` en `HORARIOS_DESARROLLADORES`) sigue intacto y que la nueva
  lógica corre en la misma transacción. `SET_TAREA_HORARIOS_DESA` también lo invoca
  `abm/control_horarios_desarrolladores` (`FORM_SCRIPTS`) -- mismo contrato, sin cambio de firma, riesgo
  bajo/medio ya documentado en `proposal.md` -- Impact, no requiere ajuste ahí.
- [x] 1.4 En el mismo script, escribir el `CREATE OR ALTER PROCEDURE SET_ASIGNACION_JK3` extendido para que la
  fila insertada (siempre `ESTADO_ASIGNACION = 'POR INICIAR'`) reciba el `ORDEN_KANBAN` más bajo de esa columna
  en la misma operación de alta. Verificar que el `INSERT` original y sus columnas no cambian, solo se agrega
  el cálculo de `ORDEN_KANBAN`.
- [x] 1.5 En el mismo script, escribir el `CREATE OR ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` extendido
  para sumar `ORDEN_KANBAN` al `SELECT`/`RETURNS`/`INTO` y al `ORDER BY` como `ORDEN_KANBAN ASC NULLS LAST`,
  ubicado después de `ES_ACTUAL`, `ORDEN`, `PRIORIDAD` y antes del desempate por `FECHA_HORA_CREA` (sin alterar
  esa jerarquía). Verificar releyendo el script que el resto del `SELECT`/`WHERE` queda idéntico al DDL actual
  relevado en la exploración.
- [x] 1.6 Mostrarle el script completo al desarrollador (texto, no ejecución) y esperar su confirmación
  explícita antes de aplicarlo -- incluir en el mensaje la advertencia ya documentada en `proposal.md` sobre la
  posible otra tarea en curso tocando estos mismos objetos, para que el desarrollador la confirme o descarte
  antes de aplicar.

## 2. Webservice del procedure nuevo

- [x] 2.1 Una vez aplicado el script de BD (con confirmación del desarrollador), crear el webservice para
  `SET_ORDEN_KANBAN_ASIGNACION` con `crear_webservice_desde_procedure`, y linkearlo a `170421183-misTareas` con
  `linkear_webservice_formulario` -- mostrar antes una tabla con el objeto detectado (nombre, parámetros,
  retorno) y esperar confirmación explícita del desarrollador antes de linkear (regla de dependencias
  faltantes del `AGENTS.md` del formulario). Verificar que `dependencias/dependencias.json` incluye la entrada
  nueva después de linkear.

## 3. Frontend -- persistencia de posición en el drag & drop

- [x] 3.1 En `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, extender el handler `onEnd`
  existente de la instancia `Sortable` por `.kanban-list` (línea ~887) **solo en dos de sus 4 ramas** (ver
  Decisión 5 de `design.md`): (a) `sourceStatus === targetStatus` (reorder dentro de la misma columna, hoy es
  no-op salvo el chequeo de `bloqueo-mover-descanso-activo`) y (b) el bloque final "CASO 3: MOVIMIENTO ENTRE
  OTRAS COLUMNAS" que ya llama a `cambiarEstadoTarea(idTareaArrastrada, targetStatus)`. **NO tocar** el CASO 1
  (`sourceStatus === 'EN_CURSO'`, abre el modal "Detener") ni el CASO 2 (`targetStatus === 'EN_CURSO'`, abre el
  modal "Iniciar tarea") -- fuera de alcance (CASO 2 ya queda cubierto a nivel de BD sin cambios de frontend).
  En ambas ramas tocadas, solo si el movimiento no fue bloqueado, calcular la posición destino resolviendo
  `evt.newIndex` contra el orden lógico completo de esa columna en `window.tareasMap` (no contra
  `evt.to.children` del DOM) y llamar a `SET_ORDEN_KANBAN_ASIGNACION` vía `WebserviceJKMT.Ejecutar()` (en (a)
  con `P_NUEVO_ESTADO: undefined`; en (b), reemplazando o complementando la llamada existente a
  `cambiarEstadoTarea`). Verificar releyendo el `.js` editado que la llamada queda después de la verificación
  de `bloqueo-mover-descanso-activo` y que no se usa `fetch`/`ajax` directo.
- [x] 3.2 Reordenar visualmente la columna afectada en el cliente con la respuesta del webservice, sin volver a
  llamar a `recargarTareas()` completo. Si el `ESTADO_ASIGNACION` efectivo devuelto difiere del estado de la
  columna donde se soltó la tarjeta (caso `AVANCE >= 100` forzando `FINALIZADA`, Decisión 3/riesgo de
  `design.md` -- solo aplica a la rama (b), CASO 3), mover la tarjeta a su columna real en el cliente.
  Verificado manualmente por el desarrollador.
- [x] 3.3 Verificar manualmente que el reordenamiento no rompe la contabilidad de `window.kanbanPaginacion`
  (`carga-progresiva-tablero-kanban`): arrastrar una tarjeta entre columnas con lotes pendientes en origen y/o
  destino y confirmar que los badges de conteo de ambas columnas quedan correctos después del drag (riesgo de
  orden de ejecución entre handlers documentado en `design.md`). Verificado manualmente por el desarrollador.
- [x] 3.4 Tras el lote de cambios de este grupo, llamar a `compilar_y_previsualizar(170421183)`, esperar
  `exitoso: true` -- confirmado (`compiladoExitosamente: true`). **Nota:** `form.html`/`form.json` no
  embeben el código de eventos de formulario (`FORM_SCRIPTS`) -- se verificó (grep de `Sortable(`,
  `codDesarrollador`, `WebserviceJKMT`, ninguno aparece ahí, ni siquiera código preexistente sin tocar) que
  son puro HTML/metadata de controles, no el texto del JS. Para este tipo de edición (evento ya existente,
  editado directo en `eventos/*.js` por excepción de `CLAUDE.md`) la verificación en frío es releer el
  propio `.js` persistido, que es la fuente de verdad -- ya releído tras la edición.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Agregar a `playwright/specs/misTareas.spec.js` un test que reordena una tarjeta dentro de la misma
  columna (drag a una posición intermedia), recarga la página y verifica que el orden se conserva.
- [x] 4.2 Agregar un test que mueve una tarjeta a otra columna en una posición intermedia y verifica, tras
  recargar, que queda en esa columna y en esa posición relativa.
- [x] 4.3 Agregar un test que crea una tarea nueva (o usa una recién creada por el fixture) y verifica que
  aparece primera en la columna `POR INICIAR`.
- [x] 4.4 Agregar un test que reanuda una tarea pausada (o reemplaza la tarea en curso por otra) desde el
  modal "Iniciar tarea" y verifica que la tarea que pasa a ser la `EN_CURSO` queda primera en la columna
  `INICIADA` la próxima vez que se consulta `GET_ASIGNACION_DESARROLLADORES`. **No** cubrir pausar la tarea
  en curso -- queda fuera de alcance de este change (ver `spec.md` -- "Fuera de alcance"). Implementado
  verificando `window.tareasMap[id].ORDEN_KANBAN === 0` (pasa por el mismo dato crudo del webservice sin
  depender del re-etiquetado visual a `EN_CURSO` que hace el cliente).
- [x] 4.5 Agregar un test de regresión que confirma que la sección Archivados mantiene su orden actual sin
  verse afectada por `ORDEN_KANBAN`. Implementado verificando que ninguna tarea `ARCHIVADO` en
  `window.tareasMap` tiene `ORDEN_KANBAN` asignado (ninguno de los procedures que escriben `ORDEN_KANBAN`
  toca esa columna, así que el `ORDER BY` nuevo es un no-op ahí -- prueba la causa, no solo el síntoma).
  **Hallazgo adicional:** el test preexistente de `carga-progresiva-tablero-kanban` ("...dispara
  CAMBIAR_ESTADO_ASIGNACION...") quedó desactualizado por el cambio de CASO 3 (ahora llama
  `SET_ORDEN_KANBAN_ASIGNACION`, no `CAMBIAR_ESTADO_ASIGNACION` directo) -- corregido en la misma edición
  para que siga pasando.

## 5. Testing con Claude in Chrome

- [x] 5.1 Ejercitar manualmente contra la instancia local el flujo completo de reemplazar la tarea en curso por
  otra (la que pasa a `INICIADA` debe quedar primera en esa columna) y el caso de avance 100% forzando
  `FINALIZADA` al soltar en otra columna -- casos difíciles de fijar de entrada en un spec versionado de
  Playwright sin antes confirmar el comportamiento real. Verificado manualmente por el desarrollador.

## 6. Corrección post-prueba manual: jerarquía de orden (Decisión 6 de design.md)

- [x] 6.1 Escribir en `db-scripts/misTareas/pendientes/20260923-orden-kanban-jerarquia-fecha-prioridad.sql` el
  `CREATE OR ALTER PROCEDURE` de `GET_ASIGNACION_DESARROLLADORES` con el `ORDER BY` corregido:
  `ORDEN_KANBAN ASC NULLS LAST` antes de `FECHA_COMPROMISO ASC NULLS LAST` y `PRIORIDAD DESC NULLS LAST`
  (invertida), sin alterar el resto del `SELECT`/`WHERE`. Verificado releyendo el script.
- [x] 6.2 En el mismo script, `SET_ORDEN_KANBAN_ASIGNACION` y `SET_TAREA_HORARIOS_DESA`: actualizar el criterio
  de materialización perezosa (de `PRIORIDAD ASC` a `FECHA_COMPROMISO ASC NULLS LAST, PRIORIDAD DESC NULLS
  LAST`), sin tocar el resto de la lógica de cada uno (reinsertar en la posición pedida sigue igual;
  reanudar/reemplazar sigue yendo siempre primera). Verificado releyendo el script.
- [x] 6.3 En el mismo script, reescribir `SET_ASIGNACION_JK3`: reemplazar el "shift +1 e insertar en 0" por el
  algoritmo de inserción por `FECHA_COMPROMISO`/`PRIORIDAD` relativo a las tarjetas existentes (recorridas en
  su `ORDEN_KANBAN` actual, nunca reordenadas entre sí). Verificado releyendo el script que el `INSERT`
  original no cambia, solo la lógica posterior de `ORDEN_KANBAN`.
- [x] 6.4 Mostrarle el script completo al desarrollador (texto, no ejecución) y esperar su confirmación
  explícita antes de aplicarlo -- aplicado y movido a `aplicados/20260923-orden-kanban-jerarquia-fecha-prioridad.sql`
  (confirmado releyendo `RDB$PROCEDURES` que `GET_ASIGNACION_DESARROLLADORES` ya contiene `PRIORIDAD DESC`).
- [x] 6.5 Una vez aplicado, verificado manualmente por el desarrollador ("ya funciona") que el reorden dentro
  de la misma columna persiste tras recargar. **Nota:** el síntoma reportado inicialmente ("no guarda el
  valor") resultó ser, al menos en parte, caché del navegador sirviendo el JS de antes de la edición del
  evento -- se resolvió con un refresh forzado, sin necesidad de cambiar código de nuevo.
- [x] 6.6 Revisar el test de Playwright "una tarea nueva aparece primera en la columna POR INICIAR" (4.3, en
  `playwright/specs/misTareas.spec.js`) -- ya no es válido tal cual con el nuevo algoritmo de inserción (una
  tarea nueva no siempre es primera); ajustado para fijar explícitamente `FECHA_COMPROMISO = '2020-01-01'`
  (garantiza ser la más "vencida"/próxima frente a cualquier dato real del tablero compartido) en vez de
  asumir "siempre primera" sin condición.
