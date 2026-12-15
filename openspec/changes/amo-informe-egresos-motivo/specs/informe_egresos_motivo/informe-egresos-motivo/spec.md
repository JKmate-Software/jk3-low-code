## Purpose

Listar los egresos de fondos de un período con el motivo de cada uno (factura de proveedor cancelada, anticipo,
cliente, tercero o concepto), para conciliar Compras contra Contabilidad sin emparejar pagos y facturas a mano.

## ADDED Requirements

### Requirement: Filtros y validación del listado
El formulario `abm/informe_egresos_motivo` SHALL listar en `GRILLA_EGRESOS` los egresos que devuelve
`PROC_LIST_EGRESOS_MOTIVO`, a partir de cuatro filtros:
- `FECHA_DESDE` y `FECHA_HASTA`, obligatorias. Se comparan contra `MOVIMIENTOS_FONDOS.FECHA` e incluyen el día
  completo de `FECHA_HASTA`.
- `SEL_EMPRESA`, opcional. Vacío equivale a todas las empresas y filtra por `TIPOS_COMPROBANTES.COD_EMPRESA`.
- Los tipos de comprobante marcados en `GRILLA_TIPOS_COMP`. Se pasan como número de filtro de
  `TABLA_TEMPORAL_FILTRO`, generado con `PROC_LLENAR_TABLA_TEMP_FILTRO`.

Si un filtro es inválido, el SP MUST devolver una sola fila con `RESULTADO = 0` y `MENSAJE_ERROR`, y el
formulario MUST mostrarla con `BSAlert` sin llenar la grilla.

#### Scenario: Falta una fecha
- **WHEN** el usuario presiona `BTN_BUSCAR` con `FECHA_DESDE` o `FECHA_HASTA` vacía
- **THEN** `PROC_LIST_EGRESOS_MOTIVO` devuelve `RESULTADO = 0` con el mensaje de que faltan las fechas, y
  `GRILLA_EGRESOS` queda vacía

#### Scenario: Rango invertido
- **WHEN** `FECHA_DESDE` es posterior a `FECHA_HASTA`
- **THEN** `PROC_LIST_EGRESOS_MOTIVO` devuelve `RESULTADO = 0` con el mensaje de rango inválido

#### Scenario: Ningún tipo de comprobante marcado
- **WHEN** el usuario presiona `BTN_BUSCAR` sin filas marcadas en `GRILLA_TIPOS_COMP`
- **THEN** el formulario no llama a `PROC_LLENAR_TABLA_TEMP_FILTRO`, `PROC_LIST_EGRESOS_MOTIVO` recibe el filtro
  vacío y devuelve `RESULTADO = 0` con el mensaje de que hay que marcar al menos un tipo de comprobante

#### Scenario: Filtro por empresa
- **WHEN** se elige una empresa en `SEL_EMPRESA`
- **THEN** solo aparecen egresos cuyo `TIPOS_COMPROBANTES.COD_EMPRESA` es esa empresa; con `SEL_EMPRESA` vacío
  aparecen los de todas

#### Scenario: Búsqueda sin resultados
- **WHEN** los filtros son válidos y ningún egreso cumple los criterios
- **THEN** `GRILLA_EGRESOS` queda vacía y el formulario avisa con `BSAlert` que no hay egresos

### Requirement: Exclusión de reversiones y movimientos revertidos
`PROC_LIST_EGRESOS_MOTIVO` MUST excluir:
- Los movimientos anulados (`MOVIMIENTOS_FONDOS.ANULADO = 1`).
- Las reversiones, es decir, los movimientos cuyo `TIPOS_COMPROBANTES.TIPO_COMPROBANTE` es "Reversión de
  fondos".
- Los movimientos revertidos, es decir, los que tienen `COD_MOVIMIENTO_REVERTIDO` informado (el campo va en el
  original y apunta a su reversión), aunque la reversión sea de una fecha fuera del período.

#### Scenario: Pago revertido y su reversión
- **WHEN** el período incluye el pago P-0101-00000038 y su reversión A-0101-00002255 (Plenitud), y el tipo de
  ambos está marcado
- **THEN** ninguno de los dos aparece en `GRILLA_EGRESOS`

### Requirement: Motivo por factura cancelada
Si un egreso tiene cuotas aplicadas en `CUOTAS_PROVEEDORES` (`COD_MOVIMIENTO_FONDO` = el egreso y `ANULADO` en
0 o nulo), `PROC_LIST_EGRESOS_MOTIVO` SHALL devolver una fila por factura cancelada con:
- `MOTIVO` "Pago de factura".
- `TERCERO`/`NRO_DOCUMENTO`: el proveedor de la factura.
- `NRO_FACTURA` y `FECHA_FACTURA`: número y fecha del `COMPROBANTES_PROVEEDORES` de la factura, llegando por
  `CREDITOS_PROVEEDORES`.
- `MONTO_APLICADO`: la suma de `MONTO_PAGADO` de las cuotas de esa factura en ese egreso.

Esta regla MUST tener prioridad sobre las demás: un egreso con cuotas aplicadas nunca se informa como anticipo
ni por su tercero.

#### Scenario: Pago de una sola factura
- **WHEN** se lista el período del pago P-0101-00006819 de SURA (proveedor 13078, Plenitud)
- **THEN** aparece una fila con `NRO_FACTURA` 33267844 y `MONTO_APLICADO` 2.114.797

#### Scenario: Pago de varias facturas
- **WHEN** un pago cancela cuotas de más de una factura
- **THEN** aparece una fila por factura, todas con el mismo `NRO_COMPROBANTE` y `TOTAL_EGRESO`, y la suma de sus
  `MONTO_APLICADO` coincide con el `TOTAL_EGRESO` del pago

### Requirement: Motivo por proveedor o cliente del movimiento
Si un egreso no tiene cuotas aplicadas y `MOVIMIENTOS_FONDOS.COD_PROVEEDOR` está informado,
`PROC_LIST_EGRESOS_MOTIVO` SHALL devolver una fila con:
- `MOTIVO` "Anticipo a proveedor".
- El proveedor como `TERCERO`/`NRO_DOCUMENTO`.
- `MONTO_APLICADO` igual al total del egreso.

Si no tiene proveedor pero sí `MOVIMIENTOS_FONDOS.COD_CLIENTE`, la fila SHALL llevar `MOTIVO` "Pago a cliente"
y el cliente como tercero.

#### Scenario: Pago sin cuotas aplicadas
- **WHEN** un pago de tipo 128 "Pago a Proveedores" no tiene filas en `CUOTAS_PROVEEDORES`
- **THEN** aparece una fila con `MOTIVO` "Anticipo a proveedor" y el proveedor del movimiento como tercero

#### Scenario: Devolución a cliente
- **WHEN** se lista un egreso de tipo 10368 "DEVOLUCIONES" con cliente
- **THEN** aparece una fila con `MOTIVO` "Pago a cliente" y el cliente como tercero

### Requirement: Motivo por tercero del detalle
Si un egreso no tiene cuotas aplicadas, ni proveedor, ni cliente en `MOVIMIENTOS_FONDOS`,
`PROC_LIST_EGRESOS_MOTIVO` SHALL tomar las líneas de `DET_MOVIMIENTOS_FONDOS` con `DEBE > 0` que tengan tercero.
Una línea tiene tercero si informa `TERCERO`, `NRO_DOCUMENTO` o `COD_PROVEEDOR`.

Devuelve una fila por tercero distinto con:
- `MOTIVO` "Tercero del detalle".
- Nombre: `TERCERO` o, si viene vacío, la razón social de `COD_PROVEEDOR`.
- Documento: `NRO_DOCUMENTO` o, si viene vacío, el CUIT del proveedor.
- `MONTO_APLICADO`: la suma del `DEBE` de esas líneas.

#### Scenario: Egreso de pasivos financieros
- **WHEN** se lista el egreso E-1023-00002589 de tipo 130 "EGRESOS PASIVOS FINANCIEROS" (Plenitud)
- **THEN** aparece con `MOTIVO` "Tercero del detalle" y `TERCERO` BANCO CAJA SOCIAL S.A.

### Requirement: Egreso sin tercero
Si un egreso no cumple ninguna de las reglas anteriores, `PROC_LIST_EGRESOS_MOTIVO` SHALL devolver una fila con:
- `MOTIVO` "Sin tercero".
- `TERCERO` y `NRO_DOCUMENTO` vacíos.
- El `CONCEPTO` del movimiento.
- `MONTO_APLICADO` igual al total del egreso.

#### Scenario: Gasto menor
- **WHEN** se lista un egreso de gastos menores sin proveedor, cliente ni tercero en sus líneas al DEBE
- **THEN** aparece una sola fila con `MOTIVO` "Sin tercero" y su `CONCEPTO`

### Requirement: Retenciones de la factura en su primer pago
Las retenciones se registran en movimientos propios que cancelan cuotas de la factura, sin vínculo con el pago
salvo la factura. Por eso `PROC_LIST_EGRESOS_MOTIVO` SHALL informarlas por factura, en `RETENCION_FUENTE`,
`RETENCION_ICA` y `RETENCION_IVA`, solo en la fila del primer pago de esa factura:
- **Retenciones de la factura**: la suma de `PROVEEDORES_RET_IVA_FUENTE` con ese `COD_COMPROBANTE_PROVEEDOR`, de
  movimientos vigentes (no anulados, no reversiones, no revertidos).
- **Primer pago**: el movimiento vigente de fecha más temprana (a igual fecha, el de menor código) con cuotas
  aplicadas a la factura que no sea un movimiento de retención (sin filas en `PROVEEDORES_RET_IVA_FUENTE`). Se
  calcula sobre todos los pagos de la factura, sin importar el período ni los tipos marcados.
- En los demás pagos de la factura, y en los egresos sin factura, las tres columnas van en 0.

Las retenciones MUST NOT aparecer como egresos propios, salvo que el usuario marque sus tipos de comprobante en
`GRILLA_TIPOS_COMP`. En ese caso salen como "Pago de factura", con retenciones en 0.

#### Scenario: Factura con un pago y retenciones
- **WHEN** un pago es el único que cancela una factura con retención en la fuente e ICA
- **THEN** la fila de esa factura muestra los dos importes en `RETENCION_FUENTE` y `RETENCION_ICA`, y las
  retenciones no aparecen como filas aparte

#### Scenario: Factura con dos pagos
- **WHEN** una factura con retenciones se cancela con dos pagos de fechas distintas y ambos están en el período
- **THEN** solo la fila del primer pago muestra las retenciones; la del segundo las muestra en 0

#### Scenario: Primer pago fuera del período
- **WHEN** el primer pago de la factura es anterior a `FECHA_DESDE` y el segundo está en el período
- **THEN** la fila del segundo pago muestra las retenciones en 0

#### Scenario: Egreso sin factura
- **WHEN** se lista un egreso con motivo "Anticipo a proveedor", "Pago a cliente", "Tercero del detalle" o "Sin
  tercero"
- **THEN** `RETENCION_FUENTE`, `RETENCION_ICA` y `RETENCION_IVA` van en 0

### Requirement: Columnas del listado y exportación a Excel
Cada fila de `GRILLA_EGRESOS` SHALL mostrar, en este orden:
1. `FECHA`
2. `NRO_COMPROBANTE`
3. `TIPO_COMPROBANTE`
4. `MOTIVO`
5. `TERCERO`
6. `NRO_DOCUMENTO`
7. `CONCEPTO`
8. `TOTAL_EGRESO`
9. `NRO_FACTURA`
10. `FECHA_FACTURA`
11. `MONTO_APLICADO`
12. `RETENCION_FUENTE`
13. `RETENCION_ICA`
14. `RETENCION_IVA`
15. `EMPRESA`

Las filas van ordenadas por fecha y comprobante. `BTN_EXPORTAR` SHALL descargar un Excel con las mismas filas y
columnas, en el mismo orden.

#### Scenario: Exportar con filas
- **WHEN** hay filas en `GRILLA_EGRESOS` y el usuario presiona `BTN_EXPORTAR`
- **THEN** se descarga `Egresos con motivo <FECHA_DESDE> a <FECHA_HASTA>.xlsx` con las mismas filas y las quince
  columnas en el orden de la grilla

#### Scenario: Exportar sin filas
- **WHEN** `GRILLA_EGRESOS` está vacía y el usuario presiona `BTN_EXPORTAR`
- **THEN** el formulario avisa con `BSAlert` que no hay datos para exportar y no descarga nada
