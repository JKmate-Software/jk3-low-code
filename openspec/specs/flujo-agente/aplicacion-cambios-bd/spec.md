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

Antes de ejecutar cualquier script de `pendientes/`, `jkmate-apply` SHALL mostrar todos los `.sql` del change que están en `pendientes/` (lista y contenido actual), indicar que el destino es DESARROLLO vía `firebird-desarrollo`, y pedir confirmación explícita. Un solo ok SHALL autorizar la ejecución de todo el grupo mostrado. `jkmate-apply` SHALL ejecutar exactamente el contenido confirmado. SHALL NOT tratar como confirmación la aprobación del change, un "seguí" genérico dado antes de mostrar los scripts, ni un ok sobre un grupo que después cambió. Si se modifica, agrega o quita un archivo después del ok, SHALL pedir una confirmación nueva. Un script que aparece más adelante en la sesión SHALL requerir su propio ok.

#### Scenario: Ok del programador sobre dos scripts

- **WHEN** el change tiene dos scripts en `db-scripts/<Formulario>/pendientes/`, `jkmate-apply` los muestra con destino DESARROLLO y el programador responde que los aplique
- **THEN** `jkmate-apply` puede ejecutar los dos sin pedir un ok por archivo

#### Scenario: Aprobación genérica del change

- **WHEN** el programador dijo "dale, seguí con las tasks" antes de que se le mostraran los scripts
- **THEN** `jkmate-apply` no ejecuta ningún script y muestra el grupo para pedir la confirmación explícita

#### Scenario: Script modificado después del ok

- **WHEN** después del ok hay que corregir uno de los scripts del grupo
- **THEN** `jkmate-apply` no ejecuta la versión corregida hasta que el programador confirme de nuevo el grupo actualizado

### Requirement: Dos servers Firebird por rol

El acceso SQL directo de los skills `jkmate-*` SHALL hacerse por dos servers MCP (fork mcpFirebird) declarados en el `.mcp.json` local: `firebird-desarrollo`, en modo base única y fijo en la base de desarrollo (la misma que usa `jk3-*`), y `firebird-clientes`, en modo registro y sin base activa, para las bases de testing con datos de clientes. Toda operación sobre DESARROLLO SHALL ir por `firebird-desarrollo`, aunque el registro tenga un alias para esa base. Toda llamada a `firebird-clientes` que toque una base SHALL llevar `base: "<alias>"` tomado de `list-databases`. Los skills SHALL NOT llamar `use-database`.

#### Scenario: Consulta sobre DESARROLLO

- **WHEN** un skill necesita un `SELECT` sobre la base de desarrollo
- **THEN** corre `mcp__firebird-desarrollo__execute-query`, sin parámetro `base`

#### Scenario: Consulta sobre la base de un cliente

- **WHEN** hay que revisar un dato en la base del cliente Plenitud
- **THEN** el skill consulta con `mcp__firebird-clientes__execute-query` y `base: "plenitud"` (alias tomado de `list-databases`)

#### Scenario: Alias ambiguo

- **WHEN** el desarrollador pide consultar "la base de Tepic" y `list-databases` muestra los alias `tepic` y `tepic-test`
- **THEN** el skill pregunta cuál de los dos usar en vez de elegir uno

### Requirement: Las consultas SQL van por los servers Firebird

Todo `SELECT` que ejecute un skill `jkmate-*` (incluidos procedures seleccionables del sistema) SHALL enviarse con `execute-query` del server que corresponda a la base. Si `firebird-desarrollo` no está conectado, el skill SHALL usar `query_database` de `jk3-*` para consultas sobre DESARROLLO e informar que usó el fallback. Para bases de clientes no hay fallback. Las tools de metadatos del VFS de `jk3-*` (`get_dependencies`, `search_objects`, `extract_ddl`, `get_constraints`, `get_indices`, `listar_*`, `consultar_*`) SHALL seguir usándose desde `jk3-*`.

#### Scenario: Impacto con JKMT_DONDE_SE_USA

- **WHEN** `jkmate-propose` necesita los consumidores de un SP existente y `firebird-desarrollo` está conectado
- **THEN** corre `SELECT * FROM JKMT_DONDE_SE_USA(...)` con `mcp__firebird-desarrollo__execute-query`

#### Scenario: firebird-desarrollo no conectado

- **WHEN** un skill necesita un `SELECT` sobre DESARROLLO y `firebird-desarrollo` no está conectado en la sesión
- **THEN** usa `query_database` de `jk3-*` y avisa en una línea que usó el fallback

#### Scenario: firebird-clientes no conectado

- **WHEN** un skill necesita consultar la base de un cliente y `firebird-clientes` no está conectado
- **THEN** no usa `query_database` de `jk3-*` como sustituto e informa que esa consulta no se puede hacer en la sesión

### Requirement: Los scripts de db-scripts se aplican solo en DESARROLLO

La ejecución por el agente de scripts de `db-scripts/<Formulario>/pendientes/` SHALL hacerse únicamente con `firebird-desarrollo`, y solo si está conectado en la sesión. `jkmate-apply` SHALL NOT elegir ni ofrecer otra base destino y SHALL NOT ejecutar scripts de `pendientes/` con `firebird-clientes`. Si `firebird-desarrollo` no está conectado, los scripts SHALL correrse a mano en DESARROLLO. `jkmate-apply` SHALL NOT usar `query_database` de `jk3-*` para aplicar scripts.

#### Scenario: Checkout con firebird-desarrollo conectado

- **WHEN** `firebird-desarrollo` está conectado y el programador confirma el grupo
- **THEN** `jkmate-apply` ejecuta cada sentencia con `mcp__firebird-desarrollo__execute-query`

#### Scenario: Pedido de aplicar un script en un cliente

- **WHEN** el desarrollador pide aplicar un script de `pendientes/` en la base `honduras`
- **THEN** `jkmate-apply` no lo ejecuta ahí, explica que los scripts se aplican solo en DESARROLLO y que en un cliente lo corre el desarrollador a mano, y no mueve el archivo a `aplicados/` por esa ejecución

#### Scenario: Sin firebird-desarrollo

- **WHEN** el `.mcp.json` del checkout no declara `firebird-desarrollo`, o lo declara pero no está conectado en la sesión
- **THEN** `jkmate-apply` no intenta ninguna ejecución, informa que el server no está disponible y le pide al desarrollador que corra los scripts confirmados a mano en DESARROLLO

### Requirement: Escritura en bases de clientes solo a pedido explícito

El agente SHALL NOT modificar datos ni estructura de una base de cliente por iniciativa propia. Solo cuando el desarrollador pide explícitamente probar una inserción o la ejecución de un SP que modifica datos en una base de cliente, el agente SHALL mostrar la sentencia y la base (alias, host y archivo según `list-databases`), ejecutar únicamente con su ok explícito, con `firebird-clientes` y `base` explícito, y fuera del flujo de `db-scripts/`. Si el server rechaza la escritura (la base no la admite según el registro, o el server no la permite), el agente SHALL informarlo y SHALL NOT buscar otra vía para ejecutarla.

#### Scenario: Prueba de un SP en una base de testing

- **WHEN** el desarrollador pide ejecutar `EXECUTE PROCEDURE PROC_GENERAR_CUOTAS(123)` en `tepic-test` para probar un caso
- **THEN** el agente muestra la sentencia y la base `tepic-test`, espera el ok y recién entonces la ejecuta con `mcp__firebird-clientes__execute-query` y `base: "tepic-test"`

#### Scenario: Base sin escritura

- **WHEN** el desarrollador pide un `INSERT` de prueba en `plenitud` y el server lo rechaza porque esa base no admite escritura
- **THEN** el agente informa el rechazo y no intenta ejecutarlo por otro server ni reescribiendo la sentencia

### Requirement: Comparación de objetos entre DESARROLLO y un cliente

Cuando el desarrollador pide comparar objetos de base entre DESARROLLO y un cliente, el agente SHALL obtener la lista de objetos (los nombrados o, si nombra un formulario, sus dependencias según `dependencias/dependencias.json` y `get_dependencies` de `jk3-*`), leer la definición de cada uno con la misma consulta en `firebird-desarrollo` y en `firebird-clientes` con `base` del cliente, e informar por objeto si es igual, distinto, solo en DESARROLLO o solo en el cliente, mostrando para los distintos solo las diferencias relevantes. Diferencias únicamente de espacios finales o saltos de línea SHALL NOT informarse como diferencias.

#### Scenario: SPs de un formulario contra Plenitud

- **WHEN** el desarrollador pregunta qué diferencias hay en los SP del formulario X entre desarrollo y Plenitud
- **THEN** el agente lista los procedures del formulario, lee su fuente y parámetros en ambas bases y devuelve una tabla por procedure con su estado y, para los distintos, las diferencias de parámetros o de código

### Requirement: Ejecución secuencial con parada al primer error

`jkmate-apply` SHALL ejecutar los scripts confirmados en el orden de las tasks y, dentro de cada script, las sentencias de a una por llamada a `execute-query` de `firebird-desarrollo`, en el orden en que figuran. SHALL detenerse en la primera que falle, sin ejecutar las sentencias ni los scripts restantes. SHALL NOT usar `execute-batch-queries` para aplicar DDL. Ante una falla, SHALL informar qué sentencias quedaron aplicadas y cuál falló, dejar las tasks afectadas sin marcar y no reintentar en loop.

#### Scenario: Falla la segunda de tres sentencias

- **WHEN** un script tiene un `ALTER TABLE`, un `CREATE OR ALTER PROCEDURE` y un `CREATE OR ALTER TRIGGER`, y el procedure falla
- **THEN** el `ALTER TABLE` queda aplicado, el trigger y los scripts siguientes del grupo no se ejecutan, las tasks quedan sin marcar y el reporte detalla qué quedó aplicado y cuál fue el error

### Requirement: Nunca se esquiva el filtro de seguridad

`firebird-desarrollo` SHALL correr con `ALLOW_RAW_SQL=true`, y ningún server Firebird SHALL tener `MCP_FIREBIRD_SKIP_SAFETY_CHECK` activo en ningún entorno. Si una sentencia es rechazada con `SECURITY_ERROR`, el agente SHALL NOT reescribir el SQL para esquivar el filtro (partir palabras, envolver en `BEGIN`/`END`, reemplazar `UNION`, etc.); en `jkmate-apply` SHALL detenerse, dejar el script intacto en `pendientes/` y pedirle al desarrollador que lo corra a mano.

#### Scenario: Procedure con DELETE rechazado por validateSql

- **WHEN** el `CREATE OR ALTER PROCEDURE` de un script confirmado contiene un `DELETE FROM` y `execute-query` devuelve `SECURITY_ERROR`
- **THEN** el script queda sin modificar en `db-scripts/<Formulario>/pendientes/`, `jkmate-apply` le pide al desarrollador que lo corra a mano y lo mueve a `aplicados/` recién cuando este confirma que lo aplicó

### Requirement: Registro de lo aplicado en aplicados/

Después de ejecutar con éxito todas las sentencias de un script, o de que el desarrollador confirme que lo aplicó a mano en DESARROLLO, `jkmate-apply` SHALL mover el script de `pendientes/` a `db-scripts/<Formulario>/aplicados/<AAAAMMDD>-<nombre>.sql`, con la fecha de aplicación y un encabezado de comentario que indique el change, la task, la base (`desarrollo`) y el modo (`firebird-desarrollo` o `manual`). La task SHALL marcarse como completada recién después de ese movimiento. Los encabezados de scripts aplicados antes de este cambio SHALL quedar como están.

#### Scenario: Aplicación exitosa

- **WHEN** `jkmate-apply` aplica el 2026-10-22 el script confirmado de la task 2.1 del change `ap-ejemplo`
- **THEN** el script ya no está en `pendientes/`, existe `db-scripts/<Formulario>/aplicados/20261022-<nombre>.sql` con el encabezado `-- Change: ap-ejemplo | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-22`, y recién entonces la task 2.1 pasa a `- [x]`

### Requirement: Ejecución manual como fallback explícito

Cuando el agente no puede ejecutar (`firebird-desarrollo` no declarado o no conectado, o `SECURITY_ERROR`), `jkmate-apply` SHALL pedirle al desarrollador que corra a mano en DESARROLLO los scripts confirmados, y SHALL moverlos a `aplicados/` con prefijo `AAAAMMDD-` solo después de que el desarrollador confirme que los aplicó.

#### Scenario: Apply en un checkout sin escritura

- **WHEN** se aplica un change con una task de BD, `firebird-desarrollo` no está conectado y el programador confirma el script
- **THEN** `jkmate-apply` le pide que lo corra a mano en DESARROLLO, y el archivo pasa a `aplicados/` solo cuando el desarrollador confirma que lo aplicó

### Requirement: Credenciales fuera de archivos versionados

Ningún archivo versionado SHALL contener passwords de base. El registro de bases SHALL vivir fuera del repo y SHALL NOT contener passwords: la password de cada base SHALL salir de una variable de entorno del usuario (`FIREBIRD_PASSWORD` o la que indique `passwordEnv` en esa base; en modo base única, `FIREBIRD_PASSWORD`). `.mcp.json` SHALL estar excluido por `.gitignore`.

#### Scenario: Revisión de archivos versionados

- **WHEN** se revisan `.mcp.json.example`, `CLAUDE.md`, `README.md`, `db-scripts/README.md` y los skills modificados
- **THEN** ninguno contiene una password ni un string de conexión con password, y `.mcp.json` figura en `.gitignore` y no está trackeado por git

### Requirement: Cada sentencia aplicada queda etiquetada con su change

Al aplicar un script de `db-scripts/` (incluido un rollback) con `firebird-desarrollo`, `jkmate-apply`
SHALL enviar el nombre del change en el parámetro `change` de cada llamada a `execute-query`, para que
la auditoría de DESARROLLO registre a qué change pertenece cada DDL. Las consultas que no aplican
scripts SHALL NOT llevar el parámetro.

#### Scenario: Aplicación de un procedure del change

- **WHEN** `jkmate-apply` ejecuta el `CREATE OR ALTER PROCEDURE PROC_X` confirmado del change `ap-ejemplo`
- **THEN** la llamada a `mcp__firebird-desarrollo__execute-query` lleva `change: "ap-ejemplo"` y la fila de auditoría de `PROC_X` queda con ese change

#### Scenario: SELECT de verificación

- **WHEN** después de aplicar, `jkmate-apply` corre un `SELECT` para verificar el procedure
- **THEN** esa llamada no lleva el parámetro `change`

### Requirement: Server sin soporte del parámetro change

Si el `execute-query` de `firebird-desarrollo` disponible en la sesión no declara el parámetro `change`,
`jkmate-apply` SHALL aplicar igual sin él, SHALL avisar una vez por sesión que esas filas quedan sin
change, y SHALL indicar que se podrán adoptar al archivar. SHALL NOT bloquear la aplicación por esto.

#### Scenario: Fork desactualizado

- **WHEN** el schema de `execute-query` no incluye `change` y el programador confirmó el grupo de scripts
- **THEN** `jkmate-apply` aplica el grupo sin el parámetro y avisa que las filas quedaron sin change y se adoptan en `jkmate-archive`
