## 1. Investigación previa

- [x] 1.1 Ubicar en `JK3-ADA/Forms/<codProceso>-detalle_ticket_interno/` el control/evento que pinta
  el panel de tareas asociadas y el botón "ver" (leer `AGENTS.md` del formulario antes de tocar nada)
  y verificar que el archivo `.js` del evento exista en `eventos/`.
  Formulario: `JK3-ADA/Forms/170421176-detalleTicketInterno/`. Evento: función `recargarTareas()` en
  `eventos/170421176-FORM_SCRIPTS.js` (líneas ~1210-1227), que llama a `PROC_GET_TAREAS_ASOCIADAS` y
  arma `el.BTN_VER` con el link "ver".
- [x] 1.2 Extraer el DDL actual de `PROC_GET_TAREAS_ASOCIADAS` (`extract_ddl`) y confirmar el JOIN
  contra `USUARIOS` responsable de la duplicación, siguiendo el mismo patrón ya diagnosticado en
  `PROC_GET_MENSAJES_ASIGNACION`.
  Confirmado: `LEFT JOIN USUARIOS US ON US.COD_DESARROLLADOR = A.COD_DESARROLLADOR` multiplica filas
  cuando hay más de un `USUARIOS` con el mismo `COD_DESARROLLADOR` — mismo patrón que el antecedente
  (`db-scripts/misTareas/aplicados/20261103-fix-join-usuarios-mensajes-asignacion.sql`), salvo que acá
  no hay `COD_USUARIO` disponible en `ASIGNACION_JK3` para unir por fila puntual (ahí se usa un
  subquery correlacionado `FIRST 1` en vez de cambiar la clave del JOIN).
- [x] 1.3 Correr `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN := 'PROC_GET_TAREAS_ASOCIADAS')` vía
  `query_database` y, si aparece algún consumidor además de `detalleTicketInterno`, agregarlo a la
  sección `Impact` de `proposal.md` con su riesgo (ver `design.md` - Decisions).
  Aparecen también `abm/misTareas` y `abm/pruebaAdjuntos` — documentado en `proposal.md` - Impact,
  riesgo bajo (no cambia columnas de salida).

## 2. Corrección de PROC_GET_TAREAS_ASOCIADAS

- [x] 2.1 Escribir el script de corrección del procedure en
  `db-scripts/detalle_ticket_interno/pendientes/corregir-duplicados-proc-get-tareas-asociadas.sql`,
  garantizando una única fila por `COD_ASIGNACION_JK3` sin cambiar las columnas de salida existentes
  (ver `design.md` - Decisions).
  Nota: escrito en `db-scripts/detalleTicketInterno/pendientes/...sql` (camelCase) — es la carpeta real
  ya existente en disco (`db-scripts/README.md`: `<NombreFormulario>` tal cual el nombre del
  formulario), no `detalle_ticket_interno` (snake_case, que es la convención usada solo para capability
  paths de specs de OpenSpec). Enfoque: se saca el `LEFT JOIN USUARIOS` del query principal (causaba la
  multiplicación) y se reemplaza por un subquery correlacionado `FIRST 1 ... ORDER BY US.COD_USUARIO`
  para `RESPONSABLE`, ya que `ASIGNACION_JK3` no tiene `COD_USUARIO` propio para unir por fila puntual
  como hizo el antecedente de `PROC_GET_MENSAJES_ASIGNACION`.
- [x] 2.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script; tras la
  confirmación (y ejecución, si el agente puede correrlo vía `query_database`), mover el archivo a
  `db-scripts/detalle_ticket_interno/aplicados/AAAAMMDD-corregir-duplicados-proc-get-tareas-asociadas.sql`.
  El desarrollador corrió el script manualmente y confirmó que ya trae bien los registros. Archivo
  movido a `db-scripts/detalleTicketInterno/aplicados/20261103-corregir-duplicados-proc-get-tareas-asociadas.sql`.
- [x] 2.3 Verificar manualmente con `query_database` que `SELECT * FROM PROC_GET_TAREAS_ASOCIADAS(...)`
  para un ticket con un responsable que tenga múltiples registros de `USUARIOS` devuelve una única
  fila por `COD_ASIGNACION_JK3`.
  Verificado: `COD_DESARROLLADOR=100936` tiene 2 registros en `USUARIOS`; `SELECT ... FROM
  PROC_GET_TAREAS_ASOCIADAS(72211)` devuelve una única fila (`COD_ASIGNACION_JK3=5836`,
  `RESPONSABLE='Andres Pelaez'`).

## 3. Botón "ver" en pestaña nueva

- [x] 3.1 Editar directamente el `.js` del evento ya existente que renderiza el botón/link "ver" de
  una tarea asociada, agregando `target="_blank"` (sin usar `crear_evento_control` al ser un evento
  ya existente).
  Editado `eventos/170421176-FORM_SCRIPTS.js` línea 1226 (función `recargarTareas()`).
- [x] 3.2 Correr `compilar_y_previsualizar` y, tras `exitoso: true`, releer en frío el `form.html`
  buscando el control puntual para confirmar que el atributo `target="_blank"` quedó aplicado.
  `compilar_y_previsualizar(170421176)` → `exitoso: true`. El link se arma en JS (no es HTML estático
  del formulario), así que se releyó en frío el `.js` compilado y se confirmó `target="_blank"` en la
  línea del botón "ver", consistente con el resto de links `target="_blank"` ya existentes en el mismo
  archivo (líneas 1015, 1039, 1690, 1714).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear `playwright/specs/detalleTicketInterno.spec.js` cubriendo: (a) el
  listado de tareas asociadas no muestra `COD_ASIGNACION_JK3` repetidos para un ticket con tareas de
  un responsable con múltiples registros de `USUARIOS`; (b) el click en "ver" de una tarea abre una
  pestaña nueva (`page.waitForEvent('popup')`) y la página de `detalleTicketInterno` sigue intacta en
  la pestaña original.
  Agregado `test.describe('listado de tareas asociadas: sin duplicados y botón "ver" en pestaña
  nueva')` en `playwright/specs/detalleTicketInterno.spec.js` (entre los describe de "vincular tarea
  existente" y "vincular tarea nueva"): (a) usa el ticket real #72211 sin mockear
  `PROC_GET_TAREAS_ASOCIADAS` (mismo criterio que el resto del archivo para ese webservice) y
  verifica 1 sola fila `#D-5836`; (b) mockea `PROC_GET_TAREAS_ASOCIADAS` con una tarea propia y
  verifica `target="_blank"` + `page.waitForEvent('popup')` sin navegar la pestaña original.
  Pendiente: correr el spec contra la instancia real para confirmar que pasa (no ejecutado todavía,
  ver nota de progreso).

## 5. Verificación manual

- [x] 5.1 Confirmar con el desarrollador, con captura o descripción explícita de lo visto, que el
  listado de tareas asociadas de un ticket real ya no muestra duplicados y que el botón "ver" abre en
  pestaña nueva.
  Confirmado por el desarrollador: el listado ya trae bien los registros (sin duplicados) y el botón
  "ver" abre correctamente en pestaña nueva, probado contra la instancia real.
