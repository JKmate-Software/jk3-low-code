## Context

Ver `proposal.md` - Why/What Changes. Estado verificado del procedure actual
(`PROC_GET_ASIENTOS_X_ANULAR`, DDL leído con `extract_ddl`):

```sql
CREATE OR ALTER PROCEDURE PROC_GET_ASIENTOS_X_ANULAR (
    FECHA_DESDE DATE, FECHA_HASTA DATE,
    CODIGO_ASIENTO_DESDE INTEGER, CODIGO_ASIENTO_HASTA INTEGER,
    COD_EMPRESA INTEGER, COD_DATO_EJERCICIO INTEGER,
    PNRO_COMPROBANTE VARCHAR(15)
)
RETURNS (
    FECHA DATE, CODIGO_ASIENTO INTEGER, DESCRIPCION VARCHAR(50),
    NRO_COMPROBANTE VARCHAR(15), COD_ASIENTO INTEGER,
    DEBE NUMERIC(18,3), HABER NUMERIC(18,3), TOTAL NUMERIC(18,3),
    RESULTADO SMALLINT, MENSAJE_ERROR VARCHAR(200)
)
```

Tiene dos ramas totalmente distintas según si vino `PNRO_COMPROBANTE`:

- **Rama "por comprobante"** (`PNRO_COMPROBANTE` no nulo): un único `FOR SELECT ... UNION ... UNION
  ... DO` con 3 SELECT (fondos / comprobantes de proveedores / comprobantes por talonario).
- **Rama "general"** (`PNRO_COMPROBANTE` nulo): un `FOR SELECT` agrupado por asiento, y dentro del
  `DO` resuelve `NRO_COMPROBANTE` con un `SELECT FIRST 1` a `MOVIMIENTOS_FONDOS` y, si no encontró,
  un segundo `SELECT FIRST 1` a `ASIENTOS_MODULOS`.

`MOVIMIENTOS_FONDOS.MODULO` y `ASIENTOS_MODULOS.MODULO` son ambos `VARCHAR(10)` (confirmado
consultando `RDB$RELATION_FIELDS`/`RDB$FIELDS`), con valores como `MOD_COMPRA`, `MOD_FONDOS`,
`MOD_FUNERA`, `MOD_VENTAS`, `MOD_PERSON`.

`JKMT_DONDE_SE_USA('PROC_GET_ASIENTOS_X_ANULAR', NULL, NULL, NULL)` confirma un único consumidor:
webservice `asiento_x_anular` (`DATASET_SQL`, `SELECT *`) usado solo por
`abm/anulacionasientos` (control `bactualizar`, evento `BACTUALIZAR_CLICK`).

## Goals / Non-Goals

**Goals:**
- Resolver `MODULO` dentro del mismo procedure, sin consultas adicionales por fila más allá de las
  que ya hace cada rama.
- Preservar exactamente la cantidad de filas y el valor de las columnas existentes en ambas ramas.

**Non-Goals:**
- Traducir el código de módulo a una etiqueta legible (ver tabla `MODULOS`, no se toca en este
  change).
- Cualquier lógica de `PROC_ANULAR_ASIENTOS` / `_JK3` / `_MASIVO` (la anulación en sí no cambia).

## Decisions

### Decisión 1 — Rama "por comprobante": subselect correlacionado idéntico en las 3 ramas del UNION
El `UNION` (sin `ALL`) deduplica por el conjunto completo de columnas proyectadas. Si `MODULO` se
resolviera con un `JOIN` a `MOVIMIENTOS_FONDOS`/`ASIENTOS_MODULOS` distinto en cada uno de los 3
`SELECT`, un asiento con más de un registro de módulo asociado (mismo comprobante y total, distinto
`MODULO`) dejaría de deduplicarse igual que hoy y el procedure devolvería una fila de más — justo en
una grilla pensada para anular en lote, donde una fila duplicada significa intentar anular el mismo
asiento dos veces.

En cambio, se usa el mismo subselect escalar en los 3 `SELECT` del `UNION`:

```sql
COALESCE(
  (SELECT MIN(MF2.MODULO) FROM MOVIMIENTOS_FONDOS MF2
    WHERE MF2.COD_ASIENTO_CONTABLE = A.COD_ASIENTO),
  (SELECT MIN(AM2.MODULO) FROM ASIENTOS_MODULOS AM2
    WHERE AM2.COD_ASIENTO_CONTABLE = A.COD_ASIENTO)
) AS MODULO
```

Al ser una expresión idéntica en las 3 ramas (mismo alias `A`, ya presente en las 3), la clave de
deduplicación del `UNION` no cambia respecto de hoy: la cantidad de filas se preserva.

`MIN` en vez de `FIRST 1`/subselect no correlacionado: dentro de un subselect escalar de `SELECT`
list no se puede usar `FIRST 1` combinado con más de una fila candidata sin un `ORDER BY`
determinístico; `MIN` da un resultado estable sin depender de orden físico. Alternativa descartada:
un `LEFT JOIN` a una subquery ya agregada (`GROUP BY COD_ASIENTO_CONTABLE`) — funcionalmente
equivalente pero más costoso de mantener en un `UNION` de 3 ramas que ya son largas; el subselect
correlacionado es la extensión mínima sobre el SQL existente.

### Decisión 2 — Rama general: extender los dos `SELECT FIRST 1` ya existentes, no reusar el `IF` de `NRO_COMPROBANTE`
El `IF (:NRO_COMPROBANTE IS NULL)` actual dispara por "no until encontré número de comprobante", no
por "el asiento no vino de fondos". Un asiento con registro en `MOVIMIENTOS_FONDOS` pero con
`NRO_COMPROBANTE` `NULL` en ese registro entra igual al segundo `SELECT` (`ASIENTOS_MODULOS`). Si
`MODULO` se resolviera con el mismo `INTO` que arma ese `IF`, ese caso pisaría el módulo correcto
(fondos) con el de `ASIENTOS_MODULOS` — o con `NULL` si tampoco hay registro ahí. Este es
exactamente el "caso borde obligatorio" de los criterios de aceptación.

Solución: extender cada `SELECT FIRST 1` para traer también `MODULO`, con una variable auxiliar para
poder aplicar `COALESCE` sin pisar el valor ya resuelto en el primer `SELECT`:

```sql
MODULO = NULL;

SELECT FIRST 1 M.NRO_COMPROBANTE, M.MODULO
FROM MOVIMIENTOS_FONDOS M
WHERE M.COD_ASIENTO_CONTABLE = :COD_ASIENTO
INTO :NRO_COMPROBANTE, :MODULO;

IF (:NRO_COMPROBANTE IS NULL) THEN
BEGIN
  SELECT FIRST 1 COALESCE(C.NRO_COMPROBANTE, M.NRO_COMPROBANTE), M.MODULO
  FROM ASIENTOS_MODULOS M
  LEFT OUTER JOIN COMPROBANTES_PROVEEDORES C
    ON C.COD_COMPROBANTE_PROVEEDOR = M.COD_COMPROBANTE_PROVEEDOR
  WHERE M.COD_ASIENTO_CONTABLE = :COD_ASIENTO
  INTO :NRO_COMPROBANTE, :MODULO_AUX;

  MODULO = COALESCE(:MODULO, :MODULO_AUX);
END
```

Requiere `DECLARE VARIABLE MODULO_AUX VARCHAR(10);` junto a las variables ya declaradas
(`COD_COMPROBANTE_PROV`, `COD_TALONARIO`). Cero consultas nuevas por fila: se reusan los mismos dos
`SELECT FIRST 1` que ya resuelven `NRO_COMPROBANTE`.

### Decisión 3 — Firma del SP: `MODULO` entre `TOTAL` y `RESULTADO`
Se agrega como último campo de datos, antes del contrato `RESULTADO`/`MENSAJE_ERROR` (convención
JKmate de que ese par siempre cierra el `RETURNS`). Tipo `VARCHAR(10)`, copiado exacto de
`MOVIMIENTOS_FONDOS.MODULO`/`ASIENTOS_MODULOS.MODULO` (mismo tipo en ambas).

### Decisión 4 — Webservice sin cambios
`asiento_x_anular` es `DATASET_SQL` con `SELECT * FROM PROC_GET_ASIENTOS_X_ANULAR(...)`: el campo
nuevo llega solo, sin tocar su definición.

### Decisión 5 — Grilla sin cambios de JS
`FuncionesGrillas.llenarGrilla('gridasientos', resultados)` mapea columnas por nombre de campo del
dataset. Alcanza con `agregar_columna_grilla` sobre el control `100081467` (`DATASET: "MODULO"`,
posición después de `NRO_COMPROBANTE`) + `compilar_y_previsualizar`. No hace falta tocar ningún
evento existente.

## Risks / Trade-offs

- [El script `ALTER PROCEDURE` requiere reescribir el cuerpo completo del procedure (Firebird no
  soporta `ALTER` incremental de la lógica interna)] → el script en
  `db-scripts/anulacionasientos/pendientes/` debe tomar como base el DDL actual ya extraído en este
  design y aplicar únicamente las Decisiones 1–3, sin tocar el resto de la lógica (cálculo de
  `TOTAL`, filtros de fecha/empresa/ejercicio).
- [Riesgo de reintroducir el bug de deduplicación del `UNION` si a futuro alguien agrega otra
  columna a esa rama sin el mismo cuidado] → la Decisión 1 y su razonamiento quedan documentados acá
  y en el comentario del script SQL, para que un cambio futuro sobre ese `UNION` no repita el error.
- Riesgo de negocio ya cubierto por el impacto medido (`proposal.md` - Impact): único consumidor,
  riesgo BAJO por ser una columna de resultado nueva.
