# Design

## Context

Ver proposal.md - Why. En la versión vigente de `PROC_CONSULTA_ISR_TEPIC` (cambio r de
`apt-tarea-7014-isr-articulo-y-agrupacion`, 30.454 caracteres en tepic-prod el 2026-11-27):

- `CESION` / `ESTATUS_PRODUCTOS_CESION` se leen dentro del bloque `IF (:FECHA < '01/01/2026')`, con
  `MIG_CONTRATO.IDCONTRATOCD` (contrato destino de Intelisis y su estatus), `FIRST 1` por propuesta.
- `ESTATUS_OTORGAMIENTO` se calcula al final con el cambio o (tarea 6937): cancelado hasta el corte =
  "Otorgado"; primer servicio posterior al corte = "No Otorgado"; si no, la descripción actual.
- `FECHA_DE_OTORGAMIENTO` ya está calculada para todos los contratos: Devengado de Intelisis o, si no
  hay, el primer servicio de sepelio.

Cesiones en JakeMate (verificado en tepic-prod, 2026-11-27):

- El trámite vive en `CAMBIOS_TITULARES` (`FECHA_HORA`) y sus movimientos en
  `HIST_CONTRATOS_CLIENTES` (`COD_CONTRATO`, `COD_CLIENTE`, `ORDEN`, `TIPO_CAMBIO`,
  `COD_MOTIVO_CAMBIO_TITULAR`). Mismo criterio de cesión que
  `consultageneralcliente/trazabilidad-cesiones-derechos`: motivo con `ES_TRANFERENCIA_CONTRATO = 1`.
- 216 trámites (190 cesión voluntaria, 26 juicio intestamentario), entre el 08/01/2026 y el
  27/11/2026. No hay cesiones de JakeMate anteriores a 2026.
- `CAMBIOS_TITULARES.FECHA_HORA` y `HIST_CONTRATOS_CLIENTES.FECHA_MODIFICACION` coinciden en fecha
  en todas las filas `Inserción` de `ORDEN` 1.
- 203 trámites insertan un titular en `ORDEN` 1. Los otros 13 reordenan titulares (filas
  `Modificación`, que guardan el valor anterior) o tocan otros órdenes: ahí el historial no dice con
  certeza quién quedó primero.
- Nombres de los nuevos titulares: máximo 36 caracteres. Descripciones de `ESTADOS_OTORGAMIENTOS`:
  máximo 21 ("Parcialmente Otorgado") + 11 de la fecha, dentro de `VARCHAR(50)`.

## Goals / Non-Goals

**Goals:**
- Un bloque nuevo (cambio s) al final del cálculo de cada fila, después del cambio o, para que pise
  los valores ya calculados solo en los contratos cedidos en JakeMate.

**Non-Goals:**
- Cambiar el tratamiento de las cesiones de Intelisis o de las propuestas tipo 1016 "SF Cesion
  Derechos", que siguen excluidas del reporte.
- Informar al cesionario como cliente (`CLIENTE` / `NOMBRE_DEL_CLIENTE` siguen siendo los de la
  factura original).

## Decisions

**Corte por fecha de la cesión, no de la venta.** El bloque nuevo va fuera del `IF (:FECHA <
'01/01/2026')`: un contrato vendido en 2023 y cedido en 2026 tiene que mostrar la cesión. Como en
JakeMate no hay cesiones anteriores a 2026, "Intelisis hasta el 31/12/2025, JakeMate desde el
01/01/2026" se cumple sin una fecha fija en el código: alcanza con filtrar el trámite por
`FECHA_HASTA`. Alternativa descartada: fijar `'01/01/2026'` en el filtro, que no agrega nada y
dejaría afuera una cesión cargada con fecha anterior por error.

**Fecha del trámite = `CAST(CAMBIOS_TITULARES.FECHA_HORA AS DATE)`.** Es la fecha de la cabecera
del trámite y coincide con `FECHA_MODIFICACION`. El último trámite sale de `ORDER BY FECHA_HORA DESC,
COD_CAMBIO_TITULAR DESC`.

**Nuevo titular: `Inserción` en `ORDEN` 1 del trámite; si no hay, el titular actual.** Pedido del
desarrollador: nombre, `ORDEN` 1, último trámite. Para los 13 trámites que no insertan en `ORDEN` 1,
el titular actual de `CONTRATOS_CLIENTES` es la mejor aproximación. Puede diferir del de la fecha
hasta solo si hubo otra cesión después, que es un caso marginal. `TIPO_CAMBIO STARTING WITH 'Inser'`
evita el literal con tilde, que depende del charset de la conexión con que se aplique el script.

**Estatus "actual" = `ESTADOS_OTORGAMIENTOS` de `CONTRATOS.COD_ESTADO_OTORGAMIENTO`, sin CR/LF.**
Se vuelve a leer porque la variable `ESTATUS_OTORGAMIENTO` ya quedó pisada por el cambio o. Fecha
= `FECHA_DE_OTORGAMIENTO` ya calculada, formateada `dd/mm/aaaa` con `LPAD`/`EXTRACT`. Sin fecha,
solo el estatus. `LEFT(..., 50)` como resguardo del tamaño de la columna.

**Pisa la cesión de Intelisis.** Si un contrato tuviera las dos, gana la de JakeMate, que es
posterior por construcción.

Convenciones Firebird (`convenciones-jkmate:firebird-conventions`): `UPPER_SNAKE_CASE`, sin
`WHEN ... DO`, encabezado actualizado (`Descripcion` con el cambio s y `Ultima modificacion`). El SP
mantiene su nombre y su firma, que no siguen el prefijo `PROC_LIST_`: renombrarlo rompería el panel
913.

## Risks / Trade-offs

- [El SP tarda más] → dos o tres lecturas indexadas por fila (`HIST_CONTRATOS_CLIENTES` tiene índices
  por `COD_CONTRATO` y `COD_CAMBIO_TITULAR`). Se compara el tiempo de la corrida completa contra el
  de la versión anterior.
- [Error de sintaxis o de tipos al aplicar] → el `CREATE OR ALTER` falla sin aplicar nada. Las
  subconsultas del bloque se probaron como `SELECT` sueltos en tepic-prod (2026-11-27) con los
  contratos 7499, 15624, 20604, 39664, 44614 y 116537.
- [Titular aproximado en los 13 trámites sin `Inserción` en `ORDEN` 1] → se acepta: es el titular
  actual.

## Migration Plan

1. Respaldo de la versión vigente en `rollback/` (task 1.1).
2. Aplicar `pendientes/apt-tarea-7016-isr-contratos-cedidos-01-sp.sql` en tepic-prod con el ok del
   desarrollador.
3. Rollback: aplicar el respaldo, que restaura el cambio r (tarea 7014).
4. Subir el SP al repositorio de migraciones cuando termine la excepción de tepic-prod (≈ 2026-12-01).
