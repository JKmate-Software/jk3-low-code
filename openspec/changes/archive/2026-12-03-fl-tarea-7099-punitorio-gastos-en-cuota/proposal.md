**Tarea JKmate:** #7099 -- Corregir grabación de punitorio y gastos en cuotas periódicas al cobrar desde Imputación y Facturación JK3
**Ticket JKmate:** #75522 -- Error en cobranza (no se ve reflejado el punitorio)

# Proposal

## Why

Al cobrar desde Imputación y Facturación (`abm/imputyfacturacion`) una cuota que todavía no tiene factura, el punitorio
(moratoria) y los gastos de cobranza que carga el cajero no se graban en la cuota ni salen como línea propia en la
factura: quedan mezclados en el importe de la cuota. En Organización Martínez el cubo "Cobranza Plan Comunidad" mostró
$23.500 en una cuota cobrada por $25.000 ($1.500 de moratoria) y Carolina tuvo que corregir las cuotas a mano (tickets
#75522 y #T-75303). La causa está en `PROC_PROCESAR_PAGOS_YF`: en el cobro total el tope de punitorio y gastos que le
pasa a `PROC_PROCESAR_PAGOS_YF_DET_COMP` sale de variables sin cargar (0), y `DET_COMP` recorta el punitorio a 0.

## What Changes

- `PROC_PROCESAR_PAGOS_YF_DET_COMP`: el punitorio y los gastos de cada cuota sin factura previa se toman de
  `SEMI_PAGOS_MOSTRADOR` con un tope **por cuota** según lo que cubre su `CANCELA` (gastos primero, después punitorio,
  igual que el pago parcial de `PROC_PROCESAR_PAGOS_YF`), en lugar del tope global `PGASTOS_AUX`/`PPUNITORIO_AUX` que
  hoy llega en 0. Con eso:
  - la cuota queda con `PUNITORIO`/`GASTOS` grabados y su `MONTO` sin ellos;
  - la factura lleva la línea de punitorio (`DET_COMPROBANTES_GASTOS`, gasto de moratorio) y la de gastos de cobranza
    (artículo de gastos del perfil) separadas de las líneas de la cuota;
  - vale para cuotas sin agrupar y agrupadas (`PAGRUPAR_CUOTAS`), y para créditos (`CUOTAS`).
  - Misma firma: `PROC_PROCESAR_PAGOS_YF` activa el tope por cuota pasando `PGASTOS_AUX`/`PPUNITORIO_AUX` en NULL solo
    en los cobros sin nota de débito; en los cobros con nota de débito sigue pasando los valores de hoy y `DET_COMP` se
    comporta exactamente igual que antes.
- `PROC_PROCESAR_PAGOS_YF`, bloque de cargos del cobrador (`DET_COMPROBANTES_CARGOS`): para las cuotas sin factura
  previa, mismo tope por cuota, y `NOTA_DEBITO` NULL se trata como 0, de modo que el punitorio y los gastos se cargan
  como recargos de la factura nueva (hoy no se cargan y el cargo queda imputado por 23.500 sobre una factura de 25.000).
  Misma firma.
- Sin cambios en el formulario (el JS ya manda el punitorio y los gastos a `SEMI_PAGOS_MOSTRADOR`).

Fuera de alcance:
- Rama de nota de débito (cuotas con factura previa): `PROC_PROCESAR_PAGOS_YF_GENND`, `PROC_PROCESAR_PAGOS_YF_GENNDCOM`,
  `PRV_PAGOS_YF_ND_INTERES_PRORR` y la tarea #6335 (interés prorrateado de `PRJ_TEPIC`) no se tocan, y su comportamiento
  en `PROC_PROCESAR_PAGOS_YF` queda igual.
- Cobros con "Generar nota de crédito" tildado que incluyan cuotas sin factura previa con punitorio, y cobros mixtos
  (cuotas con y sin factura previa con punitorio): pasan por la rama de ND; se documenta el problema, no se corrige.
- `NOTA_CREDITO` NULL en el bloque de cargos (descuentos que no se cargan en el cargo del cobrador): mismo patrón, otro
  alcance.
- Reportes de factura y recibo: cómo se imprime el detalle es otro tema; este change asegura que en la base quede bien.
- Corrección de datos históricos.

## Capabilities

### New Capabilities
- `imputyfacturacion/punitorio-gastos-cobro`: cómo quedan el punitorio y los gastos de cobranza cargados en el cobro de
  una cuota sin factura previa (cuota, factura y cargo del cobrador).

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111704-imputyfacturacion/` sin cambios de estructura ni de eventos (no se usan
  tools MCP de estructura). Queda tomado para pruebas.
- **BD** (sin cambios de esquema, solo lógica interna, misma firma):
  - `PROC_PROCESAR_PAGOS_YF` -> `db-scripts/imputyfacturacion/pendientes/fl-7099-proc_procesar_pagos_yf.sql`
  - `PROC_PROCESAR_PAGOS_YF_DET_COMP` -> `db-scripts/imputyfacturacion/pendientes/fl-7099-proc_procesar_pagos_yf_det_comp.sql`
  - Respaldos previos en `db-scripts/imputyfacturacion/rollback/`.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `PROC_PROCESAR_PAGOS_YF` -> webservice `setProcesarPagosYF` -> `abm/imputyfacturacion` (FORM_SCRIPTS) (riesgo MEDIO:
    solo lógica interna).
  - `PROC_PROCESAR_PAGOS_YF` -> webservice `setProcesarPagosYF` -> `abm/movimientosfondos` (FORM_SCRIPTS) (riesgo MEDIO:
    solo lógica interna; usa el mismo motor de imputación).
  - `PROC_PROCESAR_PAGOS_YF_DET_COMP`: sin webservices; único dependiente en `RDB$DEPENDENCIES` es
    `PROC_PROCESAR_PAGOS_YF` (riesgo MEDIO).
- **Todas las instalaciones** que cobren punitorio o gastos en cuotas sin factura previa (incluidas Tepic y Valles
  Unidos) pasan a grabarlos en la cuota y a facturarlos en línea propia. Con punitorio > 0 ahora se exige categoría de
  gasto de moratorio (`COD_GASTO`, del combo o del perfil) y, con gastos > 0, el artículo de gastos del perfil: si faltan,
  el cobro se rechaza con "FALTA EL PARAMETRO COD_GASTO" / "FALTA EL PARAMETRO DEL ARTICULO GASTO EN EL PERFIL".
- **Despliegue en el cliente**: Organización Martínez tiene una versión anterior de `PROC_PROCESAR_PAGOS_YF` (llama a
  `DET_COMP` con 11 parámetros); necesita además las versiones actuales de `PROC_PROCESAR_PAGOS_YF_DET_COMP` y
  `PROC_PROCESAR_PAGOS_YF_GENNC` (migraciones 7, 32 y 38 de APELAEZ).
- **Dependencias nuevas en `dependencias.json`**: ninguna.
