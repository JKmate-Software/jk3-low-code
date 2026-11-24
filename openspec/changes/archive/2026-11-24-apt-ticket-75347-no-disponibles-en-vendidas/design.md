## Context

`PROC_GET_INVENTARIO_MANZANA` es igual en DESARROLLO y en tepic-prod (la versión del change
`2026-11-12-rg-inventario-libres-fecha-corte`, verificada contra `RDB$PROCEDURE_SOURCE` el 2026-11-24).
Hoy calcula `VENDIDAS_*` y `LIBRES_*` con dos condiciones independientes. Las parcelas que no cumplen
ninguna de las dos (estado permanente no disponible y sin contrato vigente al corte) quedan fuera del
reporte. Ver proposal.md, Why.

Estados de Tepic que caen en ese hueco (`PERMANENTE = 1`, `DISPONIBLE_VENTA = 0`): PROPIEDAD VENDIDA,
PROPIEDAD OCUPADA, RESERVAS ESPECIALES, JURIDICO-OCUPADA, VENDEIDA A VERIFICAR MIG y FORESTACION (ARBOL)
(`INHABILITADA = 1`, hoy sin parcelas).

Comprobado en tepic-prod con el SP actual: el stock a la fecha de corte ya responde bien (ETERNIDAD da
0/1349, 8/1341 y 15/1334 al 31/10, 10/11 y 24/11). Lo único que no cierra es el hueco de los no
disponibles.

## Goals / Non-Goals

**Goals:**
- `CAPACIDAD = VENDIDAS + LIBRES` y `CONSTRUIDAS = VENDIDAS_CONSTRUIDAS + LIBRES_CONSTRUIDAS` en
  cualquier manzana y fecha de corte.
- Mantener intactos la regla de libres al corte y la firma.

**Non-Goals:**
- Columna aparte de "no disponibles": el desarrollador definió que van en Vendidas.
- Corregir datos (PROPIEDAD VENDIDA sin contrato, LIBRE con contrato vigente): es tarea de soporte.
- Capacidad histórica (parcelas dadas de alta después del corte): `PARCELA` no tiene fecha de alta.

## Decisions

1. **Vendidas = complemento aritmético de libres**: `VENDIDAS_TOTAL = CAPACIDAD_TOTAL - LIBRES_TOTAL` y
   `VENDIDAS_CONSTRUIDAS = CONSTRUIDAS_TOTAL - LIBRES_CONSTRUIDAS`. La condición de libres ya es una
   partición exacta: las parcelas no libres son las que tienen contrato vigente al corte, más las de
   estado permanente no disponible sin contrato posterior al corte. `CONSTRUIDAS_TOTAL` usa por parcela
   la misma condición de obra que el `IIF` de `LIBRES_CONSTRUIDAS` (`OBRA_FINALIZADA = 1` y
   `FECHA_DESDE < corte`), así que la resta de construidas también es exacta.
   - *Alternativa descartada: una tercera consulta con la condición explícita de "no disponible sin
     contrato" sumada a vendidas.* Repite la lógica de libres negada, con riesgo de que las dos se
     desalineen en el futuro. Además suma otro `EXISTS` correlacionado, que en tepic-prod es lento.
   - *Alternativa descartada: volver a `LIBRES = CAPACIDAD - VENDIDAS`.* Reabre el bug del 14/09.
2. **Se elimina la consulta de vendidas por contrato.** Con la resta deja de hacer falta y el SP pasa
   de cuatro a tres `SELECT` por manzana, uno menos con `EXISTS` correlacionado. Eso mejora el tiempo en
   tepic-prod.
3. **Todo estado no libre sin excepción**, incluso `INHABILITADA = 1` (FORESTACION). Es el criterio
   pedido ("reservas especiales y estados similares van en Vendidas") y garantiza que el total cierre.
   Hoy no hay parcelas inhabilitadas en Tepic.
4. **`CREATE OR ALTER` completo**, con el encabezado de comentario actualizado. El respaldo sale de
   DESARROLLO.

## Risks / Trade-offs

- [Lo que el reporte llama "vendidas" ahora incluye ocupadas o migradas sin contrato, reservas
  especiales y jurídicas] → Es la definición del negocio. Queda documentado en la spec y en el mensaje
  al cliente.
- [Si en el futuro un estado inhabilitado (p. ej. forestación) tiene parcelas, se cuenta como vendido]
  → Hoy son 0 parcelas. Si molesta, que sea un change propio, con su propia columna.
- [Una parcela que pasó a un estado no disponible después del corte, sin contrato, se cuenta como
  vendida también al corte] → El mismo límite del change anterior: no hay historial de estados.

## Migration Plan

1. Respaldo de la versión actual de DESARROLLO en
   `db-scripts/inventario_jardines/rollback/inventario-no-disponibles-en-vendidas-rollback.sql`.
2. `jkmate-apply` aplica `pendientes/inventario-no-disponibles-en-vendidas.sql` en DESARROLLO, con la
   confirmación del desarrollador.
3. Verificación con datos de Tepic: el desarrollador aplica el script a mano en `tepic-test` y compara
   NAZARET y ETERNIDAD con varias fechas de corte.
4. Al archivar, `jkmate-archive` sube el DDL al repositorio de migraciones.

Rollback: aplicar el respaldo, que es la misma versión que tiene tepic-prod.
