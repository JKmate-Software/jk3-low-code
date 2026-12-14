# Design

## Context

Ver proposal.md (Why y Diagnóstico). Este change no implementa nada: su resultado es el circuito
documentado y una propuesta de regla para validar con Plenitud. Fuente de verdad del código:
plenitud-prod (puede diferir de DESARROLLO; ver el change `ap-tarea-7227-descuento-general-fe-gravado`),
consultado solo con lectura desde `firebird-clientes`.

## Goals / Non-Goals

**Goals:**
- Confirmar el SP que parte la cuota y el que factura cada cuota-pago, con su línea de código.
- Medir el impacto: facturas chicas por mes, cuántas con renglón gravado y cuántas rechazadas por la
  DIAN.
- Dejar alternativas de corrección comparadas.

**Non-Goals:**
- Modificar SPs o el formulario.
- Anular o refacturar las facturas chicas ya emitidas.

## Decisions

1. **Investigar en plenitud-prod con el lote del 2026-12-02 15:02:19** (recibos X-0010 del usuario
   1304 y facturas del 1933 con el mismo `FECHA_HORA_CARGA`), siguiendo
   `CUOTAS_PERIODICAS.COD_MOVIMIENTO_FONDO`, `NRO_COMPROBANTE_IMPUTACION` y
   `NRO_COMPROBANTE_FACTURACION`. Es un caso cerrado y con todos sus datos; alcanza para confirmar el
   circuito sin reproducirlo.
2. **Leer los SPs desde `RDB$PROCEDURE_SOURCE` o `describe-procedure`**, empezando por el evento del
   botón que genera la factura en `abm/facturacion_convenio_fact_individual`, que se obtiene con
   `JKMT_DONDE_SE_USA` en DESARROLLO o con la copia `databases/plenitud/` si existe. No se encadenan
   búsquedas al azar: si el botón no lleva a un SP candidato, se pregunta al desarrollador.
3. **Alternativas a comparar** en la propuesta para el cliente:
   - Tolerancia: un excedente menor a un umbral no parte la cuota siguiente; queda como saldo a favor
     del convenio o como ajuste.
   - Agrupar: la imputación de un afiliado (cuota que se completa más anticipo de la siguiente) sale en
     una sola factura.
   - No facturar el anticipo hasta que la cuota esté completa (facturar al cerrar la cuota).

## Risks / Trade-offs

- [El circuito puede tener ramas por entidad (archivo CSV, `PROC_IMP_CSV_SEMI_FACT_CONV`) que no se
  ven en un solo caso] → Contrastar con 2 o 3 ejemplos de otra configuración (M-0012-00781375,
  M-0012-00790750).
- [Cualquier regla nueva cambia saldos de convenios y la conciliación] → Por eso se valida con el
  cliente antes de abrir el change de corrección.

## Open Questions

- Umbral de tolerancia y destino del excedente (saldo a favor, ajuste, redondeo): lo decide Plenitud.
