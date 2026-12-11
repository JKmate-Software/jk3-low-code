# Design

## Context

Ver `proposal.md` (Why). Circuito relevado el 2026-12-11 en DESARROLLO y en la copia local de Zunda (`firebird-zunda`):

```
abm/ImpresionComprobantes (FORM_SCRIPTS) -> WS PROC_ASIG_NROCOMP_PREIMPPREJK3(TRANSACCION, COD_TALONARIO, FECHA)
   por cada COD_PREIMPRESION seleccionado en SEMI_PREIMPRESION_COMPROBANTES:
     UPDATE PRE_COMPROBANTES      SET NRO_COMPROBANTE, LETRA, COD_ESTADO_COMPROBANTE, FECHA
     UPDATE PRE_DET_COMPROBANTES  SET NRO_COMPROBANTE, COD_TALONARIO      <- solo en Zunda
     (avance de NUMEROS_EMITIR / TALONARIOS.NUMERO_DISPONIBLE)
     PREIMP_ACTUALIZAR_COMPROBANTES(COD_TALONARIO, NRO, NRO, 0)
        INSERT INTO VENCIMIENTOS_COMPROBANTES ... FROM PRE_VENCIMIENTOS_COMPROBANTES
        WHERE COD_TALONARIO = :COD_TALONARIO AND NRO_COMPROBANTE BETWEEN ...   <- NRO en NULL: 0 filas
     PREIMP_REGISTRAR_COMPROBANTES(COD_TALONARIO, NRO, NRO, 1)
```

- `PRE_VENCIMIENTOS_COMPROBANTES`: PK `COD_PREIMPRESION` + `ORDEN`; FK a `PRE_COMPROBANTES` por `COD_PREIMPRESION` (cascade), FK a `TALONARIOS` por `COD_TALONARIO`. La emisión (`EMITIR_COMP_FECHAS_CONF_FDD_FHH` / `EMITIR_COMP_FECHAS_CONF2`) la llena con `COD_TALONARIO` y deja `NRO_COMPROBANTE` en NULL.
- Ningún SP ni trigger, en ninguna de las dos bases, actualiza `NRO_COMPROBANTE` de `PRE_VENCIMIENTOS_COMPROBANTES`. En Zunda `VENCIMIENTOS_COMPROBANTES` está vacía: el circuito nunca se usó hasta el change anterior.
- `PROC_ASIG_NROCOMP_PREIMPPREJK3` difiere entre bases (hash 395177399455552830 en DESARROLLO, 5423087006436625000 en Zunda). La única diferencia es el `UPDATE PRE_DET_COMPROBANTES` que tiene Zunda.
- `PREIMP_ACTUALIZAR_COMPROBANTES` y `PROC_ASIG_NROCOMP_PREIMPPRESION` son iguales en las dos bases. El segundo (webservice 111121168) no llama a `PREIMP_ACTUALIZAR_COMPROBANTES`, así que este problema no lo afecta.
- `PREIMP_REGISTRAR_COMPROBANTES` no borra `PRE_COMPROBANTES` (su `DELETE` está comentado). Por eso los precomprobantes ya impresos conservan sus `PRE_VENCIMIENTOS_COMPROBANTES` y se pueden recuperar.

## Goals / Non-Goals

**Goals:**
- Que un cupón impreso desde `abm/ImpresionComprobantes` tenga en `VENCIMIENTOS_COMPROBANTES` los vencimientos con los que se emitió.
- Que DESARROLLO y Zunda queden con el mismo fuente de `PROC_ASIG_NROCOMP_PREIMPPREJK3`.

**Non-Goals:**
- Tocar `PREIMP_ACTUALIZAR_COMPROBANTES` (por ejemplo, para copiar `DESCUENTO`), los reportes del cupón o la cobranza.
- Numerar las demás `PRE_DET_*`.
- Corregir `PROC_ASIG_NROCOMP_PREIMPPRESION`.
- Recuperar en Zunda los cupones ya impresos: no es un script de `db-scripts/` (que nunca se aplican en bases de cliente). Lo corre el desarrollador a mano.

## Decisions

### D1. Numerar en el SP que asigna el número, no en `PREIMP_ACTUALIZAR_COMPROBANTES`
`PROC_ASIG_NROCOMP_PREIMPPREJK3` ya numera las tablas `PRE_*` por `COD_PREIMPRESION` (`PRE_COMPROBANTES`, `PRE_DET_COMPROBANTES`). Se agrega otro `UPDATE`, igual al de `PRE_DET_COMPROBANTES`:
```sql
UPDATE PRE_VENCIMIENTOS_COMPROBANTES SET NRO_COMPROBANTE=:NRO_COMPROBANTE, COD_TALONARIO=:COD_TALONARIO
WHERE COD_PREIMPRESION=:COD_PREIMPRESION;
```
Va antes de `EXECUTE PROCEDURE PREIMP_ACTUALIZAR_COMPROBANTES`.
- Alternativa descartada: cambiar `PREIMP_ACTUALIZAR_COMPROBANTES` para que lea los vencimientos con un join a `PRE_COMPROBANTES`. Es un SP compartido por más circuitos, incluido el registro de cancelación, y cambiar su filtro afecta a todos. El patrón existente es numerar las hijas en el SP que asigna el número.
- `COD_TALONARIO` se setea aunque la emisión ya lo cargue: así no depende de que cada SP de emisión lo haga, igual que con `PRE_DET_COMPROBANTES`.

### D2. Partir de la versión de Zunda
El script es el fuente de Zunda más el `UPDATE` de D1 y un encabezado de comentario (Nombre / Descripción / Última modificación, `firebird-conventions`). Con esto, DESARROLLO también numera `PRE_DET_COMPROBANTES`. Ese es el comportamiento correcto: sin él, el detalle no llega a `DET_COMPROBANTES`. Así queda un solo fuente para pasar a Zunda y al resto de los clientes.
- Sin `WHEN ... DO` y sin cambiar la firma ni el contrato: es un SP heredado sin `RESULTADO`/`MENSAJE_ERROR`, y se mantiene así.
- Alternativa descartada: partir de DESARROLLO y agregar solo vencimientos. Los dos fuentes seguirían distintos y el pase a Zunda pisaría su `UPDATE PRE_DET_COMPROBANTES`.

### D3. Recuperación de los cupones ya impresos en Zunda (manual, fuera del change)
Los comprobantes impresos antes de este change tienen sus vencimientos en `PRE_VENCIMIENTOS_COMPROBANTES`, y su `PRE_COMPROBANTES` tiene el `NRO_COMPROBANTE`. Un `INSERT INTO VENCIMIENTOS_COMPROBANTES ... SELECT` con join por `COD_PREIMPRESION`, que copie solo lo que falta (`NOT EXISTS`), los recupera. Lo corre el desarrollador en la base de Zunda, primero con el `SELECT` de control. No forma parte de `db-scripts/`.

## Risks / Trade-offs

- [En DESARROLLO cambia la impresión de cualquier precomprobante: `PRE_DET_COMPROBANTES` empieza a numerarse y `DET_COMPROBANTES` se llena] -> es lo que ya hace Zunda y lo que espera `PREIMP_ACTUALIZAR_COMPROBANTES`. Se verifica al imprimir en 3.1.
- [Otros clientes con su propia versión de `PROC_ASIG_NROCOMP_PREIMPPREJK3`] -> la migración por ClienteFlutterMigraciones la pisa con la de este change. Antes de subirla, comparar el hash del SP en las bases de los clientes disponibles en `firebird-clientes`.
- [`DESCUENTO` no llega a `VENCIMIENTOS_COMPROBANTES`] -> fuera de alcance por decisión del desarrollador. Queda anotado en el Workflow follow-up para consultarlo con el cliente.

## Migration Plan

1. Rollback de la versión vigente en DESARROLLO y aplicación del script con `jkmate-apply`.
2. Prueba de impresión en PLENITEST con el precomprobante 270900 (emitido en el change anterior con dos vencimientos).
3. Pase a Zunda: solo `PROC_ASIG_NROCOMP_PREIMPPREJK3`, sin cambios de formulario ni de webservice. Después, la recuperación manual de D3.
4. Resto de los clientes: migración en `jkmate-archive`.

Rollback: restaurar `rollback/01-proc-asig-nrocomp-preimppre-jk3-rollback.sql` en DESARROLLO. En Zunda, restaurar su propia versión (el fuente relevado está en el `Context`; extraerlo antes del pase).
