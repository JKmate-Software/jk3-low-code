# Design

## Context

- ClienteFlutterMigraciones ya resuelve "¿qué scripts me faltan aplicar?" en la GUI (modo "Scripts
  pendientes" de "Descargar migraciones"): `SPDB_ARMAR_SCRIPTS_APLICADOS` contra la base Cliente y
  `SPDB_LISTAR_SCRIPTS_PENDIENTES` contra el Repositorio por `wsmetodo`. Contrato en
  `ClienteFlutterMigraciones/docs/consumidor-externo/09-consulta-scripts-pendientes-secuencia.md`.
- Ya tiene un modo consola (`--subir`) que usa `jkmate-archive`: JSON v1 único por stdout, códigos de
  salida estables, sesión y conexiones de la GUI (modo Individual), sin credenciales por argumento.
  El `.env` de este repo ya tiene `CF_MIGRACIONES_EXE` y `CF_MIGRACIONES_CONEXION`.
- No existe un modo consola para los pendientes. Ver proposal.md (Why) para la motivación.
- El Repositorio vincula scripts con procesos en `DB_SCRIPTS_MIG_PROCESOS` (lo carga `--subir
  --cod-proceso`), pero la consulta de pendientes no lo expone (D6).

## Goals / Non-Goals

**Goals:**
- Una sola descripción de cómo consultar, interpretar y mostrar los pendientes
  (`_shared/migraciones-pendientes.md`), referenciada desde los tres skills.
- Que el aviso sea barato de leer: nada cuando la base está al día, una línea cuando la herramienta no
  está disponible.

**Non-Goals:**
- Aplicar migraciones, ni cachear el resultado entre skills.
- Detalle de `SPDB_LISTAR_CAMBIOS_POSTERIORES`: si un hueco tiene `TieneCambiosPosteriores`, se dice y
  el desarrollador lo revisa en la GUI.

## Decisions

### D1. Fuente: modo consola `--pendientes` de ClienteFlutterMigraciones

Alternativas consideradas:
- **Llamar directo** a `SPDB_ARMAR_SCRIPTS_APLICADOS` por `firebird-desarrollo` y al webservice del
  Repositorio por HTTP desde un script PowerShell (`REQUIERE_TOKEN=0`). Funciona sin tocar Flutter,
  pero duplica el contrato en dos lugares, necesita la URL del Repositorio en el `.env` y abre una
  segunda vía al Repositorio, que `jkmate-archive` prohíbe explícitamente.
- **Modo consola** (elegida, acordada con el desarrollador): reutiliza conexión, sesión, URL del
  Repositorio y manejo de errores de la app; el skill solo lee un JSON.

Contrato esperado (lo define el change de ClienteFlutterMigraciones; las tareas usan lo que quede
implementado):

```text
cliente_flutter_migraciones.exe --pendientes --conexion=<nombre>
    [--cod-proceso=<n>[,<n>...]] [--tabla=<nombre>[,<nombre>...]] [--sp=<nombre>[,<nombre>...]]
```

- Filtros con la misma forma que `--cod-proceso` de `--subir`: se pueden repetir y aceptan listas
  separadas por coma. Se combinan por unión (ver spec, "La consulta admite filtros...").
- stdout: un JSON v1 con `"modo": "pendientes"`, `resultado`, `conexion`, `maxCodScriptAplicado`,
  `filtros` (los recibidos, normalizados), `resumen` (`scriptsTotal`, `scriptsCoincidentes`) y
  `scripts`: solo los coincidentes, uno por `CodScript` con `descripcion`, `fecha`, `alias`,
  `esHueco`, `codProcesos`, `cantObjetos` y `objetos` coincidentes (`tipoObjeto`, `nombreObjeto`,
  `ordenEjecucion`, `esObsoleto`, `tieneCambiosPosteriores`, `motivo`: `tabla`/`sp`/`proceso`). Sin
  `SqlText`, igual que `--subir` no incluye SQL. Sin filtros, `scripts` trae todo.
- Códigos de salida alineados con `--subir`: `0` hay coincidentes, `2` sin coincidentes (o al día; el
  total sale en `resumen`), `1` error (transporte, inesperado), `4` uso inválido, `5` precondición
  (`sin_sesion`, `conexion_inexistente`, `repositorio_no_configurado`...).
- Con filtro por proceso, todos los objetos del script vinculado entran como coincidentes (`motivo:
  proceso`); con filtro por tabla o SP, solo esos objetos.
- Solo lectura: no abre lotes ni marca nada como informado; se puede correr con la GUI abierta.

Contrato implementado (ClienteFlutterMigraciones 1.3.0, `docs/comandos-ejecucion.md`), verificado en
la task 1.1: coincide con lo anterior y agrega `codigoSalida`, `usuario`, `advertencias` (p. ej.
`procesos_no_informados`), `error` (`codigo`, `mensaje`, `etapa`) y `resumen.objetosCoincidentes`.
`filtros` trae `codProcesos`, `tablas` y `sps`; `motivo` es `null` sin filtros. El código `1` incluye
también errores de Firebird al leer la BD Cliente.

### D2. Invocación igual que en `jkmate-archive`

`Start-Process -Wait -NoNewWindow -PassThru` con stdout/stderr redirigidos a archivos del scratchpad
(`cfm-pendientes.json` / `.err`). El exe es `/SUBSYSTEM:WINDOWS`: sin redirección no escribe ni se
espera. Un stdout sin JSON con `"modo": "pendientes"` = versión vieja (abre la GUI e ignora el
argumento): herramienta no disponible.

Si una consulta con `--cod-proceso` termina con código `5` y `error.codigo: repositorio_sin_procesos`
(Repositorio sin la columna `LIST_COD_PROCESOS` de FirebirdMigraciones), el skill la repite una vez
sin `--cod-proceso` (con los filtros de tabla y SP que hubiera) y avisa en una línea que los procesos
no se filtraron. Si quedan sin filtros, la repetición trae todo.

### D3. Derivación de filtros del change

La coincidencia la resuelve el modo consola; el skill solo arma los filtros.

- **Procesos**: formularios del change (primer tramo de `specs/<formulario>/...` y carpetas
  `db-scripts/<Formulario>/` de sus scripts), resueltos a `COD_PROCESO_SISTEMA` igual que el paso 7.3
  de `jkmate-archive` (carpeta montada `JK3-ADA/Forms/<cod>-<nombre>/`, si no `PROCESOS_SISTEMAS` por
  `firebird-desarrollo`). Se excluyen `flujo-agente` y las carpetas que no son formularios. Los sin
  resolver se avisan y quedan afuera. Para no duplicar esa resolución, se mueve a un `_shared/` y
  `jkmate-archive` lo referencia.
- **Tablas y SPs**: sentencias de los `.sql` del change en `db-scripts/*/pendientes/` (en
  `jkmate-apply`, solo los del grupo a confirmar) partidas con
  `jkmate-apply/scripts/partir-sql.ps1`, o con `jkmate-archive/scripts/objetos-del-change.ps1` si
  admite esa entrada. `TABLE` → `--tabla`, `PROCEDURE` → `--sp`; otros tipos (vista, trigger...) no
  tienen filtro y quedan cubiertos solo por proceso. No se escribe un parser nuevo.
- Menciones sueltas de objetos en `tasks.md` no se usan como filtro: sin tipo confiable darían falsos
  positivos.
- En `jkmate-explore` no hay change: sin filtros, salvo que el desarrollador indique formulario,
  tablas o SPs.

### D6. El filtro por proceso depende de FirebirdMigraciones

`DB_SCRIPTS_MIG_PROCESOS` (Repositorio) vincula scripts con procesos, pero
`SPDB_LISTAR_SCRIPTS_PENDIENTES` no lo expone. Alternativas:
- **Extender la consulta de pendientes del Repositorio** (columna con los procesos del script, o
  parámetro de filtro, o un SP nuevo): elegida. Una sola llamada; la forma exacta la decide
  FirebirdMigraciones respetando la compatibilidad con la GUI.
- **Consultar los procesos script por script desde ClienteFlutterMigraciones**: descartada, N llamadas
  al webservice por consulta.
- **Filtrar por proceso del lado del skill**: descartada, el skill no tiene acceso al Repositorio
  (D1).

Los filtros por tabla y SP no dependen de esto: cada fila ya trae `TipoObjeto` y `NombreObjeto`.

### D4. Dónde se engancha cada skill

- `jkmate-explore`: paso nuevo entre el brief (pasos 2/2b) y el modo explore (paso 3); el aviso va
  junto al brief.
- `jkmate-propose`: consulta sin filtros en el paso 1 (contexto de origen); después del paso 4 (SQL de
  las tasks) consulta con los filtros del change (D3) y la marca se suma al Resultado (paso 8).
- `jkmate-apply`: dentro de 3.2 (confirmación explícita), antes de mostrar el grupo, con los filtros
  del grupo y los procesos del change. La alerta forma parte del mismo mensaje; no agrega un segundo
  ok.

### D5. Formato del aviso

Primero los filtros usados (o "sin filtros") y `scriptsCoincidentes` de `scriptsTotal`. Después una
tabla por script (`CodScript`, fecha, autor, descripción, objetos coincidentes con su motivo, y
`cantObjetos` si el script toca más), ordenada por `CodScript`. Huecos marcados "salteado" y
obsoletos "obsoleto: aplicarlo revertiría un cambio posterior" (no se recomienda aplicar esos
objetos). Sin filtros y con más de 10 scripts, se muestran los 10 primeros y el total.

## Risks / Trade-offs

- [El contrato del modo `--pendientes` termina distinto del de D1] → Las tareas quedan bloqueadas hasta
  que exista y toman nombres y códigos de lo implementado (igual que `ap-migraciones-al-archivar-change`).
- [La consulta agrega latencia al arrancar explore/propose (webservice remoto)] → Pocas consultas por
  invocación (D4); ante error de transporte, una línea y se sigue.
- [Scripts subidos sin procesos vinculados (anteriores a `--cod-proceso` o subidos desde la GUI sin
  procesos) no entran por el filtro de proceso] → Entran igual si coinciden por tabla o SP; el aviso
  siempre informa el total sin filtrar.
- [Vistas, triggers y otros tipos no tienen filtro propio] → Quedan cubiertos por proceso; si el
  desarrollador los necesita, consulta sin filtros.
- [Un script vinculado al proceso puede traer objetos ajenos al change] → Se muestran con motivo
  `proceso`, distinguidos de los que coinciden por objeto.
- [`CF_MIGRACIONES_CONEXION` apunta a una base distinta de la que usa `firebird-desarrollo`] → Se
  muestra el nombre de la conexión en el aviso; no se valida el entorno (preferencia del desarrollador:
  no agregar chequeos tipo `MON$DATABASE_NAME`).

## Migration Plan

Sin migración: son cambios en skills y documentación. Rollback = revertir el commit.
