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

### Requirement: Importe de las alícuotas redondeado al grabar

Al grabar (`btnGrabar` → `grabarFacturaProveedor` → webservice `guardarSemiComprteProv`),
`PROC_GUARDAR_SEMI_COMPPROVEEDOR` SHALL insertar `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` como
`ROUND(COALESCE(MONTO_IVA, 0), CANT_DECIMALES)`, con `CANT_DECIMALES` de `PROC_GET_CANT_DECIMALES`.
`COMPROBANTES_PROVEEDORES` y `DET_COMPROBANTES_PROVEEDORES` MUST copiarse sin redondeo adicional, como
hoy. La firma MUST NOT cambiar.

#### Scenario: Alícuota editada con decimales en un cliente sin decimales

- **WHEN** `PROC_GET_CANT_DECIMALES` devuelve 0 y en "Editar alícuotas" (`PROC_SET_SEMI_DET_COMP_PROV_ALI`)
  una alícuota de 19% queda con base 1.234, o sea `SEMI_DET_COMP_PROV_ALICUOTAS.MONTO_IVA` = 234,46, y se
  graba el comprobante
- **THEN** `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` de esa alícuota queda en 234

#### Scenario: Cliente con decimales (sin regresión)

- **WHEN** `PROC_GET_CANT_DECIMALES` devuelve 2 o más y `MONTO_IVA` tiene a lo sumo esa cantidad de
  decimales
- **THEN** `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` queda igual que antes del cambio
