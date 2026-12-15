# Spec Delta

## ADDED Requirements

### Requirement: Decimales del cálculo de la línea desde el neto

`JKMT_TOTAL_IMPORTE_ART_PROV_NET` SHALL redondear `NETO_TOTAL`, `IVA`, `IMPUESTO`, percepciones,
`NO_GRAVADO`, `EXENTO` y `PRECIO_UNITARIO` con los decimales de `PROC_GET_CANT_DECIMALES_COMPRAS`
(`DECIM_COMP`), salvo con el precompilador `PRJ_TEPIC`, donde SHALL seguir usando `PROC_GET_CANT_DECIMALES`.
El ajuste de la diferencia de redondeo sobre el `IVA` MUST correr solo con más de 0 decimales, igual que en
`JKMT_TOTAL_IMPORTE_ART_PROV`. Su firma MUST NOT cambiar.

#### Scenario: Cliente sin decimales

- **WHEN** `PROC_GET_CANT_DECIMALES_COMPRAS` devuelve 0 y `GRILLA_ARTICULOS` calcula desde el neto
  (`JKMT_TOTAL_IMPORTE_ART_PROV_NET`) una línea de neto 1.234 con IVA 19%
- **THEN** devuelve `NETO_TOTAL` = 1.234 e `IVA` = 234, sin centavos

#### Scenario: Cliente con dos decimales (sin regresión)

- **WHEN** `PROC_GET_CANT_DECIMALES_COMPRAS` devuelve 2 (DESARROLLO) y se calcula `LEFBOV1.4` desde un neto
  de 1.000.000
- **THEN** devuelve lo mismo que antes del cambio: `NETO_TOTAL` = 1.000.000, `IVA` = 100.000 e
  `IMPUESTO` = 20.000

#### Scenario: Tepic

- **WHEN** existe el precompilador `PRJ_TEPIC`
- **THEN** los decimales salen de `PROC_GET_CANT_DECIMALES`, como antes del cambio

### Requirement: Comprobante redondeado al grabar

Al grabar (`btnGrabar` → `grabarFacturaProveedor` → webservice `guardarSemiComprteProv`),
`PROC_GUARDAR_SEMI_COMPPROVEEDOR`, con `CANT_DECIMALES` de `PROC_GET_CANT_DECIMALES`:

- SHALL, antes de copiar a las tablas reales (y después de `PRV_CONV_SEMI_COMP_PROV_MON`), redondear
  `SEMI_DET_COMP_PROV_ALICUOTAS.MONTO_IVA` a `CANT_DECIMALES` y recalcular cabecera y detalle con
  `PROC_SET_SEMI_PROV_ACT_TOTALES`, de modo que `COMPROBANTES_PROVEEDORES.IVA`/`IMPUESTO`/percepciones
  coincidan con la suma de `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE`.
- SHALL insertar `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` como `ROUND(COALESCE(MONTO_IVA, 0), CANT_DECIMALES)`.
- SHALL, después de copiar crédito y cuotas, si `ABS(COMPROBANTES_PROVEEDORES.TOTAL -
  CREDITOS_PROVEEDORES.MONTO) < 1` y es distinto de 0, sumar la diferencia a `CREDITOS_PROVEEDORES.MONTO` y a
  la cuota 1 (`CUOTA` = 1, `PAGO` = 1) de `CUOTAS_PROVEEDORES`.

Las facturas de contado (movimiento de fondos) quedan fuera de este requirement. La firma MUST NOT cambiar.

#### Scenario: Alícuota editada con decimales en un cliente sin decimales

- **WHEN** `PROC_GET_CANT_DECIMALES` devuelve 0, una factura a crédito de neto 1.410.000 con IVA 10% queda,
  por "Editar alícuotas" (base 1.410.005), con `SEMI_DET_COMP_PROV_ALICUOTAS.MONTO_IVA` = 141.000,5 y cuotas
  armadas sobre 1.551.000,5, y se graba el comprobante
- **THEN** `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` = `COMPROBANTES_PROVEEDORES.IVA` = 141.001,
  `TOTAL` = 1.551.001, `CREDITOS_PROVEEDORES.MONTO` y la suma de `CUOTAS_PROVEEDORES.MONTO_CUOTA` = 1.551.001,
  y el asiento generado queda balanceado

#### Scenario: Cliente con decimales (sin regresión)

- **WHEN** `PROC_GET_CANT_DECIMALES` devuelve 2 o más y los importes tienen a lo sumo esa cantidad de
  decimales
- **THEN** alícuotas, cabecera, detalle, crédito y cuotas quedan igual que antes del cambio
