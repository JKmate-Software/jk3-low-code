## 1. Base de datos

- [x] 1.1 Escribir el script en `db-scripts/misTareas/pendientes/relajar-validacion-archivado-cambiar-estado-asignacion.sql` con el `CREATE OR ALTER PROCEDURE CAMBIAR_ESTADO_ASIGNACION` completo, quitando el bloque que exige `V_ESTADO_ACTUAL = 'FINALIZADA'` para `P_NUEVO_ESTADO = 'ARCHIVADO'` (Decisión 2 de design.md), preservando el resto del procedure (validación de dueño, `UPDATE`, contrato `OK`/`RESULTADO`/`MENSAJE_ERROR`) sin cambios. Verificar: el script compila mentalmente contra el DDL actual documentado en `dependencias/webservices/CAMBIAR_ESTADO_ASIGNACION.md` y no cambia la firma del procedure.
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script contra la base (regla `CLAUDE.md` - Seguridad de datos). Tras la confirmación, ejecutarlo con `query_database` (o pedirle al desarrollador que lo corra si el agente no puede) y mover el archivo a `db-scripts/misTareas/aplicados/<AAAAMMDD>-relajar-validacion-archivado-cambiar-estado-asignacion.sql`.

## 2. Frontend

- [x] 2.1 Editar `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-17042395-CONTROL_FORM_17042395_CLICK.js` para leer `resultados[0]` (o `resultados` si ya es objeto plano) y verificar `RESULTADO === 1` antes de mostrar éxito: si `RESULTADO === 1`, mantener el flujo actual (`BSNotify` de éxito, ocultar `#modal-detalle-tarea`, `recargarTareas()`); si `RESULTADO === 0`, mostrar `BSNotify(resultados[0].MENSAJE_ERROR || "No se pudo archivar la tarea.", "danger")` sin ocultar el modal ni recargar. Verificar: lectura del archivo tras guardar confirma el chequeo de `RESULTADO` antes de cualquier `BSNotify` de éxito.
- [x] 2.2 Compilar con `compilar_y_previsualizar` tras el cambio del evento (obligatorio incluso al editar el `.js` de un evento ya existente) y confirmar `exitoso: true`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar casos en `playwright/specs/misTareas.spec.js` (crear el archivo si no existe) cubriendo: (a) archivar una tarea propia en estado distinto de `FINALIZADA` desde el botón "Archivar" del modal de detalle y verificar que queda en `GRID_ARCHIVADOS`; (b) archivar una tarea ya `FINALIZADA` sigue funcionando sin regresiones.

## 4. Verificación manual

- [x] 4.1 Con el desarrollador: confirmar visualmente (captura o descripción explícita) que archivar una tarea en la columna "Finaliza desarrollo" ya no muestra el rechazo `"Solo puede archivar tareas finalizadas"` y la tarjeta desaparece del tablero y aparece en `GRID_ARCHIVADOS`.
