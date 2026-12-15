# Tasks

- **Base:** `firebird-clientes`, `base: "tepic-prod"`.
- **Script:**
  [tepic-prod-01-fecha-asiento-nc-refacturadas.sql](../../../db-scripts/TEPIC_NC_FECHA_ASIENTO/otras-bases/tepic-prod-01-fecha-asiento-nc-refacturadas.sql).
  Es de una base de cliente, así que queda fuera del flujo de `pendientes/`.
- **Ejecución (design D4):** una sentencia por llamada. Las que escriben llevan el parámetro
  `change: "apt-fecha-asiento-nc-refacturadas"` y ok explícito. Las consultas de lectura van sin `change`.

## 1. Respaldo en tepic-prod

- [x] 1.1 Pedir al desarrollador el ok de escritura en tepic-prod para este change: la excepción de
  #6957/#6979 venció alrededor del 2026-12-01. Con ok, crear `TMP_FNC_FECHA_BKP` (paso 1 del script) y
  anotarla en `openspec/changes/apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`.

  Verificación: `RDB$RELATIONS` muestra la tabla; la fila figura en `objetos-a-borrar.md`.
- [x] 1.2 Con ok, correr los `INSERT` 2.1 y 2.2 y la consulta R1. Mostrarle R1 al desarrollador.

  Verificación:
  - C1 da T6957 = 1.787 y T6979 = 1.782, con `APLICADAS = 0`. Si no, se explica la diferencia antes de
    seguir;
  - R1 muestra los meses de enero a noviembre de 2026, sin NC con fecha destino en noviembre posterior al
    12/11.

## 2. Cambio de fecha y controles

- [x] 2.1 Con ok sobre R1, correr el `MERGE` de T6957 y su `UPDATE` de `APLICADO`; después, con un ok
  nuevo, los de T6979.

  Verificación: C1 da `APLICADAS` = `N` en los dos orígenes.
- [x] 2.2 Correr C2 y C3.

  Verificación:
  - C2: `FECHA_MAL = 0` y `FCONT_MAL = 0`. Si `MOD_DISTINTO > 0`, se listan esas NC en la nota de 2.3, sin
    tocarlas (design D1);
  - C3: `TIMBRADAS = N` y `ANULADAS = 0`.
- [x] 2.3 Dejar la nota `docs/explorations/fecha-asiento-nc-refacturadas.md` con:
  - R1 (NC y total por mes que se movieron desde noviembre);
  - los controles;
  - la aclaración de que el CFDI conserva la fecha de emisión del 25 y 26/11/2026.

  Comentar la tarea asociada (si el desarrollador la informa) y, con ok sobre el texto, el ticket #72215.

  Verificación: la nota existe y, si se comentó, `listar_comentarios_tarea` o `historial_ticket` muestran el
  comentario.

## Testing

- **Testing automatizado (Playwright):** no aplica. No se tocan formularios.
- **Verificación manual:** el desarrollador abre en `abm/imputyfacturacion` (o en la consulta de
  comprobantes) una NC de cada origen, por ejemplo N-0000-00001190 (#6957, asiento del 03/02/2026) y la NC
  nueva de N-0001-00006499 (#6979). Confirma con una captura que la fecha es la del asiento.

## Workflow follow-up

- La tabla `TMP_FNC_FECHA_BKP` se borra en `apt-limpieza-fin-excepcion-tepic-prod`, cuando el desarrollador
  da por buena la corrección.
- Archivar con `jkmate-archive` cuando 2.3 esté entregada.
