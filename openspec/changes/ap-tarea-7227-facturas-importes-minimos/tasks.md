# Tasks

## 1. Circuito

- [ ] 1.1 Ubicar el evento del botón que genera la factura en `abm/facturacion_convenio_fact_individual` (`JKMT_DONDE_SE_USA` en DESARROLLO sobre los SPs candidatos de proposal.md, o `databases/plenitud/` si existe la copia) y anotar en design.md el webservice y el SP que llama. Verificación: la cadena botón -> webservice -> SP queda escrita con nombres exactos.
- [ ] 1.2 Leer en plenitud-prod el SP que parte la cuota periódica en `PAGO` 1/2 cuando el pago supera el saldo, con la configuración 381002 (cuotas 69-73) como caso. Verificación: design.md cita el bloque de código y explica cómo se genera el `PAGO` 1 = 8 de la cuota 73.
- [ ] 1.3 Leer en plenitud-prod el SP que crea una factura por cada cuota-pago, con el lote del 2026-12-02 15:02:19 (X-0010-00090491/92, M-0012-00783110/11). Verificación: design.md explica por qué salen dos facturas y por qué los renglones de la factura de 8 se redondean a 2 + 5,3 con IVA 0 en PLENIPET.
- [ ] 1.4 Contrastar con M-0012-00781375 (`PAGO` 1) y M-0012-00790750 (`PAGO` > 1), y anotar si siguen el mismo circuito o hay otra rama.

## 2. Impacto y propuesta

- [ ] 2.1 Medir en plenitud-prod, por mes de 2026: facturas de menos de $100 del circuito, cuántas tienen un renglón gravado y cuántas tienen rechazo en `LOG_COMP_SERVICIOWEB`. Dejar las consultas y los resultados en `docs/explorations/7227-facturas-importes-minimos.md`.
- [ ] 2.2 Escribir en el mismo documento las alternativas de design.md (tolerancia, agrupar, facturar al cerrar la cuota), con su efecto en saldos del convenio, conciliación y factura electrónica, y un mensaje en lenguaje llano para validar la regla con Plenitud. Verificación: el desarrollador revisa el documento.

## Workflow follow-up

- Con la regla validada por el cliente, abrir el change de corrección con `jkmate-propose`, con los SPs identificados en este change.
- Archivar este change cuando el documento esté revisado.
