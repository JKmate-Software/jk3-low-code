## 1. Base de datos

- [x] 1.1 Escribir el script `ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` (ver design.md,
      Decisión 1) en `db-scripts/misTareas/pendientes/ordenar-archivados-por-fecha.sql`, agregando
      el `CASE WHEN F.ESTADO_ASIGNACION = 'ARCHIVADO' THEN NULL ELSE ... END` sobre
      `ORDEN_KANBAN`/`FECHA_COMPROMISO`/`PRIORIDAD` en el `ORDER BY`, sin tocar ninguna otra parte
      del procedure. Verificar completitud copiando el DDL actual completo
      (`extract_ddl(type: procedure, name: GET_ASIGNACION_DESARROLLADORES)`) y modificando
      únicamente el `ORDER BY`.
      **No ejecutar el script** -- queda pendiente de confirmación explícita del desarrollador (ver
      `db-scripts/README.md`); recién tras esa confirmación se corre y se mueve a
      `db-scripts/misTareas/aplicados/<AAAAMMDD>-ordenar-archivados-por-fecha.sql`.

## 2. Frontend (JS de evento existente)

- [x] 2.1 Editar `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`: reemplazar
      el cuerpo comentado del `change` de `#CONTROL_FORM_170422489` (línea ~237) por una llamada a
      `recargarTareas()`. No usar `crear_evento_control` (es código de un evento ya existente, se
      edita el `.js` directo por excepción de `CLAUDE.md`). Verificar leyendo el archivo tras el
      guardado y confirmando que el listener ya no tiene el cuerpo comentado.
- [x] 2.2 (Opcional, solo si se tocó algún control) Llamar a `compilar_y_previsualizar` y verificar
      `exitoso: true` -- no aplica si 2.1 fue el único cambio, porque no se creó/modificó ningún
      control ni columna de grilla. **Corrección tras prueba real**: sí hizo falta -- pese a que
      2.1 fue una edición de JS de un evento ya existente, el navegador seguía sirviendo el
      handler viejo (comentado) hasta compilar; `compilar_y_previsualizar` deja explícito en su
      descripción que también aplica a cambios de eventos, no solo de controles/columnas.
      Compilado (`exitoso: true`) el 2026-09-24.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/misTareas.spec.js` (crear si no existe, siguiendo el patrón de otras
      specs de `playwright/specs/`), agregar un caso que: abra el modal de Archivados, capture el
      orden inicial de `GRID_ARCHIVADOS` (debe venir por `FECHA_HORA_CREA` descendente), cambie el
      select `CONTROL_FORM_170422489` a "Mas antiguos" y verifique que el orden de
      `GRID_ARCHIVADOS` se invierte (ahora ascendente por `FECHA_HORA_CREA`).
      **Este script SOLO se ejecuta después de que el script de la tarea 1.1 haya sido aplicado por
      el desarrollador** -- antes de eso el `ORDER BY` no está corregido y el caso fallaría contra
      datos con `ORDEN_KANBAN`/`FECHA_COMPROMISO` residuales.
      **Corrido y en verde (2026-09-24)** contra la instancia `CREAR` (script de 1.1 ya aplicado,
      formulario ya compilado tras 2.2). Se ajustó la verificación de orden en el DOM de
      `GRID_ARCHIVADOS` para comparar solo la primera página (la grilla pagina client-side, 10
      filas) contra un prefijo del orden esperado, en vez de la lista completa. Además se
      eliminaron del spec 4 tests preexistentes que creaban tareas nuevas con fecha de compromiso
      en cada corrida (pedido explícito del desarrollador -- ensuciaban la instancia real en cada
      ejecución): "alta de tarea con fecha de compromiso...", "la card de una tarea nueva refleja
      el color de compromiso...", "editar tarea existente cambiando la fecha de compromiso..." y
      "una tarea nueva con fecha de compromiso muy próxima/vencida...". Nota aparte: el test de
      regresión preexistente "las tareas de la sección Archivados nunca reciben ORDEN_KANBAN seguía
      en rojo por datos archivados residuales de corridas previas (ORDEN_KANBAN no se resetea al
      archivar -- comportamiento documentado como Non-Goal en design.md) -- no es una regresión de
      este change, queda fuera de alcance.

## 4. Verificación manual

- [x] 4.1 Con el script de la tarea 1.1 ya aplicado: abrir el tablero Kanban de `misTareas` antes y
      después de interactuar con el select de Archivados, y confirmar (captura o descripción
      explícita del desarrollador) que el orden de las columnas activas no cambió -- cubre lo que
      Playwright no ejercita (comparación visual del Kanban de fondo). **Confirmado por el
      desarrollador** (2026-09-24): el orden del Kanban no cambió.
