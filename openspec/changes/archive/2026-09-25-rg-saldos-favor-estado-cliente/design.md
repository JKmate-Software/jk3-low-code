## Context

Ver `proposal.md` (Why).

- `btnExportar` (`BTNEXPORTAR_CLICK`) llama al webservice `PROC_SALDOS_FAVOR` (`DATASET_SQL`,
  `SELECT * FROM PROC_SALDOS_FAVOR(@FECHA_DESDE, @FECHA_HASTA)`), formatea `FECHA`, borra 5 claves y
  pasa el array a `generateAsExcel` (`FORM_SCRIPTS.js`), que usa `XLSX.utils.json_to_sheet`
  **sin lista fija de columnas**. Toda clave que devuelva el SP termina en el Excel, en el orden de
  `RETURNS`.
- `SALDOS_A_FAVOR` no guarda a qué solicitud corresponde cada saldo, solo `COD_CLIENTE`. Un cliente
  puede tener 0, 1 o N solicitudes en `CONFIG_CUOTAS_PERIODICAS`. En DESARROLLO, de 689 clientes con
  saldo > 0: 250 tienen una sola solicitud, 167 tienen varias y 272 no tienen ninguna.
- El "Estado Deuda" de *Generación de servicios sociales* es `CONFIG_CUOTAS_PERIODICAS.COD_ESTADO_DEUDA`
  → `ESTADOS_DEUDAS`, que tiene la marca `ACTIVA` (1/0) además del texto `ESTADO`.
- `JKMT_DONDE_SE_USA`: el SP lo usa solo este formulario (`btnConsultar` y `btnExportar`).

## Goals / Non-Goals

**Goals:**
- Resolver el estado en el SP, en una sola pasada, sin llamadas extra desde el JS.

**Non-Goals:**
- Mostrar el estado en `grillaSaldos` (no se pidió; se puede agregar después con
  `agregar_columna_grilla` sin tocar el SP).
- Filtrar el reporte por estado.
- Estado histórico a la fecha del saldo.

## Decisions

### 1. Calcular el estado en `PROC_SALDOS_FAVOR` (no en el JS)
Se agrega `ESTADO_CLIENTE VARCHAR(10)` a `RETURNS` y se calcula dentro del `DO` de cada fila. Como el
webservice es `SELECT *` y `generateAsExcel` vuelca todas las claves, no se toca el formulario.
- *Alternativa descartada:* un webservice nuevo que traiga el estado por cliente y se cruce en
  `BTNEXPORTAR_CLICK`. Suma una llamada de red, un webservice y una dependencia nueva, sin ventaja:
  el SP ya tiene `COD_CLIENTE` en cada fila y solo lo consume este formulario.

### 2. Criterio con `ESTADOS_DEUDAS.ACTIVA`, no con el texto del estado
```sql
ESTADO_CLIENTE = NULL;
SELECT CASE
         WHEN MAX(E.ACTIVA) = 1 THEN 'ACTIVO'
         WHEN COUNT(*) > 0      THEN 'INACTIVO'
       END
FROM CONFIG_CUOTAS_PERIODICAS CP
LEFT JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = CP.COD_ESTADO_DEUDA
WHERE CP.COD_CLIENTE = :COD_CLIENTE
INTO :ESTADO_CLIENTE;
```
Implementa el criterio que confirmó el cliente: ACTIVO si al menos una solicitud está activa,
INACTIVO si todas están retiradas, vacío si no tiene ninguna. Se usa la marca `ACTIVA` y no
`ESTADO = 'Activa'`/`'Retirada'` porque hay decenas de estados (bajas por distintos motivos, mora,
etc.) y la marca ya clasifica cada uno como activo o no. Una solicitud con `COD_ESTADO_DEUDA` nulo o
inexistente (`E.ACTIVA` nulo) cuenta como no activa.
- *Alternativa descartada:* comparar por texto. Frágil ante renombres y deja sin clasificar los
  estados que no se llamen exactamente así.

### 3. Posición de la columna: inmediatamente después de `CLIENTE`
`ESTADO_CLIENTE` se declara en `RETURNS` justo después de `CLIENTE`, así el Excel la muestra junto al
nombre del cliente. Los consumidores leen por nombre de campo (`SELECT *` + objeto JSON), así que
insertar el campo en el medio de `RETURNS` no rompe nada.
- *Alternativa:* al final de `RETURNS`, la opción de menor riesgo formal pero menos legible para el
  usuario.

### 4. Cálculo por fila, sin caché por cliente
La consulta es por `COD_CLIENTE` (con índice por FK en `CONFIG_CUOTAS_PERIODICAS`) y el volumen es
chico (cientos de saldos por período). No se justifica cachear el último cliente leído.

## Risks / Trade-offs

- [En la base del cliente, "Activa" o "Retirada" podrían tener la marca `ACTIVA` mal configurada] →
  Antes de aplicar el script en la base del cliente, se consulta `ESTADOS_DEUDAS` ahí y se confirma
  con el desarrollador que "Activa" tiene `ACTIVA = 1` y "Retirada" `ACTIVA = 0` (tarea 1.1). Si no,
  se frena y se revisa el criterio.
- [La grilla `grillaSaldos` recibe un campo que no muestra] → Sin efecto:
  `FuncionesGrillas.llenarGrilla` usa las columnas definidas en la grilla.
- [Rollback] → Volver a aplicar el cuerpo actual de `PROC_SALDOS_FAVOR`, que se guarda como
  comentario/respaldo en el mismo script.
