## Context

Ver proposal.md - Why. Estado verificado en `AREVALO64_FINISHED` (Firebird 3.0.13) con
`firebird-lectura` el 2026-10-22:

- Ninguna de las 11 columnas nuevas existe todavía.
- `DET_ORDENES_MEDICAS.PRACTICA` y `DIAGNOSTICO` son `VARCHAR(100)` con dominio implícito
  (`RDB$3265659`/`RDB$3265660`).
- `T_BOOLEAN` es `SMALLINT` con `CHECK (VALUE IN (0,1))` y `DEFAULT 0`.
- Las dos tablas tienen 0 filas.
- No hay vistas dependientes. Los SPs que dependen de las tablas están listados en proposal.md -
  Impact.

## Goals / Non-Goals

**Goals:**
- Un solo script de DDL, corto y en orden fijo, que deje ambas tablas listas para las tareas
  siguientes del ABM.
- Respaldo del DDL previo de las dos tablas antes de alterarlas.

**Non-Goals:**
- Recompilar o modificar SPs, vistas o triggers. Si aparece un dependiente que necesite
  recompilarse, se para y se decide con el desarrollador (task 1.2).
- Cargar datos en las columnas nuevas para las órdenes existentes.

## Decisions

- **Columnas nullable sin FK.** Los códigos (`COD_OBRA_SOCIAL`, `COD_MATRICULA_MEDICO`,
  `COD_PRACTICA`, `COD_DIAGNOSTICO`...) son ids de funciones externas, igual que en el Recetario.
  Una FK local fallaría con ids que la base no conoce. Alternativa descartada: crear la FK contra
  `CODIGOS_CIES_10`, que queda fuera de alcance según la tarea.
- **`CONFIDENCIAL` con el dominio `T_BOOLEAN`**, por convención del proyecto para flags 0/1.
  Hoy las tablas están vacías, así que no quedan filas previas con NULL. Igual, un `INSERT` que
  pase `CONFIDENCIAL` explícitamente en NULL lo deja en NULL, porque la columna admite nulos: los
  SPs de lectura de las otras tareas tienen que usar `COALESCE(CONFIDENCIAL, 0)`.
- **`ALTER COLUMN ... TYPE VARCHAR(200)` en lugar de una columna nueva con copia.** Ampliar un
  VARCHAR es un cambio de metadatos: Firebird no reescribe filas ni pierde datos. Contra: no tiene
  vuelta atrás por DDL, porque Firebird no deja achicar un VARCHAR. Se acepta: el tamaño mayor no
  rompe a ningún consumidor que lea esos campos.
- **Script plano en lugar de `EXECUTE BLOCK` idempotente.** Son 13 `ALTER` simples, que
  `jkmate-apply` ejecuta de a una sentencia y frena en el primer error. Envolverlos en
  `EXECUTE BLOCK` + `EXECUTE STATEMENT` con chequeo en `RDB$RELATION_FIELDS` los haría reejecutables,
  pero más difíciles de leer y validar. Si falla a mitad, el reporte de `jkmate-apply` dice qué
  sentencias se aplicaron y el resto se corre a mano.

## Risks / Trade-offs

- [`PROC_INSERTA_DET_ORDEN_MEDICA` sigue recibiendo `PRACTICA`/`DIAGNOSTICO` en `VARCHAR(100)` y
  `PROC_GET_ORDENES_MEDICAS` los devuelve en `VARCHAR(100)` (`DIAGNOSTICO`/`EXAMEN`)] → Para
  Firebird 3 no es un bloqueo: el `ALTER COLUMN TYPE` se aplica igual porque no hay vistas
  dependientes. El efecto es que el ABM no aprovecha los 200 caracteres hasta que la tarea del SP
  de grabación y lectura amplíe esos parámetros. Mientras tanto, si una fila con más de 100
  caracteres se carga por otra vía, `PROC_GET_ORDENES_MEDICAS` falla con string truncation. Hoy no
  hay filas.
- [El estado de la base cambia entre la verificación (2026-10-22) y la aplicación] → La task 1.1
  repite la consulta justo antes de aplicar.
- [La ampliación a 200 no se revierte] → El rollback solo saca las columnas agregadas. Documentado
  en el encabezado del respaldo.
- [`ALTER TABLE` necesita acceso exclusivo a la tabla en uso] → Aplicarlo en DESARROLLO sin
  sesiones abiertas sobre el ABM.

## Migration Plan

1. Verificar el estado actual y los dependientes (tasks 1.1 y 1.2).
2. Extraer el DDL previo a `rollback/` (task 1.3).
3. `jkmate-apply` muestra script + respaldo y espera el ok explícito del programador. Después lo
   ejecuta con `firebird-escritura` o lo corre el desarrollador a mano.
4. Mover el script a `aplicados/` y verificar (tasks 2.x y 3.x).

Rollback: los `ALTER TABLE ... DROP` de las 11 columnas agregadas, en el encabezado del respaldo.
`PRACTICA`/`DIAGNOSTICO` siguen en 200.
