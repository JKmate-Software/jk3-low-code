# Design

## Context

- **#6957** (archivado `2026-11-26-apt-tarea-6957-ajuste-asientos-nc-dobles`) y **#6979**
  (`apt-tarea-6979-refacturar-nc-desc-sin-prorrateo`) regeneraron en la copia `tepic-test` (backup de prod
  del 25/11/2026) el asiento de módulo de cada NC corregida, con `GENERAR_ASIENTO_COMPROBANTE`.
- En la copia, el universo está completo, con imputación a centros de costo:

  | Origen | Tabla | NC `OK` | `CON_CENTROS = 1` |
  |---|---|---:|---:|
  | #6957 | `TMP_NCD_UNIVERSO` | 1.787 | 1.787 |
  | #6979 | `TMP_NCP_ASI_UNIVERSO` | 1.782 | 1.782 |

- Los dos universos tienen `COD_ASIENTO_CONTABLE` (el asiento vigente), `COD_ASIENTO_MOD_NUEVO` (el
  regenerado) y `FECHA_ASIENTO_CONTABLE`. Las tablas `TMP_NCD_ASI_ACTUAL`/`TMP_NCD_ASI_NUEVO` y
  `TMP_NCP_ASI_ACTUAL`/`TMP_NCP_ASI_NUEVO` tienen los netos por NC y cuenta con que se armaron los Excel.
- **En tepic-prod**, consultado el 2026-11-27:
  - **Ejercicio:** un solo ejercicio en 2026 (`COD_DATO_EJERCICIO = 1`), abierto y activo.
    `PROC_VALIDAR_FECHA_ASIENTO` valida por ejercicio, no por mes, así que no hay meses cerrados.
  - **`ASIENTOS`:**
    - `UK_ASIENTOS` es único por (`CODIGO`, `COD_EMPRESA`, `COD_DATO_EJERCICIO`);
    - los asientos de las NC son `COD_EMPRESA = 1` y `TIPO_ASIENTO = 'Diario'`;
    - `CODIGO_DESCRIPCION` es calculado;
    - `ES_AJUSTE` nunca se usó (ningún asiento con 1).
  - **Borrado en cascada:** `DET_ASIENTOS` borra en cascada desde `ASIENTOS`, e
    `IMPUTACIONES_DET_ASIENTOS` en cascada desde `DET_ASIENTOS` (`COD_ASIENTO`, `COD_CUENTA`,
    `ITEM_ASIENTO`).
  - **Imputaciones:** los asientos vigentes de las NC tienen imputación en las cuentas de venta (por ejemplo,
    487435: 4751, 4754 y 4756 a los centros de costo 143 y 144, sucursal 2010, `DEBE = 1`,
    `PORCENTAJE = 0`). El 4104 y el IVA no tienen.
  - **Universos:**
    - `TEPIC_NCDOBLES_REHACER` y `TEPIC_NCDESC_REHACER` tienen `COD_ASIENTO_CONTABLE`;
    - `TEPIC_NCDESC_REHACER` ya está entera en `OK`/`SUSTITUCION` (1.782, refacturada el 27/11), así
      que el universo de prod coincide con el de la copia.
- **Cómo pasa un asiento de módulo a contabilidad** (`PROC_IMPORTAR_ASIENTOS_CONTAB`):
  - **Detalle:** una línea por cuenta, con el neto (Σdebe − Σhaber) al debe o al haber según el signo.
  - **Imputaciones:** por (cuenta, centro de costo, sucursal), con
    `MONTO = ABS(Σ IIF(D.DEBE > 0, I.MONTO, -I.MONTO))`, `DEBE = 1` si esa suma es positiva e
    `ITEM_ASIENTO` = la línea del detalle. El signo de cada imputación no depende del lado de la línea.

## Goals / Non-Goals

**Goals:**
- Que el mayor de 2026 quede, por cuenta y período, igual al de los asientos regenerados, incluida la
  apertura por centro de costo.
- Cargar exactamente lo que se le mostró a la contadora: el neto por cuenta tiene que coincidir con los
  Excel.
- Que cada asiento cargado quede identificado para poder revertirlo.

**Non-Goals:**
- Regenerar o reimportar los asientos de módulo en prod.
- Corregir las reglas contables (3974) o las cuentas que la contadora objete. Las corrige ella editando el
  asiento.
- Ajustar los libros NIF.

## Decisions

### D1. Un asiento por origen y período, con fecha del último día del mes

19 asientos: 8 `NCD` (#6957) y 11 `NCP` (#6979).

- **Por qué separar por origen:** la contadora revisó un Excel por tarea, y separado se lee, se edita y se
  revierte mejor.
- **Período:** el mes de la fecha del asiento contable vigente, con el mismo criterio que los Excel.
- **Fecha:** el último día del mes, calculado como
  `DATEADD(-1 DAY TO DATEADD(1 MONTH TO <primer día del mes>))`. Noviembre queda con fecha 30/11/2026.
- **Cabecera:**
  - `COD_DATO_EJERCICIO = 1`, `COD_EMPRESA = 1`, `TIPO_ASIENTO = 'Diario'`;
  - `ES_NIF = 0` y `ES_AJUSTE = 0`, igual que el importador;
  - `ES_AJUSTE` no se usa porque nunca se usó y no está claro qué efecto tiene.
- **`CODIGO`:** `MAX(CODIGO) + 1` de `ASIENTOS` para la empresa 1 y el ejercicio 1, calculado dentro del
  SP en el momento de cargar cada asiento. Si otro usuario graba un asiento al mismo tiempo, choca
  `UK_ASIENTOS`, el SP aborta y se reintenta ese asiento. Queda un número correlativo actual con fecha
  del mes ajustado: la contadora lo aceptó al pedir la carga por script.
- **`DESCRIPCION`:** `AJUSTE T7013 NC DOBLES AAAA-MM` o `AJUSTE T7013 NC DESC AAAA-MM`. La `LEYENDA` de cada
  línea es `AJUSTE T7013`.

### D2. Diferencias calculadas en la copia y copiadas a staging en prod

En Firebird no hay consultas entre bases sin `EXECUTE STATEMENT ... ON EXTERNAL`, y no se usa.

**Sin `UNION`** (decidido el 2026-11-27, al aplicar): el filtro `validateSql` de `firebird-clientes`
rechaza cualquier `UNION` con `SECURITY_ERROR`. No se esquiva el filtro: cada consulta lee una sola fuente y
el agente combina los resultados.

1. **Se consulta la copia** (`tepic-test-01`, solo lectura). El agente resta, redondea a 2 decimales y
   descarta los ceros.
   - **A. Cuenta:** neto (Σdebe − Σhaber) por (período, cuenta), en cuatro consultas: A1 vigente y A2
     debió de `NCD`, A3 vigente y A4 debió de `NCP`. Salen de las tablas
     `TMP_*_ASI_ACTUAL`/`TMP_*_ASI_NUEVO`, las mismas de los Excel. `DIF = debió − vigente`.
   - **B. Centro de costo:** neto por (período, cuenta, centro de costo, sucursal), en B1 a B4 con el mismo
     reparto:
     - **vigente:** `IMPUTACIONES_DET_ASIENTOS` del `COD_ASIENTO_CONTABLE`, con signo
       `IIF(DEBE = 1, MONTO, -MONTO)`;
     - **debió:** `IMPUTACIONES_DET_MOD` unida a `DET_ASIENTOS_MODULOS` del `COD_ASIENTO_MOD_NUEVO`, con
       signo `IIF(D.DEBE > 0, I.MONTO, -I.MONTO)`, la regla del importador.
2. **El agente genera `tepic-prod-03-datos-ajuste.sql`** con el resultado:
   - un `INSERT ... VALUES` por fila, sin `DELETE`, porque las tablas se crean vacías;
   - el encabezado dice la fecha, la base de origen, la cantidad de filas y los totales por origen.

   El desarrollador lo revisa antes de aplicarlo. Se ejecuta con `execute-batch-queries` en tandas de
   hasta 20 `INSERT`: son datos de staging, no DDL. La PK impide duplicados y después se cuentan las
   filas.
3. **Staging en prod:**
   - `TMP_T7013_AJ_CUENTA` (`ORIGEN`, `PERIODO`, `COD_CUENTA`, `DIF`);
   - `TMP_T7013_AJ_CC` (`ORIGEN`, `PERIODO`, `COD_CUENTA`, `COD_CENTRO_COSTO`, `COD_SUCURSAL`, `DIF`).

   `DIF > 0` va al debe, `DIF < 0` al haber.

### D3. Detalle neto por cuenta, imputación neta por centro de costo

Por cada fila de `TMP_T7013_AJ_CUENTA` del origen y período:

- **Línea de `DET_ASIENTOS`:** `DEBE = DIF` si es positivo, o `HABER = -DIF`.
- **Imputaciones de la misma cuenta,** desde `TMP_T7013_AJ_CC`: `MONTO = ABS(DIF)`,
  `DEBE = IIF(DIF > 0, 1, 0)`, `COD_SUCURSAL`, `ITEM_ASIENTO` = esa línea y `PORCENTAJE = 0`, como el
  importador.

**Cuentas con diferencia neta cero pero con centros de costo que cambian:** no tienen línea donde colgar la
imputación. El control D3 de `tepic-test-01` las cuenta.

- **Si da 0:** no hay nada que decidir.
- **Si da más de 0:** se para antes de generar el script 03 y se decide con el desarrollador:
  - una línea al debe y otra al haber por el mismo importe en la cuenta, cada una con sus imputaciones;
  - o dejarlas afuera y avisar a la contadora.

### D4. SP de carga `TMP_T7013_CARGAR_AJUSTE(P_ORIGEN, P_PERIODO)`: un asiento por llamada

- **Selectable,** devuelve `COD_ASIENTO`, `CODIGO`, `FECHA`, `TOTAL_DEBE`, `TOTAL_HABER`, `N_LINEAS` e
  `N_IMPUT`. Se corre con `SELECT * FROM`, como `TMP_NCD_CARGAR`.
- **Pasos:**
  1. **Antes de insertar, `EXCEPTION TMP_EX_T7013_CONTROL` con el detalle si:**
     - el par (origen, período) ya está en la traza: así la carga es idempotente y no se duplica;
     - no hay filas en staging;
     - Σ`DIF` del staging ≠ 0, es decir, no cierra;
     - hay imputaciones de una cuenta que no está en `TMP_T7013_AJ_CUENTA`.
  2. `COD_ASIENTO = GEN_ID(GEN_ASIENTOS, 1)`, como el importador. Después, `INSERT` en `ASIENTOS`
     (D1), en `DET_ASIENTOS` y en `IMPUTACIONES_DET_ASIENTOS` (D3).
  3. **Al final, la misma excepción si:**
     - Σ`DEBE` ≠ Σ`HABER` de `DET_ASIENTOS` del asiento nuevo;
     - para una cuenta con imputaciones, el neto con signo de las imputaciones ≠ el neto de la línea, con
       tolerancia de 0,01 por redondeo.
  4. `INSERT` en la traza `TEPIC_AJUSTES_NC_T7013`.
- **Sin `WHEN ... DO`** (firebird-conventions). Una excepción deshace todo lo que hizo la llamada (undo
  automático): no quedan asientos a medias.
- **Nombre `TMP_`:** sin el contrato `RESULTADO`/`MENSAJE_ERROR`, porque es un SP operativo de un solo uso
  que corre el agente, no la app. Es el mismo criterio que `TMP_NCD_CARGAR` y `TMP_NCP_REFACTURAR`.

### D5. Traza y rollback

- **`TEPIC_AJUSTES_NC_T7013`:**
  - columnas `ORIGEN`, `PERIODO`, `COD_ASIENTO`, `CODIGO`, `FECHA`, `DESCRIPCION`, `TOTAL`, `N_LINEAS`,
    `N_IMPUT`, `USUARIO` (`CURRENT_USER`) y `FECHA_PROCESO`;
  - PK (`ORIGEN`, `PERIODO`);
  - queda como traza permanente.
- **Rollback (`tepic-prod-05-rollback.sql`):**
  - `DELETE FROM ASIENTOS WHERE COD_ASIENTO IN (SELECT COD_ASIENTO FROM TEPIC_AJUSTES_NC_T7013 ...)`,
    por origen y período o todo. El detalle y las imputaciones se van en cascada;
  - después se borra la fila de la traza;
  - si la contadora ya editó el asiento, el rollback borra también sus cambios: se le avisa antes.

### D6. Controles contra prod

- **Antes de cargar (`tepic-prod-04`, sección PRE):** la misma consulta de agregados corre en la copia
  (C1 y C2, sobre los universos `TMP_*`) y en prod (PRE-1a y PRE-1b, sobre `TEPIC_NCDOBLES_REHACER` y
  `TEPIC_NCDESC_REHACER`), y el agente compara los dos resultados. La consulta trae, por origen, período y cuenta:
  - cantidad de asientos vigentes;
  - Σ(`DEBE` − `HABER`) de `DET_ASIENTOS`;
  - Σ con signo de `IMPUTACIONES_DET_ASIENTOS`.

  Si algo difiere (por ejemplo, la contadora editó un asiento vigente después del 25/11), se para y se
  revisa. En ese caso el ajuste calculado en la copia ya no sirve para esa cuenta y ese período.
- **Después de cargar (sección POST):**
  - la traza tiene 19 filas;
  - cada asiento cierra;
  - el detalle y las imputaciones son iguales al staging;
  - Σ ajuste al debe por origen y período es igual al Excel: #6957 suma 737.041,26 (la 4104, 732.500,08) y #6979 suma 237.134,36;
  - el neto vigente en prod más el ajuste es igual al debió ser de la copia (A2 y A4 de `tepic-test-01`),
    por cuenta y período.

### D7. Ejecución

- **DDL del script 02:** con ok, lo corre el agente con `change` en `firebird-clientes`
  (`base: "tepic-prod"`). Si `validateSql` lo rechaza, lo corre el desarrollador y lo confirma.
- **Script 03 (datos de staging):** con ok sobre el archivo generado. `execute-batch-queries` en tandas
  de hasta 20, con `change` (D2).
- **Carga:** un solo ok del desarrollador para los 19 asientos, después de que los controles PRE den bien.
  El agente llama al SP una vez por asiento, con `change`, en orden: primero `NCD` y después `NCP`, por
  período. Para al primer error.
- **Consultas de lectura:** sin `change`.

## Risks / Trade-offs

- **[Los asientos de módulo de prod siguen con el detalle viejo]** → si alguien regenera esas NC o las vuelve
  a importar a contabilidad, el ajuste queda contado dos veces. Se deja escrito en la nota de cierre de la
  tarea y en el mensaje a la contadora.
- **[Cuentas que la contadora puede objetar: 3974, cuentas que entran o salen y la 4104 duplicada en la
  #6979]** → se cargan tal cual los Excel y ella edita el asiento. El rollback por asiento queda disponible
  hasta que lo edite.
- **[`CODIGO` correlativo de hoy en asientos de enero a noviembre]** → aceptado: es lo que pasa con cualquier
  asiento manual cargado tarde.
- **[Choque de `CODIGO` con otro usuario]** → `UK_ASIENTOS` lo impide, el SP aborta sin dejar nada a medias
  y se reintenta.
- **[La copia ya no representa a prod para algún asiento]** → el control PRE de D6 lo detecta antes de
  cargar.
- **[Objetos `TMP_` en prod]** → se anotan en `apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`.

## Migration Plan

1. Consultas en la copia: A1 a A4, B1 a B4 y C1 y C2 del script 01, más los controles D, que calcula el
   agente.
2. Se generan los datos de staging (script 03).
3. Se crea la estructura en prod (script 02).
4. Se cargan los datos de staging en prod (script 03).
5. Controles PRE.
6. Carga de los 19 asientos, con ok.
7. Controles POST.

El rollback es el script 05, por asiento o completo.

## Open Questions

Ninguna que bloquee. Si el control D3 encuentra cuentas con diferencia neta cero y centros de costo que
cambian, se decide en ese momento (D3).
