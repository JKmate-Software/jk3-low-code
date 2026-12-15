# migraciones-pendientes-base-local Specification

## Purpose

Define cómo el ciclo SDD (`jkmate-explore`, `jkmate-propose`, `jkmate-apply`) consulta y muestra los
scripts del repositorio central de migraciones pendientes de aplicar en la base local DESARROLLO, para
que ningún change arranque o aplique DDL sobre una base atrasada sin que el desarrollador lo sepa.

## Requirements

### Requirement: La consulta de pendientes va solo por ClienteFlutterMigraciones en modo consola

Los skills SHALL obtener los scripts pendientes invocando `CF_MIGRACIONES_EXE` del `.env` con el modo
consola de solo lectura `--pendientes` sobre la conexión `CF_MIGRACIONES_CONEXION`, que resuelve
`SPDB_ARMAR_SCRIPTS_APLICADOS` (base Cliente) y `SPDB_LISTAR_SCRIPTS_PENDIENTES` (Repositorio). SHALL
NOT llamar a esos SP ni al webservice del Repositorio por otra vía (`firebird-desarrollo`, HTTP, SQL).

#### Scenario: Consulta con la herramienta configurada
- **WHEN** `CF_MIGRACIONES_EXE` y `CF_MIGRACIONES_CONEXION` están definidas y el ejecutable responde un JSON del modo `--pendientes`
- **THEN** el skill usa los scripts pendientes de ese JSON (`CodScript`, `TipoObjeto`, `NombreObjeto`, `EsHueco`, `EsObsoleto`, `TieneCambiosPosteriores`)
- **AND** no ejecuta ninguna consulta SQL ni llamada HTTP propia para obtenerlos

### Requirement: Las migraciones pendientes solo se consultan, nunca se aplican desde un skill

Ningún skill del ciclo SDD SHALL aplicar un script del repositorio central sobre la base local. Cuando
haya pendientes, SHALL indicar que se aplican desde la GUI de ClienteFlutterMigraciones ("Aplicar a
esta base"), a criterio del desarrollador.

#### Scenario: El desarrollador pide aplicar los pendientes
- **WHEN** el skill muestra scripts pendientes y el desarrollador pide aplicarlos
- **THEN** el skill responde que se aplican desde la GUI de ClienteFlutterMigraciones
- **AND** no ejecuta DDL ni invoca ningún modo de aplicación

### Requirement: Aviso informativo al iniciar jkmate-explore

Al arrancar, `jkmate-explore` SHALL consultar los scripts pendientes sin filtros (salvo que el
desarrollador indique formulario, tablas o SPs) y, si hay alguno, mostrar un aviso
con la cantidad de scripts y, por script, su `CodScript`, descripción, fecha, autor y objetos, marcando
los huecos (`EsHueco`) y los obsoletos (`EsObsoleto`). Si no hay pendientes, SHALL NOT mencionarlo.

#### Scenario: Base local atrasada
- **WHEN** se inicia `jkmate-explore` y la consulta devuelve dos scripts pendientes
- **THEN** el skill muestra el aviso con esos dos scripts y sus objetos antes de arrancar la exploración
- **AND** la exploración sigue sin esperar una respuesta

#### Scenario: Base local al día
- **WHEN** se inicia `jkmate-explore` y la consulta no devuelve scripts pendientes
- **THEN** el skill no menciona las migraciones y arranca la exploración

### Requirement: La consulta admite filtros por proceso, tabla y SP combinados por unión

La consulta SHALL aceptar filtros opcionales por `COD_PROCESO_SISTEMA`, por tabla y por SP, cada uno
con uno o más valores. Un objeto pendiente SHALL entrar si es una de las tablas o SPs indicados, o si
su script está vinculado (`DB_SCRIPTS_MIG_PROCESOS`) a alguno de los procesos. Nombres sin distinguir
mayúsculas. Sin filtros, SHALL traer todos los pendientes.

#### Scenario: Filtro por SP
- **WHEN** se consulta con el SP `PROC_X` y hay un script pendiente que toca `PROC_X` y la tabla `T_Y`
- **THEN** el resultado incluye ese script con el objeto `PROC_X`
- **AND** no incluye `T_Y` como coincidente

#### Scenario: Unión de proceso y tabla
- **WHEN** se consulta con el proceso `1008010179` y la tabla `T_Y`, y hay un script vinculado a `1008010179` y otro script, sin ese proceso, que toca `T_Y`
- **THEN** el resultado incluye los dos scripts

#### Scenario: Script sin procesos vinculados
- **WHEN** se consulta con un proceso y hay un script pendiente sin filas en `DB_SCRIPTS_MIG_PROCESOS`
- **THEN** ese script entra solo si alguno de sus objetos coincide con una tabla o SP del filtro

#### Scenario: Aviso con total y coincidencias
- **WHEN** hay cinco scripts pendientes y dos coinciden con los filtros
- **THEN** el aviso muestra el detalle de los dos coincidentes y menciona que hay cinco pendientes en total

### Requirement: Los filtros se derivan del change y se muestran

En `jkmate-propose` y `jkmate-apply`, los filtros SHALL salir del change: procesos de sus formularios
(misma resolución que el paso de migración de `jkmate-archive`) y tablas y SPs de sus scripts en
`db-scripts/`. El skill SHALL mostrar los filtros usados y aceptar que el desarrollador los corrija.
Sin filtros derivables, SHALL consultar sin filtros.

#### Scenario: Change con formulario y script
- **WHEN** el change tiene el formulario `LibroBanco` (proceso `1008010179`) y un script en `db-scripts/LibroBanco/pendientes/` con `CREATE OR ALTER PROCEDURE PROC_X`
- **THEN** la consulta filtra por el proceso `1008010179` y el SP `PROC_X`, y el aviso muestra esos filtros

#### Scenario: Repositorio sin procesos por script
- **WHEN** la consulta con `--cod-proceso` termina con código `5` y `error.codigo` `repositorio_sin_procesos`
- **THEN** el skill la repite una vez sin `--cod-proceso`, conservando los filtros de tabla y SP
- **AND** avisa en una línea que los procesos no se filtraron

#### Scenario: El desarrollador corrige los filtros
- **WHEN** el desarrollador pide sacar un proceso o agregar una tabla
- **THEN** el skill repite la consulta con los filtros corregidos y muestra el resultado nuevo

### Requirement: jkmate-propose marca los pendientes que tocan el change

Al arrancar, `jkmate-propose` SHALL mostrar el mismo aviso que `jkmate-explore`. Después de generar los
artifacts, SHALL consultar con los filtros derivados del change y marcar en su resultado los
pendientes que coinciden.

#### Scenario: Un pendiente toca un procedure del change
- **WHEN** hay un script pendiente con `PROCEDURE` `PROC_X` y el change escribe `CREATE OR ALTER PROCEDURE PROC_X` en `db-scripts/<Formulario>/pendientes/`
- **THEN** el resultado de `jkmate-propose` marca ese script como coincidente con `PROC_X`
- **AND** recomienda aplicar la migración en la base local antes de implementar y revisar si el SQL propuesto parte de la versión vigente

#### Scenario: Pendientes sin coincidencias
- **WHEN** hay scripts pendientes pero ninguno coincide con los filtros del change
- **THEN** el resultado de `jkmate-propose` no agrega marcas

### Requirement: Alerta en jkmate-apply antes del ok de los scripts

Antes de pedir el ok de los scripts de `db-scripts/<Formulario>/pendientes/`, `jkmate-apply` SHALL
consultar de nuevo filtrando por los objetos de esos scripts y los procesos del change. Si hay
coincidencias, SHALL mostrar una alerta destacada en el mismo pedido de ok, con el `CodScript` y el
objeto. La alerta SHALL NOT bloquear ni cambiar qué se confirma.

#### Scenario: Pendiente sobre un objeto que se va a aplicar
- **WHEN** `jkmate-apply` va a pedir el ok de un script con `CREATE OR ALTER PROCEDURE PROC_X` y hay un script pendiente que toca `PROC_X`
- **THEN** el pedido de ok incluye una alerta que nombra el `CodScript` pendiente y `PROC_X`
- **AND** explica que aplicar ese script después pisaría el cambio del change, o que el cambio puede salir en conflicto de hash al archivar
- **AND** el desarrollador puede dar el ok igual, aplicar antes la migración desde la GUI o no confirmar

#### Scenario: Pendientes que no coinciden con los filtros
- **WHEN** hay scripts pendientes pero ninguno coincide con los objetos de los scripts a confirmar ni con los procesos del change
- **THEN** el pedido de ok solo menciona en una línea la cantidad total de pendientes

#### Scenario: Change sin scripts de BD
- **WHEN** el change no tiene scripts en `pendientes/`
- **THEN** `jkmate-apply` no consulta los pendientes

### Requirement: La herramienta no disponible nunca bloquea el ciclo

Si faltan `CF_MIGRACIONES_EXE` o `CF_MIGRACIONES_CONEXION`, el ejecutable no existe, no devuelve un JSON
del modo `--pendientes` (versión vieja), o termina con error de precondición (sin sesión, conexión
inexistente) o de transporte, el skill SHALL informarlo en una línea con el motivo y SHALL seguir con
su flujo.

#### Scenario: Ejecutable sin el modo --pendientes
- **WHEN** el ejecutable configurado no devuelve un JSON con `"modo": "pendientes"`
- **THEN** el skill informa en una línea que no pudo consultar las migraciones pendientes y que hace falta una versión de ClienteFlutterMigraciones con `--pendientes`
- **AND** sigue con su flujo

#### Scenario: Sin sesión en la app
- **WHEN** el modo `--pendientes` termina con el código de precondición por falta de sesión
- **THEN** el skill informa que hay que iniciar sesión en ClienteFlutterMigraciones en modo Individual
- **AND** sigue con su flujo

### Requirement: Una consulta por invocación, sin reutilizar resultados anteriores

`jkmate-explore` SHALL consultar una vez por invocación, y `jkmate-propose` una vez al arrancar y una
vez con los filtros del change. `jkmate-apply` SHALL consultar al pedir cada ok de scripts. Ninguno
SHALL reutilizar un resultado anterior de la sesión, salvo al repetir con filtros corregidos.

#### Scenario: jkmate-propose después de jkmate-explore en la misma sesión
- **WHEN** en la misma sesión ya corrió `jkmate-explore` y después se invoca `jkmate-propose`
- **THEN** `jkmate-propose` vuelve a consultar al arrancar, porque la base pudo cambiar en el medio
