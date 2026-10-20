## Context

`TALONARIOS.DESCRIPCION` es `VARCHAR(50) NOT NULL` con constraint `UNIQUE (DESCRIPCION)` (`UK_TALONARIOS`). Hoy (`SELECT COUNT(*) FROM TALONARIOS WHERE DESCRIPCION LIKE '%"%'` → 0) no hay registros afectados: este script es preventivo, pensado para limpiar cualquier valor que ese proceso genérico llegue a introducir con comillas dobles en el futuro, no para resolver un incidente de datos actual. Ver `proposal.md` - Why.

## Goals / Non-Goals

**Goals:**
- Dejar un script de `UPDATE` idempotente y seguro para ejecutar contra `TALONARIOS.DESCRIPCION`, que reemplace `"` por `'` en los valores existentes.

**Non-Goals:**
- No se modifica el proceso genérico que puede introducir comillas dobles en `DESCRIPCION` (decisión explícita del desarrollador, fuera de alcance de este change).
- No se modifica el JS del lado cliente que arma el JSON a partir de este dato — no se identificó el formulario/evento puntual y el desarrollador no lo pidió.
- No se agrega validación de entrada (constraint, trigger) que impida cargar comillas dobles a futuro — el alcance es solo corrección de datos existentes.

## Decisions

**Reemplazo con `REPLACE` + filtro `CONTAINING`**: se usa `REPLACE(DESCRIPCION, '"', '''')` (en Firebird, `''''` es la comilla simple literal escapada) acotado con `WHERE DESCRIPCION CONTAINING '"'`. Alternativa descartada: actualizar la tabla completa sin filtro — innecesario (`REPLACE` sobre un valor sin `"` es un no-op, pero el `WHERE` evita tocar filas que no lo necesitan y deja el `UPDATE` audit-friendly: el motor solo reporta como modificadas las filas realmente afectadas).

```sql
UPDATE TALONARIOS
SET DESCRIPCION = REPLACE(DESCRIPCION, '"', '''')
WHERE DESCRIPCION CONTAINING '"';
```

**Idempotencia**: el script puede re-ejecutarse sin efecto adicional — una vez reemplazadas las comillas dobles, el `WHERE` ya no matchea esas filas.

**Ubicación del script**: `db-scripts/talonarios/pendientes/` en vez de la carpeta de un formulario. `TALONARIOS` es consumida por más de 100 stored procedures en todo el sistema (verificado con `get_dependencies`) sin un dueño de formulario claro; se confirmó con el desarrollador durante la exploración usar una carpeta genérica por tema.

## Risks / Trade-offs

- **[Riesgo] Violación de `UK_TALONARIOS`**: si el reemplazo hiciera que dos descripciones distintas quedaran idénticas (ej. `Talonario "A"` y `Talonario 'A'` coexistiendo), el `UPDATE` falla en esa fila puntual por la constraint `UNIQUE (DESCRIPCION)`. → **Mitigación**: es el comportamiento esperado y aceptable — falla explícita y visible (el desarrollador ve el error y decide caso por caso), no corrompe ni pisa datos. Hoy no aplica: 0 filas afectadas en la instancia actual.
- **[Riesgo] El proceso genérico sigue pudiendo introducir comillas dobles después de correr el script** (la causa raíz queda sin tocar por decisión explícita de alcance). → **Mitigación**: ninguna en este change; si vuelve a aparecer el problema, este mismo script puede re-ejecutarse (es idempotente).

## Migration Plan

1. El script queda en `db-scripts/talonarios/pendientes/dm-fix-comillas-descripcion-talonarios.sql`, sin ejecutarse.
2. Ejecución solo tras confirmación explícita del desarrollador (regla del repo - `CLAUDE.md`, sección "Seguridad de datos"), vía `query_database` si el agente puede, o manualmente por el desarrollador si no.
3. Tras confirmarse la ejecución, el archivo se mueve a `db-scripts/talonarios/aplicados/` con prefijo de fecha (`AAAAMMDD-dm-fix-comillas-descripcion-talonarios.sql`).
4. **Rollback**: no aplica un rollback automático — el `UPDATE` es una normalización de texto (`"` → `'`) sin pérdida de información estructural; si hiciera falta revertir un valor puntual, se corrige a mano ese registro desde el formulario correspondiente.
