**Tarea JKmate:** #6938 -- Ampliar TMP_CORREGIR_IVA_FACTURAS_ART para comprobantes con IVA no computable
**Ticket JKmate:** #73822 -- Reporte para DIO Infor de Comproba Y Traslado IVA

# Proposal

## Why

Al reclasificar comprobantes de proveedores (tipo y artículo del renglón), el desglose de IVA del renglón
tiene que seguir la configuración del artículo nuevo para que la DIOT salga bien. Hoy
`TMP_CORREGIR_IVA_FACTURAS_ART` solo cubre dos casos de renglones sin IVA (exento → tasa 0% y tasa 0% →
exento). Cuando el artículo pasa a otra configuración (por ejemplo, de exento a 16%, o de 16% a exento),
los renglones quedan desalineados y se corrigen a mano.

En los tipos con `IVA_NO_COMPUTABLE` = 1 se puede corregir en cualquier dirección sin tocar el asiento:
`GENERAR_ASIENTO_PROV` imputa al gasto NETO + EXENTO + NO_GRAVADO + IVA del renglón, en la cuenta de compra
del artículo, sin discriminar el IVA. Rearmar el desglose no cambia ese importe. Solo hay que asegurar que
la cuenta del artículo actual sea la misma con la que se generó el asiento, porque el asiento no se
regenera.

## What Changes

- `TMP_CORREGIR_IVA_FACTURAS_ART(P_FECHA_DESDE)` (SP descartable en tepic-prod) suma un modo para los
  comprobantes de tipos con `IVA_NO_COMPUTABLE` = 1. Cada renglón se rearma según la configuración actual de
  su artículo: 16% (alícuota 77), 0% (alícuota 102), exento o no gravado. Esto vale en cualquier dirección,
  también si el renglón ya tiene IVA discriminado. El importe del renglón (NETO + EXENTO + NO_GRAVADO + IVA)
  y el TOTAL no cambian.
- Un comprobante solo se toca si, por cada cuenta de compra de los artículos de sus renglones, la suma de
  esos importes coincide con lo imputado a esa cuenta en su asiento de módulo. Si no coincide, sus
  renglones quedan como excluidos por cuenta.
- Las retenciones (filas con `ES_IVA` = 0, como ISR RESICO) no se tocan.
- Los casos A y B actuales siguen iguales para los tipos sin `IVA_NO_COMPUTABLE`. Esos comprobantes quedan
  fuera de A y B, porque los cubre el modo nuevo.
- El SP devuelve columnas nuevas para el modo no computable y para los excluidos por cuenta.
- Se actualizan los pasos 1 (conteo), 2 (respaldo) y 5 (verificación) del script.
- Validación contra la planilla de la contadora `workspace/Diot/Correcion Articulos No Deducibles.xlsx`
  (hoja COME-004, 69 comprobantes de tipos 10940 y 10731, enero a noviembre de 2026), donde están los
  comprobantes en los que cambió la configuración del artículo, el artículo, se partió la línea o cambió el
  tipo de comprobante. Por comprobante se comparan en tepic-prod el tipo, Tasa 0%, Exento, Gravado, IVA,
  Otros impuestos, Total factura y los artículos de los renglones, y se deja un informe de diferencias en
  `docs/explorations/`.
- Se corrigen en tepic-prod solo las diferencias de desglose que conservan el importe del renglón y la
  cuenta del asiento (mismo criterio que el bloque C): en comprobantes con un único renglón por categoría,
  el renglón queda con los valores de la planilla, incluido el redondeo del IVA. Lo que requiera cambiar
  artículo, tipo de comprobante, total o asiento queda en el informe para que lo resuelva la contadora.

## Capabilities

### New Capabilities
- `exportar_diot/iva-renglones-segun-articulo`: corrección descartable de los renglones de facturas de
  proveedor para que su desglose de IVA coincida con la configuración actual del artículo
  (`TMP_CORREGIR_IVA_FACTURAS_ART`). Incluye los casos A y B vigentes y el modo nuevo para tipos con IVA no
  computable.

### Modified Capabilities
- Ninguna. `TMP_CORREGIR_IVA_FACTURAS_ART` nunca tuvo spec propio: salió como seguimiento de
  `apt-tarea-6818-tasa0-proveedor` (design D11).

## Impact

- **Código / formulario**: ninguno. No hay formulario ni evento afectado. El SP se corre a mano desde
  `db-scripts/exportar_diot/otras-bases/tepic-prod-tmp-corregir-iva-facturas-art.sql`.
- **Tools MCP de estructura**: ninguna.
- **BD**: `CREATE OR ALTER PROCEDURE TMP_CORREGIR_IVA_FACTURAS_ART` en **tepic-prod**, con cambio de firma de
  salida (columnas nuevas). Es un objeto descartable (`TMP_`): no existe en DESARROLLO ni en el repositorio
  de migraciones. Va fuera de `pendientes/`, como en 6818 D7. Antes, el fuente vigente se respalda en
  `rollback/`. Sin cambios de esquema.
- **Datos que modifica al correrlo** (tepic-prod): `DET_COMPROBANTES_PROVEEDORES`, `COMPROBANTES_PROVEEDORES`,
  `DET_COMPROBANTES_PROV_ALICUOTAS` y `PROVEEDORES_TIPOS_ALICUOTAS`. Asientos: ninguno.
- **Validación contra la planilla** (tepic-prod): solo `SELECT` por `firebird-clientes`, más un script de
  corrección `db-scripts/exportar_diot/otras-bases/tepic-prod-correccion-planilla-no-deducibles.sql` con su
  respaldo en `rollback/`, aplicado con ok puntual. Toca las mismas tablas de detalle y cabecera; asientos:
  ninguno.
- **Consumidores**: ninguno. El SP no está linkeado a webservices ni formularios y nadie lo llama
  (`JKMT_DONDE_SE_USA` no aplica a un objeto de una base de cliente que no existe en DESARROLLO).
- **DIOT**: los renglones corregidos de 10731 y 10940 van a aparecer con IVA 16% en el borrador. Así ya pasa
  con los que se cargaron bien (spec `comprobante-construccion-diot`, "Tipo no computable que no es de
  construcción"). Para 10941 se superpone con `TMP_CORREGIR_IVA_CONSTRUCCION`, que queda cubierto.
- **Dependencias** (`dependencias.json`): ninguna.
