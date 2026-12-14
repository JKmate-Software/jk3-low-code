# Design

## Context

Ver proposal.md (Why y Diagnóstico). En `PROC_FACT_CONVENIO_CONTRATOS_SS` el detalle se arma con un
`FOR` sobre `LIST_DET_TOTAL_CONTRATOS_SS` (un `PROC_INSERT_DETALLE_COMPROBANTE` por servicio) y, al
salir del loop, una única llamada a `PROC_INSERT_DETALLE_DESCUENTO` con el total de
`SEMI_FILTRO_FACT_CONVENIOS.DESCUENTO_APLICADO` y la variable `COD_SERVICIO` que quedó del último
renglón. `PROC_INSERT_DETALLE_DESCUENTO` calcula `NETO`/`NO_GRAVADO`/IVA con la condición del artículo
de referencia y no completa `ORDEN_DETALLE` ni `TABLA_DETALLE`.

El SP desktop `PROC_GENERA_FACT_CONTRATOS_SS` ya hace el descuento por servicio dentro del loop (rama
`PRJ_APOGEO`), leyendo `DESCUENTO_APLICADO` de `LIST_DET_TOTAL_CONTRATOS_SS`: es el precedente.

## Goals / Non-Goals

**Goals:** que cada renglón tenga su descuento, vinculado y con su propia condición de IVA, sin tocar
objetos compartidos.

**Non-Goals:** cambiar `PROC_INSERT_DETALLE_DESCUENTO` o los generadores del XML de FE; recalcular
facturas ya emitidas; cambiar el importe de los renglones.

## Decisions

1. **Mover el descuento dentro del loop del detalle.** Se lee `DESCUENTO_APLICADO` de
   `LIST_DET_TOTAL_CONTRATOS_SS` (ya repartido por servicio y cuadrado a 2 decimales) y, después de
   insertar cada renglón, se llama a `PROC_INSERT_DETALLE_DESCUENTO` con el `COD_SERVICIO` de ese
   renglón. Alternativa descartada: prorratear el total a mano en el SP; duplicaría el reparto que ya
   resuelve `LIST_DET_CONTRATOS_SS_XSERV`.
2. **Vincular con un `UPDATE` posterior y no cambiar la firma de `PROC_INSERT_DETALLE_DESCUENTO`.**
   El renglón se identifica con `MAX(ORDEN)` de `DET_COMPROBANTES` recién insertado y la fila de
   descuento con `MAX(ORDEN)` de `DET_COMPROBANTES_DESCUENTOS`; se actualiza `ORDEN_DETALLE` y
   `TABLA_DETALLE` = 'DET_COMPROBANTES'. Alternativa descartada: agregar `ORDEN_DETALLE` como parámetro
   del SP compartido (riesgo ALTO para `PROC_GENERA_FACT_CONTRATOS_SS`, `PROC_FACTURA_CONTRATO_LIQ` y
   `PROC_CREAR_FACT_LIQ_CONTR_ARTI`). El `MAX(ORDEN)` es seguro porque la factura se arma entera dentro
   de la misma invocación y nadie más escribe ese comprobante en el medio.
3. **`COD_CAT_DESCUENTO` se lee del contrato una vez, antes del loop**, con la misma prioridad de hoy
   (`COALESCE(COD_CAT_DESCUENTO_FIJO, CONTRATOS_SS.COD_CAT_DESCUENTO)`).
4. **Total del descuento = cuotas seleccionadas.** Sale de `LIST_DET_TOTAL_CONTRATOS_SS`, que filtra
   `SELECCION = 1`; hoy la suma directa no lo filtraba. Es la corrección esperada: el `MERGE` de
   `CUOTAS_PERIODICAS` solo da por pagadas las seleccionadas.
5. **Cambio mínimo sobre el SP existente**: mismo nombre, misma firma y mismo estilo; no se lo
   reestructura con el patrón público/privado.

## Risks / Trade-offs

- [DESARROLLO y plenitud-prod divergen en este SP: producción valida
  `TIPOS_VENCIMIENTOS.FACTURAR_A_EMPRESA = 0` y llama a `PROC_PROGRAMAR_NOTIF_FACT_CONTR`; DESARROLLO no
  valida eso y llama a `PROC_PROGRAMAR_NOTIF_CONTRATO`] → Migrar el `CREATE OR ALTER` de DESARROLLO
  haría perder en producción esa validación. Antes de aplicar, el desarrollador decide si DESARROLLO se
  alinea con producción (task 1.2); si se alinea, el script se ajusta y se vuelve a pedir ok.
- [`DESCUENTO_APLICADO` de un servicio con importe 0 por redondeo] → No se graba fila (condición
  `> 0`), igual que hoy con el total.
- [Facturas ya aprobadas con el descuento mal clasificado] → Quedan como están; se informa al cliente
  para que contabilidad decida (fuera de alcance).
- [Un `COD_CAT_DESCUENTO` con `COD_CUENTA_FIJA_DESCUENTO` hace que `PROC_INSERT_DETALLE_DESCUENTO`
  grabe todo como exento] → Comportamiento actual del SP compartido, no cambia; en Plenitud
  `COD_CAT_DESCUENTO` llega NULL.

## Migration Plan

1. Rollback del SP actual de DESARROLLO a `rollback/`.
2. Aplicar `pendientes/01-proc_fact_convenio_contratos_ss-descuento-por-renglon.sql` en DESARROLLO.
3. Probar con el lote de datos de prueba (contrato con ELITEEXE + PLENIPET y descuento).
4. Llevar a Plenitud por el repositorio central de migraciones (ClienteFlutterMigraciones), después de
   reconciliar la divergencia. Rollback: el script de `rollback/`.
