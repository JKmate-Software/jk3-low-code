# db-scripts

Scripts SQL de cambios de base de datos originados en changes de OpenSpec (creación o modificación
de objetos: tablas, procedures, vistas, triggers, índices, etc.).

Existen porque `query_database` del MCP `jk3-*` bloquea DDL por diseño: después del ok del
programador, el agente los aplica con el server `firebird-desarrollo` (mcpFirebird) o los corre el
desarrollador a mano. El destino es siempre DESARROLLO: los scripts de esta carpeta no se aplican en
bases de clientes.

## Estructura

```
db-scripts/
  <NombreFormulario>/
    pendientes/
    aplicados/
    rollback/
    datos-prueba/
```

Una carpeta por formulario (identificador sin prefijo de módulo, igual al primer tramo del
capability-path del change). Si un change puntual toca más de un formulario (caso raro), el agente
pregunta al desarrollador dónde ubicar el script en lugar de asumir una carpeta.

La división no es DDL vs DML sino **persiste vs descartable**:

| Carpeta | Qué va | Nombre | Ciclo de vida |
|---|---|---|---|
| `pendientes/` | Scripts sin confirmar | `<nombre>.sql` | Pasa a `aplicados/` o se borra |
| `aplicados/` | Lo que cambió la base y debe persistir: DDL, seeds de catálogo, migraciones de datos | `AAAAMMDD-<nombre>.sql` | Inmutable |
| `rollback/` | Estado previo a un cambio destructivo | `<nombre>-rollback.sql`; al aplicar, toma la fecha del aplicado | Permanente |
| `datos-prueba/` | Fixtures de Playwright, datos de humo, seeds de desarrollo | `<nombre>.sql` | Descartable; no pasa por confirmación ni llega a `aplicados/` |

## Flujo

1. **Propuesta** (`jkmate-propose`): el SQL completo de cada task de BD se escribe en
   `<Formulario>/pendientes/<nombre>.sql` y la task lo referencia. Scripts cortos e idempotentes
   (`CREATE OR ALTER`). Si es destructivo, su respaldo va en `rollback/` (ver Rollback); los datos de
   prueba van directo a `datos-prueba/`.
2. **Confirmación explícita del programador** (`jkmate-apply`), una vez por grupo: el agente muestra
   todos los `.sql` del change en `pendientes/`, con sus respaldos (lista y contenido actual), e
   indica que el destino es DESARROLLO vía `firebird-desarrollo`. Un solo ok autoriza a aplicar todo
   el grupo mostrado. La aprobación del change o un "seguí" genérico **no** valen como confirmación.
   Si un archivo cambia, se agrega o se quita después del ok, hace falta un ok nuevo; un script que
   aparece más adelante necesita su propio ok.
3. **Aplicación**, según si `firebird-desarrollo` está conectado en la sesión:
   - **Por el agente**: requiere que `firebird-desarrollo` esté declarado en el `.mcp.json` local y
     conectado. El agente ejecuta el contenido confirmado, en el orden de las tasks, una sentencia por
     llamada a `mcp__firebird-desarrollo__execute-query`, y se detiene en el primer error sin seguir
     con el resto del grupo (sin rollback: el reporte detalla qué quedó aplicado). Nunca usa
     `execute-batch-queries` para DDL, ni `firebird-clientes` para un script de esta carpeta.
   - **Manual** (fallback): el desarrollador corre los scripts confirmados a mano en DESARROLLO cuando
     el checkout no declara `firebird-desarrollo`, el server no está conectado, o una sentencia fue
     rechazada con `SECURITY_ERROR` por el filtro `validateSql`. En ese último caso el script **no** se reescribe para esquivar el filtro:
     queda intacto en `pendientes/`. `query_database` de `jk3-*` bloquea DDL, así que no sirve para
     esto.
   - **Pedido de aplicarlo en un cliente**: el agente no lo ejecuta; si hace falta, lo corre el
     desarrollador a mano, y esa ejecución no mueve el archivo a `aplicados/`.
4. **Registro**: recién cuando el script se aplicó (por el agente, o tras confirmar el desarrollador
   que lo corrió a mano), se mueve a `<Formulario>/aplicados/AAAAMMDD-nombre.sql` con este encabezado
   en la primera línea, y la task se marca como hecha:

   ```sql
   -- Change: <nombre-change> | Task: <n.m> | Base: desarrollo | Modo: <firebird-desarrollo o manual> | Aplicado: AAAA-MM-DD
   ```

   Si tiene respaldo, se renombra con el mismo prefijo de fecha y se queda en `rollback/`. Los
   encabezados históricos de scripts aplicados antes (`Server: firebird-escritura`,
   `Base: <alias> | Modo: firebird`) quedan como están.

Los scripts que ya estaban en `pendientes/` de changes anteriores siguen el mismo flujo: al
confirmarlos, pueden aplicarse con `firebird-desarrollo`.

## Rollback

Obligatorio solo ante un cambio destructivo sobre algo existente:

- `ALTER`/`DROP`/`CREATE OR ALTER` de un objeto existente → su DDL actual, extraído con
  `extract_ddl` de `jk3-*` (envuelto en `SET TERM`) o, si hace falta el texto exacto, con un `SELECT`
  sobre `RDB$PROCEDURE_SOURCE`/`RDB$PROCEDURE_PARAMETERS` (o el equivalente del objeto) por
  `mcp__firebird-desarrollo__execute-query`. No se usa `isql`: pide la password en la línea de
  comandos.
- `UPDATE`/`DELETE` → el `UPDATE` inverso o un respaldo de las filas afectadas.

Un `CREATE` nuevo o un `INSERT` de catálogo no llevan archivo aparte: el `DROP`/`DELETE` inverso va
en el encabezado del propio script.

El respaldo se escribe junto al pendiente y se confirma con él: después del `ALTER` el cuerpo viejo
ya no se recupera.

**Acentos en bases `ISO8859_1`**: los scripts y respaldos se guardan en UTF-8 y se aplican por
`firebird-desarrollo`, que translitera a `ISO8859_1` al ejecutar (verificado el 2026-10-28: literales,
comparaciones contra datos y variables dentro de un bloque PSQL). Los archivos viejos guardados en
latin-1 también se aplican por esa vía: `partir-sql.ps1` los decodifica sin perder caracteres.

**Caracteres fuera de `ISO8859_1` en DDL**: el trigger de base de datos `DDL_AUDITAR_DB` guarda el
texto de cada DDL en un campo `ISO8859_1`. Un carácter que no existe en ese charset aborta el DDL entero,
**incluso dentro de un comentario**. Ejemplos: guion largo `—`, comillas curvas `" " ' '`, flechas `→`,
emojis. El error es `Cannot transliterate character between character sets, At trigger 'DDL_AUDITAR_DB'`.
Pasó el 2026-11-03 con `PROC_ELIMINAR_INHUMACION`. Los acentos, la `ñ`, `¿` y `¡` sí se aceptan. Antes de
proponer un script, verificá que no tenga caracteres por encima de U+00FF.

Ejecutar un rollback es un cambio más: se copia a `aplicados/AAAAMMDD-revertir-<nombre>.sql` y el
original queda en `rollback/`. Si un respaldo preventivo resulta de un objeto que quedó fuera del
alcance, igual se guarda, con fecha propia y una nota en el encabezado.

## Datos de prueba

Idempotentes (se reejecutan cada vez que se resetea el entorno), con este encabezado:

```sql
-- DATOS DE PRUEBA — NO EJECUTAR EN PRODUCCIÓN
-- Base destino: <entorno> | Change: <openspec/changes/...>
-- Limpieza: <DELETE que lo deshace, o "idempotente: reejecutable">
```

Un dato de catálogo que el sistema necesita para funcionar (estados, tipos, colores) persiste: va por
`pendientes/` → `aplicados/`, aunque sea DML.

## Trazabilidad y migración

Todo DDL en DESARROLLO queda en `DB_AUDITORIA_CAMBIOS` (trigger `DDL_AUDITAR_DB` de
FirebirdMigraciones). Este flujo agrega dos datos a cada fila:

- **Change**: al aplicar por el agente (paso 3), cada `execute-query` que corre una sentencia de un
  script del change, incluidos los rollback, lleva el parámetro `change` con el nombre del change, y
  la fila queda con `NOMBRE_CHANGE`. Los `SELECT` no lo llevan. Si el fork no soporta el parámetro, se
  aplica igual sin él y el agente avisa.
- **Autor**: el login de sesión de `firebird-desarrollo` (`FIREBIRD_LOGIN_*` en `.env`, ver
  `README.md`). Sin login, la fila queda como ANONIMO.

Al archivar, `jkmate-archive` (paso Migración):

1. **Adopta**, con ok propio, las filas pendientes y sin change cuyo objeto aparece en los scripts
   de `aplicados/` del change (los aplicados a mano, por ejemplo). Las muestra con fecha, evento, host,
   proceso y autor, y etiqueta solo las confirmadas, de a una, con `SPDB_ADOPTAR_CAMBIOS_CHANGE`. Es la
   única escritura sobre DESARROLLO fuera de esta carpeta.
2. **Sube** al repositorio central de migraciones las filas del change con ClienteFlutterMigraciones
   (modo consola): primero una previsualización y, solo con un ok explícito sobre ella (distinto del ok
   de los scripts), la subida real. Los conflictos de hash bloquean la subida y se resuelven en
   ClienteFlutterMigraciones.

Lo que no se sube queda pendiente con su change, para subirlo después desde ClienteFlutterMigraciones.
El DDL corrido fuera de este flujo y sin relación con scripts del change queda sin etiqueta y se sube
como siempre. La migración no cambia nada de esta carpeta: los scripts siguen en `aplicados/`.

## Límites conocidos

- **Sin atomicidad multi-sentencia**: cada `execute-query` hace su propio commit. Si falla una
  sentencia intermedia, las anteriores quedan aplicadas. Mitigación: parada inmediata, reporte de lo
  aplicado y `CREATE OR ALTER` para poder reintentar. `execute-batch-queries` no sirve: corre en
  paralelo y sigue tras un error.
- **Falsos positivos de `validateSql`** (ver `mcpFirebird/ISSUE_FILTRO_SEGURIDAD_SQL.md`): en
  bloques PSQL (`CREATE [OR ALTER] PROCEDURE|TRIGGER`, `EXECUTE BLOCK`) el fork solo aplica
  `;\s*DROP`, `xp_cmdshell`, `exec master`/`exec xp_` e `INTO OUTFILE|DUMPFILE`, así que un
  `DELETE`/`UPDATE`/`INSERT`/`UNION` en el cuerpo ya no se rechaza. Siguen pudiendo dar falso
  positivo: un bloque PSQL con `;` seguido de `DROP` (p. ej. `EXECUTE STATEMENT` que arma un `DROP`),
  y DDL que no es bloque PSQL (`CREATE VIEW ... UNION SELECT`, o varias sentencias en un mismo envío
  con `;` seguido de `CREATE`/`ALTER`/`INSERT`...). Ante un `SECURITY_ERROR`, manual; nunca se
  reescribe el script.
- **Metadata en `jk3-*` tras un DDL**: un procedure recién creado con `firebird-desarrollo` se ve al
  instante con `query_database` de `jk3-*`, sin reconectar.

Ver también la regla "Seguridad de datos" en el `CLAUDE.md` raíz del repo.
