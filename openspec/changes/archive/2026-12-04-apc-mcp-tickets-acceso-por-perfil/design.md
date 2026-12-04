# Design

## Context

Ver `proposal.md` (Why). Estado verificado el 2026-12-03.

**Producción (`crear-prod`)**

| Objeto | Estado |
|---|---|
| `MCP_USUARIOS_CLIENTES` | Existe, con 4 filas: DEV-PGAONA y DEV-GOJEDA en 501777; MIREYATEPIC y ALONDRATEPIC en 502194 |
| `EXC_MCP_SIN_ACCESO` | Existe (`'Acceso denegado desde el MCP.'`) |
| 7 funciones `FN_MCP_*` y `PROC_VALIDA_ACCESO_MCP` | Existen |
| 15 de los 17 SPs de la sección 4 del script | Tienen el bloque MCP |
| `GET_ASIGNACION` | Tiene `PROC_VALIDA_ACCESO_MCP('TAREAS_RESPONSABLE')` |
| `PROC_GET_TICKETS_ADMIN_PORTAL` (4.1) | Sin bloque |
| `GET_ASIGNACION_DESARROLLADORES` (4.10) | Sin bloque. Hay un `ALTER` del 2026-12-03 en `DB_AUDITORIA_CAMBIOS`: lo pisó la versión de DESARROLLO |

El resto del script no quedó auditado: o se corrió antes de que existiera el trigger
`DDL_AUDITAR_DB`, o por otra vía.

**DESARROLLO (`CREAR_JK3_DEV`)**

- No tiene ninguno de los objetos nuevos.
- Los 18 SPs no tienen código MCP, y varios difieren de producción porque DESARROLLO va adelante.
  Ejemplo: `PROC_GET_EVTOS_X_USUARIO` es más largo en DESARROLLO aunque no tiene el bloque.
- En `USUARIOS`, DEV-PGAONA y DEV-GOJEDA tienen `DE_CREAR = 0`, y ALONDRATEPIC (15261) no existe.

## Goals / Non-Goals

**Goals:**

- DESARROLLO queda con el mismo modelo de acceso que producción, en los 18 SPs, para que un pase
  futuro no vuelva a quitar el bloque MCP.
- Producción recupera 4.1 y 4.10 sin arrastrar código adelantado de DESARROLLO.

**Non-Goals:**

- Unificar DESARROLLO y producción en el resto del código de esos SPs.
- Convertir el acceso provisorio en uno definitivo: credenciales, roles o el lado .NET del MCP.
- Corregir el bug previo de `PROC_INSERT_MENSAJE_RECLAMO_JK3`, que pisa `COD_PROPUESTA` y
  `COD_SERVICIO_SEPELIO` de todos los mensajes de un ticket al agregar un seguimiento. Queda
  anotado para otro change.

## Decisions

1. **En DESARROLLO, el bloque se injerta sobre el código de DESARROLLO.** Cada script de
   `pendientes/06` a `23` es el DDL actual de DESARROLLO más el bloque MCP de su sección.
   - Alternativa descartada: copiar el fuente de producción. Perdería lo que DESARROLLO tiene
     adelantado.
   - Los "REEMPLAZAR" del script original pasan a ser "AGREGAR": DESARROLLO nunca tuvo las llamadas
     previas a `PROC_VALIDA_ACCESO_MCP('TICKETS' | 'TAREA')`.
   - Si un parámetro que usa el bloque no existe en la versión de DESARROLLO, el script queda
     marcado `-- REVISAR` y se resuelve con el desarrollador antes del ok de `jkmate-apply`.
2. **Los objetos nuevos se toman del script original, sin cambios** (`pendientes/01` a `04`), así
   el texto es igual al de producción. La excepción usa `CREATE OR ALTER EXCEPTION` con el mensaje
   de producción. La tabla usa `CREATE TABLE`, porque en DESARROLLO no existe.
3. **`GET_ASIGNACION` se suma a los SPs.** En producción ya llama a `PROC_VALIDA_ACCESO_MCP` desde
   antes del script. Sin esa llamada en DESARROLLO, el próximo pase de ese SP abriría
   `listar_tareas_responsable` a los usuarios externos.
4. **Las filas de `MCP_USUARIOS_CLIENTES` van en `datos-prueba/`**, no en `pendientes/`. En
   DESARROLLO son para probar, no un catálogo. El script incluye `DE_CREAR = 1` para los dos
   desarrolladores, para que caigan en perfil 1. La fila de ALONDRATEPIC queda afuera porque ese
   usuario no existe en DESARROLLO; MIREYATEPIC cubre el mismo caso.
5. **El parche de producción va en `produccion/` del change, fuera de `db-scripts/`.** Los scripts
   de `db-scripts/` solo se aplican en DESARROLLO. El parche de 4.1 y 4.10 lo corre el
   desarrollador a mano sobre el código actual de producción, con su rollback en
   `produccion/rollback/`.
6. **No hay migración a producción por el repositorio central para este change.** Al archivar se
   pueden subir los DDL al repositorio, pero no se aplican en producción desde
   ClienteFlutterMigraciones:
   - `CREATE TABLE` y `CREATE EXCEPTION` fallarían.
   - Los SPs arrastrarían el código adelantado de DESARROLLO.

   Esa marca se deja explícita en el archive.
7. **Las pruebas se hacen en DESARROLLO con un `EXECUTE BLOCK`**: fija `USER_SESSION.COD_USUARIO`
   con `RDB$SET_CONTEXT` y llama al SP en la misma conexión. Así se simula la sesión del MCP sin
   desplegar el MCP .NET contra DESARROLLO.

## Risks / Trade-offs

- [Un bloque mal injertado en un SP grande (`PROC_GET_TICKETS_ADMIN_PORTAL`, 38K caracteres, con 5
  ramas FOR)] → El diff contra el rollback se revisa antes del ok. Después se prueba como perfil 0
  (sin contexto) y como perfil 1.
- [Regresión para JK3 o el portal] → Sin `USER_SESSION.COD_USUARIO` todas las funciones devuelven
  "permitido". Se corre el smoke de Playwright de los formularios consumidores.
- [4.1 filtra después de `FIRST :P_CANTIDAD`: un externo puede recibir menos filas de las
  pedidas] → Limitación conocida del script original. Se documenta y no se corrige en este change.
- [Producción sigue expuesta hasta que se corra el parche] → El parche de `produccion/` es la
  primera tarea, independiente de DESARROLLO.
- [Un pase manual futuro de otro SP que todavía no tiene el bloque en DESARROLLO] → Mitigado con
  la paridad de los 18 SPs. Un SP nuevo que exponga el MCP tiene que incluir la validación desde
  su change.

## Migration Plan

1. **Producción**: el desarrollador corre `produccion/01` y `02`, después de guardar los rollbacks
   de `produccion/rollback/`.
2. **DESARROLLO**: `jkmate-apply` muestra `pendientes/01` a `23`. Con el ok, los aplica en orden con
   `firebird-desarrollo` y el parámetro `change`. Rollback: `rollback/` por SP, y `DROP` de los
   objetos nuevos en orden inverso (indicado en el encabezado de cada script).
3. **Datos de prueba**: `datos-prueba/mcp-usuarios-clientes.sql`, en DESARROLLO.
4. **Archive**: sin aplicar en producción desde el repositorio (Decisión 6).
