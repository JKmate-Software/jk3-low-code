# Relevamiento — fuentes extra de jk3-low-code

Se suman a las del paso 2 del skill `jkmate-client-report` del plugin.

- `db-scripts/<Formulario u objeto>/otras-bases/` del período: scripts sobre las bases del cliente
  fuera del flujo de `pendientes/` (correcciones de datos con tablas `TMP_`, ajustes,
  refacturaciones). Con su rollback sobre la base de producción, son correcciones ya corridas en
  producción. Los nombres de las bases del cliente están en su `preferencias.md`.
- `openspec/changes/**/sql-prod/` (changes viejos, archivados hasta el 23/11/2026): scripts aplicados
  directo en producción; su encabezado trae base, fecha y verificación.
- `tasks.md` de cada change: las tareas marcadas con "Hecho", "Resultado" o "corrida del
  desarrollador" registran la cifra real y la verificación en producción. Tienen prioridad sobre el
  `proposal.md` y sobre el texto de la tarea o del ticket.
