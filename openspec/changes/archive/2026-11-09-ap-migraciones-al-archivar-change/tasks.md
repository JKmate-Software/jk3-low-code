# Tasks

> Bloqueado hasta que estén implementados FirebirdMigraciones `auditoria-cambios-por-change`
> (desplegado en DESARROLLO), mcpFirebird `contexto-sesion-change-y-login` y ClienteFlutterMigraciones
> `subida-cambios-modo-consola`. Los nombres de columnas, SP, flags, variables y códigos de salida que
> usan estas tareas se toman de lo que quedó implementado en esos repos, no de este documento.

## 1. Prerrequisitos y configuración

- [x] 1.1 Verificar en DESARROLLO, con un `SELECT` por `firebird-desarrollo`, que `DB_AUDITORIA_CAMBIOS.NOMBRE_CHANGE` existe y que existe `SPDB_ADOPTAR_CAMBIOS_CHANGE` (en `RDB$PROCEDURES`). Si quedaron con otros nombres, ajustar D3 y D4 de design.md.
- [x] 1.2 Agregar `CF_MIGRACIONES_EXE`, `CF_MIGRACIONES_CONEXION`, `FIREBIRD_LOGIN_COD_USUARIO_DB` y `FIREBIRD_LOGIN_CLAVE` a `.env.example`, vacías y comentadas igual que las existentes. En el comentario del login, aclarar que lo lee `firebird-desarrollo` y que hay que reiniciarlo tras editar `.env`. Verificar que `.env.example` no contiene valores reales.
- [x] 1.3 Documentar en "Setup inicial" de `README.md` el login de `firebird-desarrollo` por `.env`, el alta previa del desarrollador en `DB_USUARIOS` de DESARROLLO y el reinicio del server MCP. Verificar que `.env` sigue en `.gitignore` y que ningún archivo versionado contiene la clave.
- [x] 1.4 Documentar en `.claude/skills/_shared/firebird-mcp.md` el parámetro `change` de `execute-query`, cuándo se usa (solo para aplicar scripts de `db-scripts/`) y cómo detectar si el server lo soporta (D2). Verificar releyendo la sección.

## 2. jkmate-apply: etiquetar lo aplicado

- [x] 2.1 En `.claude/skills/jkmate-apply/SKILL.md` (sección de aplicación por el agente), indicar que cada `execute-query` que aplica una sentencia de un script del change, incluidos los rollback, lleva `change: "<nombre>"`, y que los `SELECT` de verificación no lo llevan. Verificar que coincide con el requisito "Cada sentencia aplicada queda etiquetada con su change".
- [x] 2.2 Agregar al mismo skill el caso de un server sin soporte del parámetro: aplicar sin él y avisar una vez por sesión que las filas se adoptan al archivar. Verificar contra el requisito "Server sin soporte del parámetro change".
- [x] 2.3 Verificación end-to-end: aplicar con `jkmate-apply` un script descartable de prueba (`CREATE OR ALTER PROCEDURE` trivial en un change de prueba, con su ok) y comprobar con un `SELECT` que su fila de auditoría tiene el change y el autor del desarrollador, no ANONIMO. Dejar el script y el `DROP` de limpieza en `db-scripts/<carpeta de prueba>/datos-prueba/`.

## 3. Correlación de objetos del change

- [x] 3.1 Crear `.claude/skills/jkmate-archive/scripts/objetos-del-change.ps1` (D3). Recibe el nombre del change, recorre `db-scripts/*/aplicados/*.sql` con encabezado `-- Change: <nombre>`, parte las sentencias reutilizando la lógica de `jkmate-apply/scripts/partir-sql.ps1` y devuelve JSON con `tipo_objeto`, `nombre_objeto`, `archivo` y `fecha`.
- [x] 3.2 Verificar `objetos-del-change.ps1` contra changes reales ya aplicados (por ejemplo, los scripts `20261015-*` de `db-scripts/imputyfacturacion/aplicados/`): los objetos devueltos tienen que coincidir con los `CREATE OR ALTER` de esos archivos, e incluir los `ALTER TABLE` y los bloques con `SET TERM`.

## 4. jkmate-archive: paso de migración

- [x] 4.1 En `.claude/skills/jkmate-archive/SKILL.md`, agregar el paso "Migración" después del paso 6 y antes del commit, que solo corre si el archive terminó bien. Debe contar las filas pendientes del change y las adoptables, y omitir el paso en silencio si no hay ninguna. Verificar contra el requisito "La migración se ofrece al archivar, después del archive".
- [x] 4.2 Describir la adopción: correr `objetos-del-change.ps1`, consultar las candidatas (D3), mostrarlas con fecha, evento, host, proceso y autor, y con ok explícito ejecutar `SPDB_ADOPTAR_CAMBIOS_CHANGE` por `firebird-desarrollo`, una vez por `COD_AUDITORIA` confirmado, parando ante el primer `RESULTADO = 0`. Verificar contra el requisito "Adopción de filas sin change con confirmación".
- [x] 4.3 Describir la previsualización y la subida: invocar `CF_MIGRACIONES_EXE` con `--dry-run`, mostrar las filas por objeto con las arrastradas por RN-01 y los conflictos, pedir ok explícito, subir e informar el código de script. Debe cubrir los conflictos (no subir), el rechazo del desarrollador y la herramienta no configurada. Verificar contra los requisitos de previsualización, ok, conflictos, datos de la migración y herramienta no disponible.
- [x] 4.4 Armar la descripción de la migración con el change y la trazabilidad de tarea y ticket de `proposal.md` (ver `_shared/tickets-y-tareas.md`). Verificar con un change que tenga ticket y con uno que no.
- [x] 4.5 Sumar al paso 7 (Resultado) del skill qué pasó con la migración: subida con su código, no subida y por qué, o sin DDL. Sumar al paso 8 (Commit) que no hay archivos nuevos que commitear por la migración.

- [x] 4.6 En `.claude/skills/jkmate-archive/SKILL.md` (pasos 7.3 y 7.4), resolver los procesos de los formularios del change según D7, pasar `--cod-proceso`, mostrarlos en la previsualización y admitir corregirlos. Verificar contra el requisito "Procesos de los formularios del change".
- [x] 4.7 Verificar la resolución contra changes reales: uno con formulario montado, uno cuya carpeta de `db-scripts/` no coincide con el nombre del formulario y uno sin formularios. Verificar que `codProcesos` del dry-run trae los códigos.
  - Verificado (2026-11-07, sesión en `D:` sin VFS): resolución por `PROCESOS_SISTEMAS` (`rg-saldos-favor-vencimiento-solicitud` → 111741628, `ap-tarea-6668-oc-sepelio-usuario-operador` → 100385023), nombre que no coincide (`listado_deuda_por_zona_detallado` / `listadoDeudaPorZonaDetallado`: sin resolver, con aviso), change sin formularios (este, solo `flujo-agente`), y `codProcesos` del dry-run (`[111741628]`, `[100385023]`; lotes 62 y 63 cancelados).
  - Verificado (2026-11-08, sesión en `Z:\HONDURAS` con el VFS montado): rama de la carpeta montada (`LibroBanco` → `JK3-ADA/Forms/1008010179-LibroBanco`), `codProcesos: [1008010179]` en el dry-run.

- [x] 4.8 En `.claude/skills/jkmate-archive/SKILL.md`, ajustar dos pasos (D3):
  - paso 7.2: excluir de las candidatas los objetos que ya tienen alguna fila pendiente con el change;
  - paso 7.3: después del dry-run, consultar las filas pendientes del change que no figuran en `filas` y mostrarlas aparte como "consolidadas en el último estado del objeto".

  Verificar contra los escenarios "Objeto que ya tiene una fila con el change" y "Filas consolidadas en el último estado del objeto". Para eso, releer el skill con los datos de la prueba 6.1: con las filas 1917/1919 tendría que mostrar 1917 como consolidada, y con las filas 1920/1921 no tendría que ofrecer la 1921 para adoptar.
  - Verificado releyendo el skill (2026-11-09):
    - Con 1920/1921, el `NOT EXISTS` saca la 1921 de las candidatas, porque la 1920 es pendiente del change.
    - Con 1917/1919 pasa lo mismo: la 1919 tampoco se ofrecería, viajaría por RN-01 y la 1917 se listaría como consolidada.
  - Consultas ejecutadas en HONDURAS (2026-11-09), sin `SECURITY_ERROR`:
    - las candidatas no trajeron la 1921 (`rows: []`);
    - las pendientes del change trajeron solo la 1920.

## 5. Documentación del repo

- [x] 5.1 En `db-scripts/README.md`, agregar una sección "Trazabilidad y migración": cómo queda etiquetado cada DDL con su change, qué se adopta al archivar y que la subida al repositorio central la hace `jkmate-archive` con su propio ok. Verificar que no contradice las secciones de Flujo ni de Registro.
- [x] 5.2 En `CLAUDE.md` ("Seguridad de datos"), agregar que la subida al repositorio central de migraciones es una operación con efecto externo y requiere su propio ok, distinto del ok de los scripts. Agregar también que la adopción de filas de auditoría por el SP de FirebirdMigraciones es la única escritura sobre DESARROLLO fuera de `db-scripts/`, con confirmación propia. Verificar releyendo la sección completa.

## 6. Verificación integral

- [x] 6.1 Recorrer de punta a punta un change de prueba con un procedure. Aplicarlo con `jkmate-apply`; correr otro DDL a mano (con SQLHammer) sobre un objeto de un script del change; archivar con `jkmate-archive`. Comprobar que:
  - la fila manual aparece como adoptable y se etiqueta solo con ok;
  - el dry-run lista las filas sin confirmar nada en el repositorio;
  - sin ok no se sube;
  - con ok se crea el script en el repositorio con el nombre del change.

  Limpiar después el procedure de prueba en DESARROLLO y descartar o anular la migración de prueba en el repositorio, según el procedimiento de FirebirdMigraciones.

  - Corrida 2026-11-08 en `Z:\HONDURAS`, change `ap-prueba-migracion-archive` (procedure `PRV_PRUEBA_MIGRACION_ARCHIVE`):
    - Apply etiquetado: fila 1917 (CREATE) con el change.
    - DDL manual: fila 1919 (ALTER, SQLHammer, `CLIENT_PROCESS` null) sin change. Se mostró como adoptable con host y autor y se adoptó con ok.
    - Dry-run: exit 0, `staging: "cancelado"` sin `codScript`, 1 fila incluida, 0 arrastradas y 0 conflictos.
    - Subida con ok: exit 0, `staging: "confirmado"`, `codScript` 10, `codMigracion` 1. La app consolida el objeto en su último estado: la 1917 quedó con `OMITIDO_OPTIMIZACION=1` y la 1919 con `ORDEN_SCRIPT_FINAL=1`, ambas con `COD_MIGRACION=1`.
  - Corrida negativa 2026-11-08 en `Z:\HONDURAS`, change `ap-prueba-migracion-negativa` (procedure `PRV_PRUEBA_MIGRACION_NEG`):
    - Etiquetas: fila 1920 (CREATE) con el change y 1921 (ALTER manual) sin change.
    - Adopción "ninguna": la 1921 siguió sin change.
    - Dry-run: exit 0, `staging: "cancelado"`. Igual trajo la 1921 como arrastrada por RN-01 (`porFiltro` 0, `arrastradas` 1) y dejó afuera la 1920. Coincide con el diseño: RN-01 suma todas las filas pendientes del objeto y la app consolida el objeto en su último estado. Declinar la adopción no saca del lote las filas de un objeto que ya tiene una fila con el change.
    - Subida declinada: no se invocó la subida real y la 1920 y la 1921 siguieron con `COD_MIGRACION` null.
  - Limpieza hecha (2026-11-09):
    - DROP de los dos procedures en HONDURAS, sin `change`.
    - Script #10 anulado en el repositorio central.
    - Filas 1920 a 1923 descartadas en ClienteFlutterMigraciones. Las descartadas y las 1917 a 1919 de la migración anulada se borran de `DB_AUDITORIA_CAMBIOS`; no quedan marcadas.
    - Archivos de prueba borrados del checkout de HONDURAS; `git status` sale vacío.
  - Verificado en el repositorio central (ClienteFlutterMigraciones, 2026-11-08): Script #10 con `NOMBRE: ap-prueba-migracion-archive`, procesos `abm/LibroBanco`, observaciones "Change ap-prueba-migracion-archive" y el contenido consolidado del objeto (`R = 2`).
- [x] 6.2 Testing automatizado (Playwright): no aplica. El change no toca formularios, así que no hay nada que agregar a `playwright/formularios.json`.

## Workflow follow-up

- Archivar este change con `jkmate-archive` una vez verificado el recorrido 6.1.
