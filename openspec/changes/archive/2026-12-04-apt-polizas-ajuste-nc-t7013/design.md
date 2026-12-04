# Design

## Context

Motivación en proposal.md. Estado de tepic-prod consultado el 2026-12-01:

- **Asientos de ajuste:** 19, en `TEPIC_AJUSTES_NC_T7013` (`COD_ASIENTO` 795969 a 795987, 596 líneas y
  1.165 imputaciones). Detalle en `docs/explorations/7013-asientos-ajuste-nc.md`.
- **Talonario y tipo:**
  - talonario 10707 "Polizas Contables Manuales": letra `P`, punto de venta `CM00`, `GENERADOR =
    GEN_TALONARIO_10707` (valor 410), sin factura electrónica;
  - tipo 10897 (`PCMA`): `Movimientos varios`, `PASAJE_CONTABLE = 1`, empresa 1.
- **Cómo es una póliza existente** (348, de `P-CM00-00000001` a `-00000410`, ninguna anulada):
  - **`COMPROBANTES`:**
    - `COD_USUARIO = 1530` (CAJA TESORERIA), `LETRA` NULL;
    - `FECHA = FECHA_CONTABLE`, `NETO = TOTAL` = total al debe, `IVA = 0`;
    - `ANULADO = 0`, `PENDIENTE = 0`, `COTIZACION = 0`, `ES_SALDO_INICIAL = 0`;
    - `TIPO_MONTO = 'Importe'`, `NRO_ENTERO_COMP` = número, `COD_SUCURSAL = 1`.
  - **`DET_COMPROBANTES`:** una línea, `ORDEN = 1`, `DETALLE` = concepto, `CANTIDAD = 1`, `IMPORTE = NETO`
    = total.
  - **`MOVIMIENTOS_FONDOS`:**
    - mismo talonario y número, `MODULO = 'MOD_FONDOS'`;
    - `COD_USUARIO = 1530` y `COD_USUARIO_CREO` = la persona que la cargó;
    - `CONCEPTO`, `TOTAL` y `COD_ASIENTO_CONTABLE`.
  - **`DET_MOVIMIENTOS_FONDOS`:**
    - cuentas de fondos `Otras`, cada una con su `COD_CUENTA_CONTABLE`;
    - `ITEM` 1, 2… al debe y 1001, 1002… al haber;
    - `UNIDADES` = importe y `COD_USUARIO = 1530`.
  - **`IMPUTACIONES_DET_FONDOS`:** `DEBE` según el lado, `MONTO`, `PORCENTAJE = 100`, `DISPONIBLE = 1`,
    `ITEMDIST = 0`, `COD_SUCURSAL` e `ITEM` de la línea.
- **Integridad:**
  - `MOVIMIENTOS_FONDOS (COD_TALONARIO, NRO_COMPROBANTE)` → `COMPROBANTES` (RESTRICT);
  - `DET_MOVIMIENTOS_FONDOS` borra en cascada desde `MOVIMIENTOS_FONDOS`;
  - `IMPUTACIONES_DET_FONDOS` → `MOVIMIENTOS_FONDOS` es RESTRICT.
- **Triggers:** ningún trigger de estas tablas genera asientos ni toca otras tablas. Solo asignan códigos,
  fechas de carga y la sucursal del talonario. `TR_COMPROBANTES_INS1` solo actúa si el talonario es
  electrónico, y este no lo es.
- **Contabilización:** `PROC_IMPORTAR_ASIENTOS_FONDOS` toma solo movimientos con
  `COD_ASIENTO_CONTABLE IS NULL`, así que una póliza ya vinculada no se vuelve a contabilizar.
- **Cuentas:** las 50 cuentas contables de los 19 asientos tienen exactamente una cuenta de fondos, todas
  `Otras` y con `ES_FONDOS = 0`. Ninguna necesita movimiento de caja.
- **Imputaciones con signo opuesto:** 259 de las 1.165 tienen el signo contrario al lado de su línea. El SP
  de la T7013 neteó por centro de costo, sin importar el lado de la cuenta.

## Goals / Non-Goals

**Goals:**
- Cada asiento de ajuste queda con su póliza P-CM00, armada igual que las existentes y vinculada por
  `COD_ASIENTO_CONTABLE`.
- La póliza reproduce el asiento: cada línea y cada imputación, con el mismo importe y el mismo lado.
- La carga es idempotente y se puede revertir.

**Non-Goals:**
- Crear `ASIENTOS_MODULOS`.
- Modificar los 19 asientos (descripción, código o detalle).
- Pólizas para otros asientos manuales que no sean los de la T7013.

## Decisions

### D1. Una póliza por asiento, en orden de `COD_ASIENTO`

Primero las 8 `NCD` (795969 a 795976) y después las 11 `NCP` (795977 a 795987): es el mismo orden de la
traza. Quedan numeradas de 411 a 429 si nadie carga una póliza mientras tanto.

- **Fecha:** al cargar, la del asiento (último día del mes). Después, el 2026-12-01, el desarrollador
  pidió que los 19 asientos y sus pólizas vayan con fecha **30/11/2026** (D6).
- **`CONCEPTO`**, el `DETALLE` del comprobante y `OBSERVACIONES`: la `DESCRIPCION` del asiento (por
  ejemplo, `AJUSTE T7013 NC DOBLES 2026-01`).

**Alternativa descartada:** una sola póliza por origen. Se descartó porque una póliza tiene un único
asiento (`COD_ASIENTO_CONTABLE`).

### D2. Número con el generador del talonario

- `N = GEN_ID(GEN_TALONARIO_10707, 1)` y `NRO_COMPROBANTE = 'P-CM00-' || LPAD(N, 8, '0')`, con la letra y
  el punto de venta leídos de `TALONARIOS`.
- **Antes de insertar,** la excepción salta si `N` no es mayor que el número máximo de `COMPROBANTES` del
  talonario, o si ese número ya existe.
- **Por qué el generador:** el talonario lo declara (`GENERADOR`). `PROC_UPD_IMPORTA_MOV_FONDO_CC`, en
  cambio, calcula `MAX + 1` sobre `COMPROBANTES`. Al usar el generador y dejar también el `MAX`
  actualizado, las dos formas de numerar siguen coincidiendo.
- **Por qué no se usa solo `MAX + 1`:** dejaría el generador atrás, y la próxima póliza cargada desde la
  app chocaría con la PK.

### D3. Detalle espejo del asiento, línea por línea

**`DET_MOVIMIENTOS_FONDOS`:** una línea por cada línea de `DET_ASIENTOS`, en orden de `ITEM`.

- `COD_CUENTA` es la única cuenta de fondos con `COD_CUENTA_CONTABLE` igual a la cuenta de la línea. Si no
  hay exactamente una, salta la excepción.
- `ITEM` es 1, 2… al debe y 1001, 1002… al haber, como la carga manual.
- `DEBE`, `HABER` y `UNIDADES = DEBE + HABER` (siempre hay uno solo de los dos lados).
- `LEYENDA` es la de la línea del asiento (`AJUSTE T7013`), y `COD_USUARIO = 1530`.

**`IMPUTACIONES_DET_FONDOS`:** una fila por cada imputación de esa línea, con el mismo `COD_CENTRO_COSTO`,
`COD_SUCURSAL`, `MONTO` y **`DEBE` copiado tal cual**.

- **Por qué se copia `DEBE`:** así se conservan las 259 imputaciones de signo opuesto. Partir la línea en
  dos (una al debe y otra al haber) haría que la póliza no se pareciera al asiento.
- **Lo que no se cumple:** la regla de `PROC_IMPORTAR_ASIENTOS_FONDOS` toma el signo del lado de la línea.
  No se aplica porque la póliza ya está contabilizada y no se vuelve a importar.
- `PORCENTAJE = 0`, igual que en el asiento, porque con signos mezclados un porcentaje sobre la línea no
  tiene sentido. `DISPONIBLE = 1` e `ITEMDIST = 0`, como las pólizas existentes.

### D4. SP `TMP_T7013_CREAR_POLIZA(P_COD_ASIENTO, P_COD_USUARIO_CREO)`

Una póliza por llamada. Es selectable y devuelve `COD_MOVIMIENTO_FONDO`, `NRO_COMPROBANTE`, `FECHA`,
`TOTAL`, `N_LINEAS` y `N_IMPUT`.

1. **Antes de insertar,** salta `TMP_EX_T7013_CONTROL` si:
   - el asiento no está en `TEPIC_AJUSTES_NC_T7013`;
   - ya hay un `MOVIMIENTOS_FONDOS` con ese `COD_ASIENTO_CONTABLE` (idempotencia);
   - el asiento no cuadra;
   - alguna cuenta no tiene exactamente una cuenta de fondos;
   - el `TOTAL` de la traza no es igual a Σ`DEBE` del asiento;
   - el número de D2 no es válido.
2. **Inserta en este orden:** `COMPROBANTES`, `DET_COMPROBANTES`, `MOVIMIENTOS_FONDOS`, el detalle y las
   imputaciones.
3. **Después de insertar,** salta la misma excepción si:
   - Σ`DEBE` del movimiento no es igual a Σ`HABER`, o no es igual a `TOTAL`;
   - la cantidad de líneas o de imputaciones no coincide con el asiento;
   - por cuenta, centro de costo, sucursal y lado, Σ`MONTO` del movimiento no es igual al del asiento.

Sin `WHEN` (firebird-conventions): una excepción deshace la llamada completa. Lleva el prefijo `TMP_` y no
usa el contrato `RESULTADO`/`MENSAJE_ERROR`, porque es un SP operativo de un solo uso que corre el
agente, con el mismo criterio que `TMP_T7013_CARGAR_AJUSTE`.

**Por qué no se reusa el SP de la app:** `PROC_UPD_IMPORTA_MOV_FONDO_CC` lee de su staging
`SEMI_IMPORTA_MOV_FONDO_CC`, numera con `MAX + 1` y pone la imputación siempre del lado de la línea. Haría
falta llenar su staging y perderíamos las imputaciones de signo opuesto.

### D5. Traza y rollback sin tablas nuevas

- **Traza:** el vínculo es `MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE`, cruzado con
  `TEPIC_AJUSTES_NC_T7013`. Los controles y el rollback ubican las pólizas con talonario 10707 y
  `COD_ASIENTO_CONTABLE` dentro de la traza.
- **Rollback (`tepic-prod-09`)**, en este orden:
  1. `IMPUTACIONES_DET_FONDOS` (es RESTRICT);
  2. `MOVIMIENTOS_FONDOS` (el detalle se borra en cascada);
  3. `DET_COMPROBANTES`;
  4. `COMPROBANTES`.

  El generador se rebobina con `ALTER SEQUENCE ... RESTART WITH 410` solo si, después de borrar, el máximo
  del talonario volvió a 410. Si alguien cargó otra póliza en el medio, quedan huecos y se avisa.

### D6. Fecha única 30/11/2026 para asientos y pólizas (pedido del 2026-12-01)

`tepic-prod-10-fecha-30-11.sql` actualiza:

- `ASIENTOS.FECHA` de los 19 asientos de la traza;
- `COMPROBANTES.FECHA` y `FECHA_CONTABLE` de P-CM00-00000411 a -429;
- `MOVIMIENTOS_FONDOS.FECHA` de sus movimientos.

**Qué no cambia:**
- la descripción (`AJUSTE T7013 … AAAA-MM`), que sigue indicando el período que se ajusta;
- `TEPIC_AJUSTES_NC_T7013.FECHA`, que conserva la fecha original y es la fuente del rollback
  (`tepic-prod-10-fecha-30-11-rollback.sql`).

**Efecto:** el mayor ya no ajusta mes por mes. Todo el ajuste de enero a noviembre cae en noviembre.

## Risks / Trade-offs

- **[Otra póliza cargada durante la ejecución]:** el número tomado del generador no choca, porque es
  atómico, pero las 19 pueden quedar intercaladas. → El control posterior lista los números y se informan.
- **[La póliza se edita o se anula desde la app]:**
  - anularla dispara `PROC_PROCESAR_ANUL_COMPROB` (`TR_COMPROBANTES_AU`), que puede tocar el asiento;
  - editar las imputaciones recalcula porcentajes.

  → Queda la advertencia en el documento de cierre: se corrigen desde el asiento, no desde la póliza.
- **[El asiento se edita después]:** la póliza no se sincroniza. → Si la contadora cambia un asiento, se
  revierte esa póliza (script 09, filtrando ese asiento) y se vuelve a crear.
- **[Imputaciones de signo opuesto]:** la pantalla puede mostrarlas raras (`PORCENTAJE = 0`, `DEBE`
  contrario a la línea). → Es aceptable porque reproduce el asiento.

## Open Questions

- **`P_COD_USUARIO_CREO`:** qué usuario figura como "creó" en las 19 pólizas. Por defecto, 1530 (CAJA
  TESORERIA). Se confirma al pedir el ok de la carga (task 3.1), y no cambia el diseño.
