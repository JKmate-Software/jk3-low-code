# Tasks

> Bloqueado hasta que FirebirdMigraciones exponga los procesos de cada script en la consulta de
> pendientes del Repositorio (D6) y ClienteFlutterMigraciones tenga implementado y publicado el modo
> consola `--pendientes` con `--cod-proceso`, `--tabla` y `--sp` (changes propios en esos repos). Los
> nombres de argumentos, campos del JSON, SP y códigos de salida que usan estas tareas se toman de lo
> que quedó implementado allá (`docs/comandos-ejecucion.md` de ClienteFlutterMigraciones), no de D1 de
> design.md.

## 1. Prerrequisito y lógica común

- [x] 1.1 Confirmar en `ClienteFlutterMigraciones/docs/comandos-ejecucion.md` el contrato real de `--pendientes` (argumentos y filtros, esquema JSON, códigos de salida) y correrlo a mano con `CF_MIGRACIONES_EXE`/`CF_MIGRACIONES_CONEXION` del `.env`, sin filtros y con un `--sp` y un `--cod-proceso` reales, capturando stdout por `Start-Process` al scratchpad. Si difiere de D1, ajustar D1 y D2 de design.md. Verificar que el JSON trae `"modo": "pendientes"`, que `resumen.scriptsCoincidentes` ≤ `resumen.scriptsTotal` y que el código de salida es `0` o `2`.
- [x] 1.2 Crear `.claude/skills/_shared/migraciones-pendientes.md` con: invocación (D2) con y sin filtros, interpretación de cada código de salida, casos de herramienta no disponible (variables vacías, exe inexistente, sin JSON o versión vieja, precondición, transporte) con su línea de aviso, la repetición sin `--cod-proceso` ante `repositorio_sin_procesos` (D2), formato del aviso (D5), y la regla de solo consulta (aplicar desde la GUI). Verificar releyéndolo contra los requisitos "La consulta de pendientes va solo por ClienteFlutterMigraciones en modo consola", "La consulta admite filtros...", "Las migraciones pendientes solo se consultan" y "La herramienta no disponible nunca bloquea el ciclo".
- [x] 1.3 Mover a un archivo de `_shared/` la resolución de formularios → `COD_PROCESO_SISTEMA` del paso 7.3 de `.claude/skills/jkmate-archive/SKILL.md` y dejar ese paso referenciándolo, sin cambiar su comportamiento (D3). Antes, revisar las modificaciones sin commitear que ya tiene ese archivo para no pisarlas. Verificar releyendo el paso 7.3 contra el requisito "Procesos de los formularios del change" de `flujo-agente/migracion-change-archivado`.
- [x] 1.4 Derivación de tablas y SPs (D3): reutilizar `jkmate-archive/scripts/objetos-del-change.ps1` (si admite una lista de archivos o `pendientes/`) o `jkmate-apply/scripts/partir-sql.ps1`, sin escribir un parser nuevo; si hace falta un parámetro nuevo en el script reutilizado, agregarlo sin cambiar su salida actual. Documentar en `_shared/migraciones-pendientes.md` cómo se arman `--cod-proceso`, `--tabla` y `--sp`, cómo se muestran y cómo se corrigen. Verificar corriéndolo sobre `db-scripts/LibroBanco/pendientes/alterar-proc-libro-bancos-acotar-por-fecha.sql` (debe dar el procedure y, con la carpeta montada o `PROCESOS_SISTEMAS`, el proceso de `LibroBanco`). Verificar contra el requisito "Los filtros se derivan del change y se muestran".

## 2. Enganche en los skills

- [x] 2.1 `.claude/skills/jkmate-explore/SKILL.md`: paso nuevo entre 2b y 3 que consulta según `_shared/migraciones-pendientes.md`, sin filtros salvo que el desarrollador indique formulario, tablas o SPs, y suma el aviso al brief, sin esperar respuesta; nada si la base está al día. Verificar contra el requisito "Aviso informativo al iniciar jkmate-explore".
- [x] 2.2 `.claude/skills/jkmate-propose/SKILL.md`: consulta sin filtros en el paso 1 y, después del paso 4, consulta con los filtros del change (D3); los coincidentes, los filtros usados y la recomendación de aplicar antes de implementar van en el paso 8 (Resultado). Verificar contra el requisito "jkmate-propose marca los pendientes que tocan el change".
- [x] 2.3 `.claude/skills/jkmate-apply/SKILL.md`, sección 3.2: antes de mostrar el grupo, consultar de nuevo (sin reutilizar resultados de la sesión) con los SPs y tablas del grupo y los procesos del change y, si hay coincidencias, incluir la alerta destacada en el mismo pedido de ok, aclarando que no cambia qué se confirma. Sin scripts en `pendientes/`, no consultar. Verificar contra el requisito "Alerta en jkmate-apply antes del ok de los scripts" y releyendo que 3.2 sigue cumpliendo "La ejecución requiere confirmación explícita del programador" de `flujo-agente/aplicacion-cambios-bd`.
- [x] 2.4 `README.md` ("Setup inicial"): mencionar que `--pendientes` usa las mismas variables y la misma sesión que `--subir`, y la versión mínima de ClienteFlutterMigraciones. Verificar que no se agregan variables nuevas a `.env.example`.
- [x] 2.5 `tools/setup-entorno.ps1`: subir `$CfmMinimo` a `1.3.0` (modo `--pendientes`) y ajustar sus mensajes y la mención en `README.md`. Verificar que el chequeo da OK con la versión instalada.

## 3. Verificación integral

- [x] 3.1 Con la base local atrasada (al menos un script pendiente en el repositorio): invocar `jkmate-explore` con una descripción libre y comprobar el aviso; invocar `jkmate-propose` sobre un change de prueba cuyo script en `pendientes/` toque un objeto de un script pendiente y comprobar la marca; invocar `jkmate-apply` hasta el pedido de ok (sin darlo) y comprobar la alerta. En propose y apply, comprobar que los filtros mostrados son los del change, que solo aparecen los coincidentes y que el total coincide con la consulta sin filtros; corregir un filtro (sacar el proceso) y comprobar que la consulta se repite. Anotar en esta task los `CodScript` y filtros usados.
  - 2026-11-10, conexión `OFICINA`: pendiente `CodScript 10` (`PRV_PRUEBA_MIGRACION_ARCHIVE`, proceso `1008010179`). Fixture fuera del repo (`db-scripts/LibroBanco/pendientes/prueba-pendientes.sql` en el scratchpad, nunca aplicado) con `CREATE OR ALTER PROCEDURE PRV_PRUEBA_MIGRACION_ARCHIVE`. Explore y propose al arrancar: sin filtros → código 0, 1 de 1, `motivo` null. Propose 4b y apply 3.2: `--cod-proceso=1008010179 --sp=PRV_PRUEBA_MIGRACION_ARCHIVE` (proceso por `PROCESOS_SISTEMAS`, LibroBanco no montado) → 0, 1 de 1, `motivo: sp`. Sin el proceso: `--sp` solo → 0, `motivo: sp`. Solo proceso → `motivo: proceso`. Filtro ajeno `--sp=PROC_LIBRO_BANCOS` → 2, 0 de 1 (en apply, línea con el total). Pasos seguidos a mano según los SKILL.md, sin invocar los skills completos.
- [x] 3.2 Con la base al día (código `2`): comprobar que ninguno de los tres skills menciona las migraciones (salvo la línea de cantidad en `jkmate-apply` si corresponde).
  - 2026-11-10: tras aplicar `CodScript 10` desde la GUI en `OFICINA`, sin filtros y con `--cod-proceso=1008010179 --sp=PRV_PRUEBA_MIGRACION_ARCHIVE` → código 2, `scriptsTotal` 0: los tres skills no mencionan las migraciones (apply tampoco muestra la línea de cantidad, por ser 0). Confirmado por el desarrollador.
- [x] 3.3 Herramienta no disponible: vaciar temporalmente `CF_MIGRACIONES_CONEXION` en `.env` y comprobar que `jkmate-explore` informa una línea y sigue; restaurar el valor y verificar que la siguiente consulta vuelve a funcionar.
  - 2026-11-10: con `CF_MIGRACIONES_CONEXION=` vacío se detecta la variable faltante antes de invocar el exe (una línea, sin bloquear); `.env` restaurado byte a byte (hash igual) y la consulta siguiente vuelve a dar código 0. Extra: `--conexion=NO_EXISTE_X` → código 5, `conexion_inexistente`, etapa `precondiciones`.

## Workflow follow-up

- Archivar con `jkmate-archive` una vez verificadas las tasks (no hay DDL: el paso de migración no
  aplica).
- Sin formularios JK3 involucrados: no hay testing Playwright ni Claude in Chrome que agregar.
