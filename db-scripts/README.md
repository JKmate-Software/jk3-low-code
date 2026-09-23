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

Una carpeta por formulario. Si un change puntual toca más de un formulario (caso raro), el agente
pregunta al desarrollador dónde ubicar el script en lugar de asumir una carpeta.

Las cuatro subcarpetas no son etapas de un mismo camino: `pendientes/` y `aplicados/` sí son dos
momentos del mismo script, pero `rollback/` y `datos-prueba/` son destinos propios. La línea
divisoria no es DDL vs DML — es **persiste vs descartable**.

| Carpeta | Qué va | Nombre de archivo | Ciclo de vida |
|---|---|---|---|
| `pendientes/` | Cualquier script aún no confirmado por el desarrollador | `<nombre>.sql` (sin fecha) | Efímero: o pasa a `aplicados/` o se borra |
| `aplicados/` | Solo lo que cambió la BD y debe persistir: DDL, seeds de catálogo, migraciones de datos reales | `AAAAMMDD-<nombre>.sql` | Inmutable, nunca se borra |
| `rollback/` | Cuerpo original de un objeto antes de un `ALTER`/`DROP`, o el `UPDATE` inverso de un DML destructivo | `AAAAMMDD-<mismo-nombre-que-el-aplicado>-rollback.sql` | Se guarda para siempre |
| `datos-prueba/` | Fixtures de Playwright, datos de humo, seeds de entorno de desarrollo | `<nombre>.sql` (sin fecha — son reejecutables) | Vive mientras sirva; se puede borrar sin culpa |

## Flujo

1. Al proponer/aplicar un change de OpenSpec que requiere un cambio de BD, el agente escribe el
   script propuesto en `<Formulario>/pendientes/<nombre>.sql`.
2. El agente **nunca ejecuta DDL/INSERT sin confirmación explícita** del desarrollador humano.
3. Tras la confirmación:
   - Si el agente puede ejecutar el script (p. ej. vía la tool MCP `query_database`), lo corre y
     luego mueve el archivo a `aplicados/` con prefijo de fecha: `AAAAMMDD-nombre.sql`.
   - Si no puede ejecutarlo, le pide al desarrollador que lo corra manualmente. Recién cuando el
     desarrollador confirma que lo aplicó, el agente mueve el archivo a `aplicados/` con el mismo
     prefijo de fecha.

Ver también la regla "Seguridad de datos" en el `CLAUDE.md` raíz del repo.

## Rollback

### Cuándo es obligatorio

No en todo script. El disparador es **destructivo sobre algo preexistente**:

| Operación | ¿Archivo en `rollback/`? |
|---|---|
| `ALTER` / `DROP` / `CREATE OR ALTER` sobre un objeto que **ya existía** | **Sí** — guardar el DDL actual antes de tocar nada |
| `UPDATE` / `DELETE` sobre datos existentes | **Sí** — guardar el `UPDATE` inverso, o un respaldo de las filas afectadas |
| `CREATE` de un objeto nuevo | No — el rollback es un `DROP` de una línea, va documentado en el encabezado del propio script |
| `INSERT` de catálogo nuevo | No — el `DELETE` correspondiente va en el encabezado del propio script |

### Cómo se extrae

El respaldo se escribe **junto** al script pendiente, no después: una vez que el `ALTER` corrió, el
cuerpo viejo ya no se puede recuperar. Para procedures/vistas/triggers, extraer el cuerpo actual con
`isql -ch <charset> -x` (extracción byte-exacta, sin transliterar).

**Ojo con el encoding**: la base HONDURAS es `ISO8859_1`. Si el cuerpo original tiene literales
acentuados que se comparan contra datos (no solo mensajes de error), guardar el archivo en latin-1 y
ejecutarlo con `-ch ISO8859_1`; reguardarlo como UTF-8 cambia los bytes, los literales dejan de
matchear y el rollback rompe lo que pretendía arreglar. Dejar esa advertencia en el encabezado del
archivo cuando aplique.

### Cuando el rollback se ejecuta de verdad

**No** se mueve a `aplicados/` — ahí se perdería el respaldo. Se copia como
`aplicados/AAAAMMDD-revertir-<nombre>.sql` (porque sí cambió la base y eso debe quedar en el
historial) y el original se queda en `rollback/`.

## Datos de prueba

Fixtures y seeds descartables: nunca entran en el flujo de confirmación-y-mover, nunca van a
`aplicados/`, y `datos-prueba/` es su lugar definitivo, no una sala de espera.

Deben ser **idempotentes** (reejecutables sin duplicar), porque en la práctica se corren de nuevo
cada vez que se resetea el entorno. Y llevan este encabezado obligatorio:

```sql
-- DATOS DE PRUEBA — NO EJECUTAR EN PRODUCCIÓN
-- Base destino: <entorno>   |   Change: <openspec/changes/...>
-- Limpieza: <el DELETE que deshace esto, o "idempotente: reejecutable">
```

## Casos que suelen confundir

- Un `INSERT`/`UPDATE` de datos de catálogo que el sistema necesita para funcionar (estados, colores,
  tipos) **persiste**: va a `aplicados/` como cualquier DDL, no a `datos-prueba/`.
- Un script que revierte un cambio anterior y se aplicó de verdad es un cambio más: va a `aplicados/`
  con su fecha, aunque su contenido sea una vuelta atrás.
- Un respaldo preventivo de un objeto que al final quedó fuera del alcance del change igual se guarda
  en `rollback/`, con fecha propia y una nota en el encabezado de que no es el rollback de ningún
  aplicado.
