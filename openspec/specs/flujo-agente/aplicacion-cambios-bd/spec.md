# aplicacion-cambios-bd Specification

## Purpose

Define cómo un change de OpenSpec lleva un cambio de objeto de base de datos (tabla, procedure, vista, trigger, índice, INSERT de datos) desde la propuesta hasta la base: dónde vive el SQL, cómo lo confirma el programador, cuándo lo aplica el agente automáticamente, cómo se registra y cuándo lo corre el desarrollador a mano. También fija por qué server MCP van las consultas SQL de los skills.

## Requirements

### Requirement: El SQL propuesto se escribe en pendientes/ para validación

Cuando un change requiere crear o modificar un objeto de BD, `jkmate-propose` SHALL escribir el SQL completo y ejecutable (`CREATE`/`CREATE OR ALTER`/`ALTER`/`INSERT`, con `SET TERM` si corresponde) en `db-scripts/<Formulario>/pendientes/<nombre>.sql`, y la task de BD de `tasks.md` SHALL referenciar ese archivo.

#### Scenario: Propuesta con un procedure nuevo

- **WHEN** `jkmate-propose` genera un change que crea el procedure `PROC_SEL_MOV_TRASL_CLI` para el formulario `movimientos_fondos`
- **THEN** existe `db-scripts/movimientos_fondos/pendientes/<nombre>.sql` con el `CREATE OR ALTER PROCEDURE PROC_SEL_MOV_TRASL_CLI ...` completo, y la task de BD lo referencia

### Requirement: La ejecución requiere confirmación explícita del programador, una vez por grupo

Antes de ejecutar cualquier script de `pendientes/`, `jkmate-apply` SHALL mostrar todos los `.sql` del change que están en `pendientes/` (lista y contenido actual) y pedir confirmación explícita. Un solo ok SHALL autorizar la ejecución de todo el grupo mostrado. `jkmate-apply` SHALL ejecutar exactamente el contenido confirmado. SHALL NOT tratar como confirmación la aprobación del change, un "seguí" genérico dado antes de mostrar los scripts, ni un ok sobre un grupo que después cambió. Si se modifica, agrega o quita un archivo después del ok, SHALL pedir una confirmación nueva. Un script que aparece más adelante en la sesión SHALL requerir su propio ok.

#### Scenario: Ok del programador sobre dos scripts

- **WHEN** el change tiene dos scripts en `db-scripts/<Formulario>/pendientes/`, `jkmate-apply` los muestra y el programador responde que los aplique
- **THEN** `jkmate-apply` puede ejecutar los dos sin pedir un ok por archivo

#### Scenario: Aprobación genérica del change

- **WHEN** el programador dijo "dale, seguí con las tasks" antes de que se le mostraran los scripts
- **THEN** `jkmate-apply` no ejecuta ningún script y muestra el grupo para pedir la confirmación explícita

#### Scenario: Script modificado después del ok

- **WHEN** después del ok hay que corregir uno de los scripts del grupo
- **THEN** `jkmate-apply` no ejecuta la versión corregida hasta que el programador confirme de nuevo el grupo actualizado

### Requirement: La escritura automática requiere firebird-escritura conectado (fail-closed)

La ejecución por el agente SHALL habilitarse solo si el server MCP `firebird-escritura`, declarado en el `.mcp.json` local del checkout, está conectado en la sesión. En cualquier otro caso, los scripts confirmados SHALL correrse a mano por el desarrollador. `jkmate-apply` SHALL NOT usar `firebird-lectura` ni `query_database` de `jk3-*` para aplicar scripts.

#### Scenario: Checkout de DESARROLLO con escritura configurada

- **WHEN** el `.mcp.json` del checkout de DESARROLLO declara `firebird-escritura` y ese server está conectado
- **THEN** después del ok, `jkmate-apply` ejecuta los scripts contra `firebird-escritura`

#### Scenario: Checkout sin firebird-escritura

- **WHEN** el `.mcp.json` del checkout (p. ej. HONDURAS) no declara `firebird-escritura`, o lo declara pero el server no está conectado en la sesión
- **THEN** `jkmate-apply` no intenta ninguna ejecución, informa que el server de escritura no está disponible y le pide al desarrollador que corra los scripts confirmados a mano

### Requirement: Las consultas SQL van por firebird-lectura

Todo `SELECT` que ejecute un skill `jkmate-*` (incluidos procedures seleccionables del sistema) SHALL enviarse con `execute-query` del server `firebird-lectura`. Si ese server no está conectado, el skill SHALL usar `query_database` de `jk3-*` e informar que usó el fallback. Ningún skill SHALL consultar con `firebird-escritura`. Las tools de metadatos del VFS de `jk3-*` (`get_dependencies`, `search_objects`, `extract_ddl`, `get_constraints`, `get_indices`, `listar_*`, `consultar_*`) SHALL seguir usándose desde `jk3-*`.

#### Scenario: Impacto con JKMT_DONDE_SE_USA

- **WHEN** `jkmate-propose` necesita los consumidores de un SP existente y `firebird-lectura` está conectado
- **THEN** corre `SELECT * FROM JKMT_DONDE_SE_USA(...)` con `mcp__firebird-lectura__execute-query`

#### Scenario: firebird-lectura no conectado

- **WHEN** un skill necesita un `SELECT` y `firebird-lectura` no está conectado en la sesión
- **THEN** usa `query_database` de `jk3-*` y avisa en una línea que usó el fallback, sin recurrir a `firebird-escritura`

### Requirement: Ejecución secuencial con parada al primer error

`jkmate-apply` SHALL ejecutar los scripts confirmados en el orden de las tasks y, dentro de cada script, las sentencias de a una por llamada a `execute-query` de la instancia de escritura, en el orden en que figuran. SHALL detenerse en la primera que falle, sin ejecutar las sentencias ni los scripts restantes. SHALL NOT usar `execute-batch-queries` para aplicar DDL. Ante una falla, SHALL informar qué sentencias quedaron aplicadas y cuál falló, dejar las tasks afectadas sin marcar y no reintentar en loop.

#### Scenario: Falla la segunda de tres sentencias

- **WHEN** un script tiene un `ALTER TABLE`, un `CREATE OR ALTER PROCEDURE` y un `CREATE OR ALTER TRIGGER`, y el procedure falla
- **THEN** el `ALTER TABLE` queda aplicado, el trigger y los scripts siguientes del grupo no se ejecutan, las tasks quedan sin marcar y el reporte detalla qué quedó aplicado y cuál fue el error

### Requirement: Nunca se esquiva el filtro de seguridad

La instancia de escritura SHALL correr con `ALLOW_RAW_SQL=true` y SHALL NOT tener `MCP_FIREBIRD_SKIP_SAFETY_CHECK` activo en ningún entorno. Si una sentencia es rechazada con `SECURITY_ERROR`, `jkmate-apply` SHALL NOT reescribir el SQL para esquivar el filtro (partir palabras, envolver en `BEGIN`/`END`, reemplazar `UNION`, etc.), SHALL detenerse, dejar el script intacto en `pendientes/` y pedirle al desarrollador que lo corra a mano.

#### Scenario: Procedure con DELETE rechazado por validateSql

- **WHEN** el `CREATE OR ALTER PROCEDURE` de un script confirmado contiene un `DELETE FROM` y `execute-query` devuelve `SECURITY_ERROR`
- **THEN** el script queda sin modificar en `db-scripts/<Formulario>/pendientes/`, `jkmate-apply` le pide al desarrollador que lo corra a mano y lo mueve a `aplicados/` recién cuando este confirma que lo aplicó

### Requirement: Registro de lo aplicado en aplicados/

Después de ejecutar con éxito todas las sentencias de un script, o de que el desarrollador confirme que lo aplicó a mano, `jkmate-apply` SHALL mover el script de `pendientes/` a `db-scripts/<Formulario>/aplicados/<AAAAMMDD>-<nombre>.sql`, con la fecha de aplicación y un encabezado de comentario que indique el change, la task y el server de escritura usado (o `manual`). La task SHALL marcarse como completada recién después de ese movimiento.

#### Scenario: Aplicación exitosa

- **WHEN** `jkmate-apply` aplica el 2026-10-01, en DESARROLLO, el script confirmado de la task 2.1 del change `ap-ejemplo`
- **THEN** el script ya no está en `pendientes/`, existe `db-scripts/<Formulario>/aplicados/20261001-<nombre>.sql` con el encabezado de trazabilidad, y recién entonces la task 2.1 pasa a `- [x]`

### Requirement: Ejecución manual como fallback explícito

Cuando el agente no puede ejecutar (`firebird-escritura` no declarado o no conectado, o `SECURITY_ERROR`), `jkmate-apply` SHALL pedirle al desarrollador que corra a mano los scripts confirmados, y SHALL moverlos a `aplicados/` con prefijo `AAAAMMDD-` solo después de que el desarrollador confirme que los aplicó.

#### Scenario: Apply en un checkout sin escritura

- **WHEN** se aplica un change con una task de BD en el checkout de HONDURAS y el programador confirma el script
- **THEN** `jkmate-apply` le pide que lo corra a mano, y el archivo pasa a `aplicados/` solo cuando el desarrollador confirma que lo aplicó

### Requirement: Credenciales fuera de archivos versionados

Ningún archivo versionado SHALL contener passwords de base. La password de las instancias mcpFirebird SHALL configurarse únicamente en el `.mcp.json` local, que SHALL estar excluido por `.gitignore`.

#### Scenario: Revisión de archivos versionados

- **WHEN** se revisan `.mcp.json.example`, `CLAUDE.md`, `db-scripts/README.md`, `docs/automatizacion-modificaciones-bd.md` y los skills modificados
- **THEN** ninguno contiene una password ni un string de conexión con password, y `.mcp.json` figura en `.gitignore` y no está trackeado por git
