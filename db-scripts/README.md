# db-scripts

Scripts SQL de cambios de base de datos originados en changes de OpenSpec (creación o modificación
de objetos: tablas, procedures, vistas, triggers, índices, etc.).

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
   todos los `.sql` del change en `pendientes/`, con sus respaldos (lista y contenido actual) y un solo ok autoriza a
   aplicar todo el grupo mostrado. La aprobación del change o un "seguí" genérico **no** valen como
   confirmación. Si un archivo cambia, se agrega o se quita después del ok, hace falta un ok nuevo; un
   script que aparece más adelante necesita su propio ok.
3. **Aplicación**, según si el server `firebird-escritura` está conectado en la sesión:
   - **Por el agente** (checkouts con escritura habilitada): requiere que `firebird-escritura` esté
     declarado en el `.mcp.json` local y conectado. Hoy solo DESARROLLO. El agente ejecuta el contenido confirmado, en el orden de las tasks, una
     sentencia por llamada a `execute-query`, y se detiene en el primer error sin seguir con el resto
     del grupo (sin rollback: el reporte detalla qué quedó aplicado). Nunca usa
     `execute-batch-queries` para DDL.
   - **Manual** (fallback): el desarrollador corre los scripts confirmados a mano cuando el checkout no
     declara `firebird-escritura` (todos los de producción), el server no está conectado, o
     una sentencia fue rechazada con `SECURITY_ERROR` por el filtro `validateSql`. En ese último caso
     el script **no** se reescribe para esquivar el filtro: queda intacto en `pendientes/`.
     `query_database` de `jk3-*` bloquea DDL, así que no sirve para esto.
4. **Registro**: recién cuando el script se aplicó (por el agente, o tras confirmar el desarrollador
   que lo corrió a mano), se mueve a `<Formulario>/aplicados/AAAAMMDD-nombre.sql` con este encabezado
   en la primera línea, y la task se marca como hecha:

   ```sql
   -- Change: <nombre-change> | Task: <n.m> | Server: <firebird-escritura o manual> | Aplicado: AAAA-MM-DD
   ```

   Si tiene respaldo, se renombra con el mismo prefijo de fecha y se queda en `rollback/`.

Los scripts que ya estaban en `pendientes/` de changes anteriores siguen el mismo flujo: al
confirmarlos, pueden aplicarse con el server de escritura.

## Rollback

Obligatorio solo ante un cambio destructivo sobre algo existente:

- `ALTER`/`DROP`/`CREATE OR ALTER` de un objeto existente → su DDL actual, extraído con
  `isql -ch <charset> -x` (byte-exacto).
- `UPDATE`/`DELETE` → el `UPDATE` inverso o un respaldo de las filas afectadas.

Un `CREATE` nuevo o un `INSERT` de catálogo no llevan archivo aparte: el `DROP`/`DELETE` inverso va
en el encabezado del propio script.

El respaldo se escribe junto al pendiente y se confirma con él: después del `ALTER` el cuerpo viejo
ya no se recupera. En bases `ISO8859_1`, si tiene literales acentuados que se comparan contra datos,
se guarda en latin-1 y se ejecuta con `-ch ISO8859_1` (avisarlo en el encabezado): pasarlo a UTF-8
cambia los bytes y los literales dejan de matchear.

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

Ver también la regla "Seguridad de datos" en el `CLAUDE.md` raíz del repo.
