## Context

Ver `proposal.md` (Why) y la validación del ticket
(`docs/explorations/75684-cubo-origen-aplicacion-fondos-detallado-validacion.md`), donde están los
datos de omsa-test y de producción de OMSA que respaldan cada decisión.

Referencia Delphi (`DELPHI_SRC_PATH`): `modulofondos\uCuboOrigenAplicacionDetalles.pas` y `.dfm`
(`TFormCuboOrigenAplicFondosDetallado`). Ya está resumido en el `design.md` del change
`rg-ticket-75682-cubo-origen-aplicacion-detallado`: consulta `select * FROM ORIGEN_APLI_DETAL(...)`,
23 dimensiones e indicadores `DEBE_DET`/`HABER_DET` con suma. Se reutiliza tal cual.

Estado en la base de OMSA (omsa-test y producción, Firebird 3.0, charset ISO8859_1):
- **`ORIGEN_APLI_DETAL`** (7.397 caracteres en omsa-test): una fila por renglón de
  `DISTRIBUIR_INGRESO`/`DISTRIBUIR_EGRESO` de cada línea de cuenta de fondos (`ES_FONDOS = 1`). Los
  recibos de cuotas no tienen `COMPROBANTES`, así que salen como un renglón "SIN IMPUTAR" por línea.
  La salida `TIPO_COMPROBANTE` (VARCHAR(40)) recibe `TIPOS_COMPROBANTES.DESCRIPCION`, que tiene cinco
  tipos de 41 a 45 caracteres (50, 62, 63, 64 y 78): el SP falla en producción.
- **Cobro de cuotas → carnet**: `MOVIMIENTOS_FONDOS (COD_TALONARIO, NRO_COMPROBANTE)` =
  `CUOTAS_PERIODICAS (COD_TALONARIO_IMPUTACION, NRO_COMPROBANTE_IMPUTACION)` (índice
  `FK_CUOTAS_PERIODICAS3`), o `CUOTAS_PERIODICAS.COD_MOVIMIENTO_FONDO`. El carnet es
  `CUOTAS_PERIODICAS.COD_CONFIGURACION` (el panel 4 de OMSA ya lo muestra como `CARNET`).
- **Plan del grupo**: `CONFIG_CUOTA_PER_CLIENTES.COD_PLAN_SERVICIO` (32 Comunidad, 33 Básico,
  34 OMSA). En producción no hay conflictos entre rango de carnet y plan, ni grupos mayores a 13.418
  que mezclen Comunidad con OMSA/Básico.
- **CBU**: los "Recibos Credicoop CBU" (tipo 91 en omsa-test, uno por cuota) debitan la cuenta puente
  "COBRANZA CBU (DEBITOS AUTOMATICOS)" (`ES_FONDOS = 0`), que el cubo no ve. El "Recaudo Credicoop
  CBU" (tipo 92) la acredita y debita "RECAUDO CREDICOOP CBU" (`ES_FONDOS = 1`). Recaudo → recibos:
  `COD_MOVIMIENTO_FONDO_REF` de los recibos o, si no hay, los recibos sin REF del mismo día (octubre
  2026: 4494 por REF + 1 sin REF; 5249 por REF; 5570 = los 144 sin REF del 31/10, monto exacto).
- **Visor "Cubos Paneles"**: grilla agrupada (ver "Ajuste posterior" en el design del #75682). Solo
  agrupa por dimensiones `Fila`, en orden de `COD_DIMENSION_CUBO`; una columna de importe es una
  dimensión `Fila` cuyo `CAMPO` coincide con un indicador.
- **`GEN_PANELES`**: igual a `MAX(COD_PANEL)` en omsa-test (5014) y producción (5015).

## Goals / Non-Goals

**Goals:**
- El cubo de Delphi en JK3 para OMSA, con los mismos totales que `ORIGEN_APLI_DETAL`, más la
  separación de los ingresos por grupo de plan.
- No cambiar la lógica de `ORIGEN_APLI_DETAL`: solo ampliar una salida.
- Scripts idempotentes y reproducibles en omsa-test y en producción.

**Non-Goals:**
- Corregir el panel 5014 / `LIST_COBRANZA_CUOTASRED_NOMSA`.
- Cambiar cómo el cubo trata el recaudo de tarjeta o las "Transferencia de fondos".
- Crear el panel en DESARROLLO o en otras bases. Tocar el panel 5001 de Oasis.

## Decisions

1. **Scripts a mano en la base de OMSA**, en `db-scripts/cubos_paneles/otras-bases/`, como en el
   #75682 y el #75577. No pasan por `pendientes/` → `aplicados/` porque no se aplican en DESARROLLO.
   Orden: `01` ampliar `ORIGEN_APLI_DETAL`, `02` SPs nuevos y `03` panel.

2. **Ampliar `TIPO_COMPROBANTE` a VARCHAR(100) en `ORIGEN_APLI_DETAL`**, reescribiendo el SP completo
   (Firebird 3 no permite cambiar solo una salida).
   - El cuerpo es el de omsa-test. Antes de aplicar en cada base, un control previo compara
     `CHAR_LENGTH` (7.397) y `HASH` (`2632661296656754676`) del fuente. Si no coinciden, no se aplica
     y se regenera el script desde esa base.
   - El literal `'Reversión de fondos'` pasa a `NOT (T.TIPO_COMPROBANTE STARTING WITH 'Reversi')`, para
     que el script no dependa del charset de la conexión. Es equivalente: en `TIPOS_COMPROBANTES` el
     único `TIPO_COMPROBANTE` que empieza con "Reversi" es "Reversión de fondos". Un control previo lo
     verifica.
   - Alternativas descartadas: una copia completa del SP solo para el panel (duplica 7.400 caracteres
     de lógica que después divergen) y acortar las descripciones de los tipos de comprobante (cambia
     datos del cliente que se imprimen).

3. **`PROC_LIST_ORIGEN_APLI_DET_PLAN(P_FECHA_DESDE, P_FECHA_HASTA)` envuelve `ORIGEN_APLI_DETAL`**:
   devuelve sus mismas 29 salidas más `GRUPO_PLAN` VARCHAR(20). Por cada fila:
   - **Egreso**: `GRUPO_PLAN = 'NO APLICA'`, sin otro cambio.
   - **Ingreso**: suma por grupo (`PRV_GET_CUOTAS_GRUPO_MOV`) el `TOTAL` de las cuotas del movimiento (`COD_MOVIMIENTO`), unidas por
     `COD_MOVIMIENTO_FONDO` o por talonario y número, sin contar dos veces una cuota que cumple las
     dos.
   - **Ingreso sin cuotas propias que acredita una cuenta que no es de fondos** (recaudo CBU): toma las
     cuotas de los recibos que lo referencian (`COD_MOVIMIENTO_FONDO_REF`). Si no hay ninguno, toma los
     recibos sin REF del mismo día que debitan esa cuenta puente. No depende del código del tipo de
     comprobante, que puede variar entre bases. El recaudo de tarjeta acredita una cuenta de fondos,
     así que no entra acá y va a `OTROS INGRESOS`.
   - Con las sumas por grupo emite una fila por grupo con importe y prorratea `DEBE_DET` y `TOTAL`
     (redondeo a 3 decimales; el último grupo lleva la diferencia, así las partes suman el original).
     `DEBE`, `HABER` y el resto de las columnas se copian. Sin cuotas: una fila `OTROS INGRESOS`.
   - Las filas de un mismo movimiento llegan seguidas: las sumas del último movimiento se reutilizan.
   - Alternativa descartada: calcular el grupo en `CONSULTA_SQL` del panel con subconsultas. No puede
     partir una fila en varias, que hace falta para el recaudo CBU y para un recibo con cuotas de
     dos grupos.

4. **`PRV_GET_GRUPO_PLAN_CONFIG(P_COD_CONFIGURACION)` → `GRUPO_PLAN`**, la regla del carnet en un solo
   lugar:
   - 1 a 10.000: `OMSA / BASICO`. 10.001 a 13.418: `COMUNIDAD`.
   - Mayor a 13.418: plan de los integrantes vigentes (`FECHA_SALIDA IS NULL`) y, si no hay, de
     cualquier integrante. Plan 32 primero (`COMUNIDAD`), después 33/34 (`OMSA / BASICO`), igual que
     `LIST_COBRANZA_CUOTASRED_OMSA`. Sin esos planes: `OTROS INGRESOS`.
   - Usa el carnet de la cuota, no el plan de cada integrante: el cliente confirmó que no hace falta
     prorratear por integrante, y en producción no hay grupos mixtos.

5. **Sin contrato `RESULTADO`/`MENSAJE_ERROR`** en `PROC_LIST_ORIGEN_APLI_DET_PLAN`. Es la fuente de un
   panel, como `ORIGEN_APLI_DETAL` y `LIST_COBRANZA_CUOTAS_AGRUP_OMSA`: el visor la consulta con un
   `SELECT` y mostraría `RESULTADO`/`MENSAJE_ERROR` como dimensiones sin sentido. No valida
   parámetros: con fechas nulas, `ORIGEN_APLI_DETAL` no devuelve filas. Sin `WHEN ... DO`.

6. **Panel = el del #75682 con el ajuste del visor, más "Grupo de plan"**:
   - `CONSULTA_SQL`: `SELECT C.*, <MES AAAA-MM> FROM PROC_LIST_ORIGEN_APLI_DET_PLAN(:FECHA_DESDE, :FECHA_HASTA) C`.
   - Dimensiones (`COD_DIMENSION_CUBO`): 0 Tipo Resultado, 1 Grupo de plan, 2 Cuenta, 3 Detalle,
     4 Comprobante, 5 Fecha Mov, 6 Tipo Comprobante Usuario y 7 Proveedor, en `Fila`; 8 a 22 en
     `Barra` (las 15 del #75682); 23 DEBE (`DEBE_DET`) y 24 HABER (`HABER_DET`), en `Fila`. Son 25.
   - Tipo Resultado va primero (en Oasis va debajo de Cuenta) para que los totales por grupo se vean
     dentro de INGRESO, que es lo que pidió el cliente.
   - Indicadores `DEBE_DET`/`HABER_DET` con `Sumar`; parámetros `FECHA_DESDE`/`FECHA_HASTA`;
     `TIPO_PANEL = 'Tabla Dinamica'`, `FILTRA_USUARIOS = 0`, `PERMITE_EXPORTAR_DATOS = 1`.

7. **`COD_PANEL = GEN_ID(GEN_PANELES, 1)`**: en OMSA el generador está al día (igual al máximo), así
   que se usa y queda sincronizado para las altas por pantalla. Un control previo verifica
   `GEN_PANELES >= MAX(COD_PANEL)`; si no, no se aplica. Las tablas hijas ubican el panel por `NOMBRE`.
   En Oasis se usó `MAX + 1` porque el generador estaba en 0.

8. **Literales sin tildes** ("Agrupacion", "Grupo de plan", `OMSA / BASICO`), igual que en el #75682.

## Risks / Trade-offs

- [El fuente de `ORIGEN_APLI_DETAL` de producción difiere del de omsa-test] → el control previo del
  script 01 compara largo y hash; si difiere, no se aplica y se regenera desde producción.
- [Dos recaudos CBU del mismo día sin REF] → los dos se reparten con las mismas proporciones (la de
  todos los recibos sin REF del día). Cada recaudo conserva su importe; solo la proporción es
  aproximada. En los datos revisados no pasa.
- [Recibos CBU de otro día que el recaudo] → con REF se encuentran igual. Sin REF y otro día, el
  recaudo queda en `OTROS INGRESOS` (el total no cambia). Se revisa en la verificación con un mes.
- [Rendimiento: subconsultas por cada movimiento de ingreso] → medir un mes y un año en omsa-test. Si
  pasa de un minuto con un año, se avisa al cliente que use rangos más cortos.
- [Visor de OMSA sin la corrección de la primera ejecución] → DEBE/HABER se agrupan en la primera
  ejecución. Se verifica antes de probar; si falta, el desarrollador actualiza el visor desde la
  central.
- [Montos de grupos con decimales por el prorrateo] → redondeo a 3 decimales con la diferencia en el
  último grupo; los totales por cuenta no cambian.

## Migration Plan

1. omsa-test: rollback de `ORIGEN_APLI_DETAL`, controles previos y scripts 01, 02 y 03 a mano.
   Verificación de totales, grupos, CBU y tiempos.
2. Producción de OMSA: mismos controles previos (hash de `ORIGEN_APLI_DETAL`, generador) y scripts.
   Verificación con noviembre de 2026.
3. Reversión, en orden inverso:
   - 03: `DELETE` de hijas y panel por `NOMBRE` (encabezado del script).
   - 02: `DROP PROCEDURE` de `PROC_LIST_ORIGEN_APLI_DET_PLAN`, `PRV_GET_CUOTAS_GRUPO_MOV` y `PRV_GET_GRUPO_PLAN_CONFIG`, en ese orden.
   - 01: `db-scripts/cubos_paneles/rollback/omsa-75684-01-origen-apli-detal-rollback.sql` (deja la
     salida en VARCHAR(40), que vuelve a fallar).
