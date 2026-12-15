## Context

Ver `proposal.md` - Why. Tres procedures intervienen:

- `PROC_RECOTIZAR_ART_COBERTURA(COD_SERVICIO_SEPELIO, COD_COBERTURA, ORDEN_COBERTURA)`: recorre
  `SERVICIO_SEPELIO_ARTICULOS` de esa cobertura con `COD_MONEDA IS NOT NULL`, re-pesifica cada artículo
  con `PROC_COTIZAR_MONEDA(monto_extranjero, cod_moneda, CURRENT_DATE, 1)` y, si recotizó al menos uno,
  actualiza `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE = SUM(artículos recotizados) + DESCUENTO`. Si
  ningún artículo tiene `COD_MONEDA`, no toca nada — ya es un no-op seguro para coberturas en moneda
  local, sin necesidad de ningún condicional nuevo.
- `PROC_CREAR_FACT_DE_COBERTURA(..., FECHA, ...)`: factura una cobertura individual. Ya llama a
  `PROC_RECOTIZAR_ART_COBERTURA` al principio, pero sin pasarle `FECHA` (el procedure interno usa
  `CURRENT_DATE`). Único consumidor confirmado (por `get_dependencies` y `JKMT_DONDE_SE_USA`):
  `abm/facturacion_serv_sepelio`, vía los webservices `crearFacturaCoberturaFormFactSepelio` y
  `crearFacturaCoberturaFormFactSepelioFuturo` (ambos ejecutan la misma función de evento
  `generarComprobante()` en `FORM_SCRIPTS`; `crearFacturaCoberturaFormFactSepelioART` es un falso
  positivo de la búsqueda por texto, invoca `PROC_CREAR_FACT_DE_COBERTURA_2`, un procedure distinto no
  afectado). Verificado en el código: `parametros.FECHA = moment().format("YYYY-MM-DD")` — ese
  formulario no tiene selector de fecha, siempre manda la fecha del día.
- `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT(..., FECHA, ...)`: factura masivamente coberturas pendientes
  (`abm/facturacion_masiva`, webservice `generarFacturaSemiXEnt`, evento `BTNGENERAR_CLICK`). Lee el
  monto a facturar de `SEMI_FACT_SERV_SEP_X_ENTIDADES.MONTO_CUBRE`, un snapshot armado por
  `PROC_GEN_SEMI_FACT_ENTIDADES` (evento `BTNFILTRAR_CLICK`) a partir de
  `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE` en el momento de filtrar, sin recotizar en ningún punto. Acá
  sí existe un campo `#fecha` editable por el usuario antes de generar.

## Goals / Non-Goals

**Goals:**
- Que facturación masiva recotice el monto cubierto de cada cobertura seleccionada a la fecha de
  factura elegida, justo antes de generar el comprobante.
- Que la recotización de cobertura (compartida entre el flujo individual y el masivo) use siempre la
  fecha del comprobante que se está generando, no `CURRENT_DATE`.

**Non-Goals:**
- No se agrega recotización en `PROC_GEN_SEMI_FACT_ENTIDADES` (grilla de selección al filtrar): la
  grilla puede seguir mostrando un monto desactualizado hasta que se genera el comprobante. Ver Riesgos.
  Documentado en el proposal como "sin cambios de UI".
- No se toca ninguna capacidad de refacturar o anular comprobantes ya emitidos (descartado en la
  exploración previa a este change).
- No se toca `PROC_VALIDAR_FACT_DE_COBERTURA`, `PROC_COTIZAR_MONEDA`, ni el reparto proporcional de
  `LIST_COBERTURA_ART_A_FACTURAR` (su problema de mezcla de monedas en coberturas multi-artículo ya
  está documentado en una Tarea JKmate separada, no relacionada a este change).
- No se toca `PROC_LLAMADA_A_SERVICIO_SEP` (propagación de moneda al convertir llamada en servicio,
  también en tarea separada).

## Decisions

### D1: Agregar `FECHA DATE` como parámetro de `PROC_RECOTIZAR_ART_COBERTURA`, no crear una copia

Se modifica la firma del procedure compartido en vez de duplicarlo en una variante
"`PROC_RECOTIZAR_ART_COBERTURA_FECHA`". Alternativa descartada: dejarlo con `CURRENT_DATE` y crear un
procedure nuevo solo para el flujo masivo — se descartó porque duplicaría la lógica de recotización
(mismo loop sobre `SERVICIO_SEPELIO_ARTICULOS`, misma llamada a `PROC_COTIZAR_MONEDA`, mismo `ROUND`
condicionado por `PRJ_VALLE_UNIDOS`/`PRJ_IVAN_MARTINEZ`) en dos lugares a mantener. Tiene un solo
consumidor real (`PROC_CREAR_FACT_DE_COBERTURA`, confirmado por `get_dependencies`), así que el riesgo
de romper otros llamadores es bajo y se corrige en el mismo change (D2).

### D2: `PROC_CREAR_FACT_DE_COBERTURA` pasa su propio `:FECHA`

En vez de pasar `CURRENT_DATE` explícito (que preservaría el comportamiento actual pero dejaría el
mismo bug latente ahí), se le pasa el parámetro `FECHA` que el procedure ya recibe. Confirmado con el
desarrollador y verificado en el código de `abm/facturacion_serv_sepelio` (`FORM_SCRIPTS.js`,
`generarComprobante()`) que sus dos consumidores reales siempre envían la fecha del día — por lo tanto
este cambio no altera ningún comportamiento observable hoy, solo corrige la robustez para el caso en
que ese formulario (u otro futuro consumidor) llegue a facturar con una fecha distinta a hoy.

### D3: Recotizar dentro de `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`, con un loop previo que refresca el snapshot

Se agrega, antes del `SELECT S.COD_CLIENTE, SUM(S.MONTO_CUBRE) ... INTO :COD_CLIENTE, :MONTO_CUBRE_TOTAL`
ya existente al principio del procedure, un `FOR/DO` sobre `SEMI_FACT_SERV_SEP_X_ENTIDADES` con el
mismo `WHERE S.SELECCION = 1 AND S.FILTRO = :FILTRO` que ya usa el loop existente al final del
procedure (el que actualiza `COD_TALONARIO`/`NRO_COMPROBANTE`). Por cada fila:

```sql
FOR
  SELECT S.CODIGO_UNICO, S.COD_SERVICIO_SEPELIO, S.COD_COBERTURA, S.ORDEN
  FROM SEMI_FACT_SERV_SEP_X_ENTIDADES S
  WHERE S.SELECCION = 1 AND S.FILTRO = :FILTRO
  INTO :V_CODIGO_UNICO, :V_COD_SERVICIO_SEPELIO, :V_COD_COBERTURA, :V_ORDEN
DO
BEGIN
  SELECT CANT_RECOTIZADOS FROM PROC_RECOTIZAR_ART_COBERTURA(
    :V_COD_SERVICIO_SEPELIO, :V_COD_COBERTURA, :V_ORDEN, :FECHA
  ) INTO :V_CANT_RECOTIZADOS;

  UPDATE SEMI_FACT_SERV_SEP_X_ENTIDADES SET MONTO_CUBRE = (
    SELECT SSE.MONTO_CUBRE FROM SERVICIO_SEPELIO_ENTIDADES SSE
    WHERE SSE.COD_SERVICIO_SEPELIO = :V_COD_SERVICIO_SEPELIO
      AND SSE.COD_COBERTURA = :V_COD_COBERTURA
      AND SSE.ORDEN = :V_ORDEN
  ) WHERE CODIGO_UNICO = :V_CODIGO_UNICO;
END
```

El resto del procedure sigue leyendo `SEMI_FACT_SERV_SEP_X_ENTIDADES.MONTO_CUBRE` sin ningún cambio en
esa lógica (los `SELECT SUM`/`AVG` de más abajo ya ven el valor recotizado). Se actualiza por
`CODIGO_UNICO` (clave generada por `GEN_ID` al armar el snapshot, ya usada como identificador de fila)
en vez de por `COD_SERVICIO_SEPELIO + COD_COBERTURA + ORDEN`, para no arrastrar una condición
compuesta a cada `UPDATE`.

Alternativa descartada: recotizar en `PROC_GEN_SEMI_FACT_ENTIDADES` (al filtrar) en vez de al generar.
Se descartó porque en ese momento todavía no se conoce la fecha de factura — el campo `#fecha` se
completa y puede editarse después de filtrar, antes de generar — recotizar ahí usaría una fecha que el
usuario todavía puede cambiar.

### D4: Sin condicional por tipo de moneda

No se agrega ningún `IF COBERTURA.COD_MONEDA IS NOT NULL` antes de llamar a
`PROC_RECOTIZAR_ART_COBERTURA`: el procedure ya es un no-op seguro cuando ningún artículo de la
cobertura tiene `COD_MONEDA` configurado (no actualiza `MONTO_CUBRE` si `CANT_RECOTIZADOS = 0`). Llamarlo
siempre evita duplicar ese chequeo en el procedure masivo.

## Risks / Trade-offs

- **[Riesgo] La grilla de selección (`BTNFILTRAR_CLICK`) puede mostrar un monto distinto al que
  termina facturado** si la cotización cambia entre filtrar y generar → Mitigación: ninguna en este
  change (ver Non-Goals); el desacople ya existe hoy entre ambos pasos y no lo introduce este cambio.
  Si se vuelve un problema real, recotizar también al filtrar es una extensión futura acotada.
- **[Riesgo] Cambio de firma de `PROC_RECOTIZAR_ART_COBERTURA` (agrega parámetro)** es, por catálogo de
  riesgo (`_shared/donde-se-usa.md`), el tipo de cambio más alto → Mitigación: único consumidor real
  confirmado por `get_dependencies`, actualizado en el mismo change (tasks 1 y 2 van juntas).
- **[Riesgo] `JKMT_DONDE_SE_USA` no detecta llamadas SP-a-SP** (confirmado con `PROC_RECOTIZAR_ART_COBERTURA`
  y `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`, ambos con resultado vacío pese a tener consumidores reales) →
  Mitigación: se usó `get_dependencies` y `consultar_webservice_por_nombre` como fuente complementaria
  para confirmar consumidores reales antes de clasificar riesgo (ver proposal.md - Impact).

## Migration Plan

Sin migración de datos (no hay cambios de esquema). Orden de aplicación en BD, por dependencia de
firma:

1. `PROC_RECOTIZAR_ART_COBERTURA` (nueva firma con `FECHA`).
2. `PROC_CREAR_FACT_DE_COBERTURA` (pasa a llamar la nueva firma con su propio `:FECHA`).
3. `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` (agrega el loop de recotización).

Los tres son `CREATE OR ALTER`, sin `DROP` previo necesario. Sin rollback con backup de DDL porque
ningún script es destructivo sobre datos (no hay `UPDATE`/`DELETE` directo, solo redefinición de
procedures) — alcanza con tener el DDL anterior de cada uno (ya extraído más abajo en tasks.md) para
poder revertir manualmente si hiciera falta.
