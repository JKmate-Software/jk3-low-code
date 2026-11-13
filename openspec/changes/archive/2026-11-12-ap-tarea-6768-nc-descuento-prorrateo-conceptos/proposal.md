**Tarea JKmate:** #6768 -- Revisar prorrateo del descuento entre conceptos en NC por descuento de Imputación y Facturación (abm/imputyfacturacion)

# Proposal

## Why

La NC por descuento que genera Imputación y Facturación (`abm/imputyfacturacion`, proceso 1111111704) no reparte
el descuento entre los conceptos de la factura de origen:

- **tepic-prod**: `PROC_PROCESAR_PAGOS_YF_GENNC` arma una línea por factura de origen, con el primer artículo que
  encuentra (`FIRST 1` sin `ORDER BY`).
- **DESARROLLO y Plenitud**: arma una sola línea con el artículo genérico del perfil (`COD_ARTICULO_NOTA_CREDITO`).

En ninguno de los dos casos la NC respeta los conceptos ni su configuración impositiva. Ejemplo real en tepic-prod:
la factura F-0001-90003103 (ATAU-4200 por 14.725,00 y SERV-0007 por 16.340,00) generó la NC N-0001-00006499 con una
sola línea ATAU-4200 de 125,27. Desde 2025 hay 1.176 facturas de origen con más de un concepto en esta situación, y
4 de ellas mezclan conceptos gravados y exentos. En esas 4, el IVA de la NC queda mal.

Además, cuando la cuota todavía no tiene factura y se marca "Genera nota de crédito" (`GENERA_NOTA_CRED = 1`), el
descuento queda en la factura nueva (vía `PROC_INSERT_DETCOMP_DESC_XDETFI`) **y también** en la NC. En tepic-prod
hay 12 NC del período ene/2025 a sep/2025 que coinciden con este doble descuento.

Por último, DESARROLLO tiene versiones más viejas que tepic-prod de varios SPs del circuito, y
`PROC_PROCESAR_PAGOS_YF` perdió el cálculo de `COD_PROPUESTA_CUOTAS` (change
`ap-imputyfacturacion-propuesta-y-observacion-comprobante`). Por eso la factura, el movimiento de fondos y el
comprobante de imputación quedan hoy con la propuesta en NULL, también en tepic-prod.

## What Changes

- **Sincronizar DESARROLLO con tepic-prod**, que tiene la versión más nueva. La copia local de Plenitud, del
  2026-08-15, es igual o más vieja; plenitud-prod no estuvo accesible.
  - Se copian textualmente: `PROC_PROCESAR_PAGOS_YF_GENNC`, `PROC_PROCESAR_PAGOS_YF_NCCUOTA`,
    `PROC_PROCESAR_PAGOS_YF_DET_COMP`, `PROC_INSERT_DETALLE_COMPROBANTE`, `PROC_ACT_TOTAL_COMPRO_DE_DET` y
    `PROC_INSERT_DETCOMP`.
  - Dependencias que faltan en DESARROLLO: `PROC_INSERT_DETCOMP_GASTO`, `PROC_INSERT_DETCOMP_RECA_PLAN`,
    `PROC_INSERT_DETCOMP_DESC_PLAN`, `PROC_INSERT_DETCOMP_DESCU_ORDEN`, `PROC_INSERT_DETCOMP_DESC_XDETFI` y la
    columna `SEMI_FILTRO_ART_DET_COMP.TABLA`.
  - `PROC_CREAR_FACT_DE_TALON_TRANS` y `JKMT_TOTAL_IMP_ART` **no se tocan**. En el primero, DESARROLLO mantiene
    comentado el bloque de impresora fiscal, por decisión del desarrollador.
- **Restaurar en `PROC_PROCESAR_PAGOS_YF` el cálculo de `COD_PROPUESTA_CUOTAS`**, tomado del script aplicado
  `20260922-movimiento-fondo-propuesta.sql`.
- **NC por descuento prorrateada entre los conceptos de la factura de origen**, para todos los clientes salvo la
  rama `PRJ_PARQUES_DE_CHILE`:
  - Se reparte en proporción al total con impuestos de cada concepto. La base son las líneas de
    `DET_COMPROBANTES` con `TOTAL > 0`.
  - Cada línea de la NC lleva el artículo del concepto. Sus impuestos los calcula `JKMT_TOTAL_IMP_ART` con la
    categoría de IVA del cliente.
  - La última línea absorbe la diferencia de redondeo.
- **Facturar antes de generar la NC**: `PROC_PROCESAR_PAGOS_YF` emite primero la factura de las cuotas que no
  tienen, y después genera la NC.
  - Con `GENERA_NOTA_CRED = 1`, la factura sale **sin** descuento y la NC lo lleva, prorrateado entre los
    conceptos de esa factura.
  - Con `GENERA_NOTA_CRED = 0`, la cuota sin factura sigue llevando el descuento dentro de la factura, como hoy.
- **Correcciones en `PROC_PROCESAR_PAGOS_YF_GENNC`**:
  - `TABLA1 = 'CREDITOS'`: en `SEMI_PAGOS_MOSTRADOR` el valor real es `'CUOTAS'`, así que la sucursal de la NC se
    buscaba en la tabla equivocada.
  - El fallback de artículo usaba `:CODIGO` en vez de `:CODIGO1`.
- Fuera de alcance:
  - Rama `PRJ_PARQUES_DE_CHILE` de `GENNC`.
  - Corrección de NC ya emitidas, incluidas las 12 con doble descuento: se analiza en otro change.
  - Diferencias menores entre tepic-prod y DESARROLLO en otros SPs (`CARGOS_ACTUALIZAR_COMPROBANTES`,
    `DAR_INTERES_CUOTA`, `JKMT_MES`, `FORMATO_FECHA*`, `JKMT_TOTAL_IMP_GAST`, `PROC_PROCESAR_PAGOS_YF_GENNDCOM`).

## Capabilities

### New Capabilities
- `imputyfacturacion/nc-descuento-prorrateo-conceptos`: cómo se arma la NC por descuento de Imputación y
  Facturación. Cubre la factura de origen, el reparto proporcional entre conceptos, los impuestos por concepto, el
  redondeo y la combinación factura/NC según `GENERA_NOTA_CRED`.

### Modified Capabilities
- Ninguna con requisitos nuevos.
  - La restauración de `COD_PROPUESTA_CUOTAS` devuelve el comportamiento que ya especifica
    `imputyfacturacion/propuesta-comprobante-generado`, del change
    `ap-imputyfacturacion-propuesta-y-observacion-comprobante`, todavía sin archivar.

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111704-imputyfacturacion/`. Sin cambios de estructura ni de JS: el
  formulario ya carga el descuento por cuota, con impuestos, y llama a `setProcesarPagosYF` con los mismos
  parámetros.
- **Tools MCP de estructura**: ninguna.
- **Base de datos** (scripts en `db-scripts/imputyfacturacion/pendientes/`, destino DESARROLLO):
  - Tabla `SEMI_FILTRO_ART_DET_COMP`: columna nueva `TABLA VARCHAR(32)`.
  - SPs nuevos: `PROC_INSERT_DETCOMP_GASTO`, `PROC_INSERT_DETCOMP_RECA_PLAN`, `PROC_INSERT_DETCOMP_DESC_PLAN`,
    `PROC_INSERT_DETCOMP_DESCU_ORDEN`, `PROC_INSERT_DETCOMP_DESC_XDETFI` y `PRV_INS_DET_NC_DESC_PRORR`.
  - SPs modificados: `PROC_INSERT_DETCOMP`, `PROC_INSERT_DETALLE_COMPROBANTE`, `PROC_ACT_TOTAL_COMPRO_DE_DET`,
    `PROC_PROCESAR_PAGOS_YF_DET_COMP`, `PROC_PROCESAR_PAGOS_YF_NCCUOTA`, `PROC_PROCESAR_PAGOS_YF_GENNC` y
    `PROC_PROCESAR_PAGOS_YF`.
  - Conflicto: `pendientes/encabezado-procesar-pagos-yf.sql` (del change de propuesta) toca el mismo
    procedure. Este change incorpora su encabezado, así que ese script queda reemplazado. Hay que descartarlo y
    cerrar su task 5.5 como resuelta acá.
- **Consumidores** (`JKMT_DONDE_SE_USA` y `RDB$DEPENDENCIES`):
  - `PROC_PROCESAR_PAGOS_YF` -> webservice `setProcesarPagosYF` -> `abm/imputyfacturacion` (riesgo MEDIO:
    cambia la lógica interna, misma firma).
  - `PROC_PROCESAR_PAGOS_YF_DET_COMP`, `PROC_PROCESAR_PAGOS_YF_GENNC` y `PROC_PROCESAR_PAGOS_YF_NCCUOTA` los
    llama solo `PROC_PROCESAR_PAGOS_YF` (o `GENNC` en el caso de `NCCUOTA`). Reciben parámetros de entrada
    nuevos al final, con `DEFAULT`; el único llamador se actualiza en el mismo change. Riesgo ALTO por
    regla, mitigado.
  - `PROC_INSERT_DETALLE_COMPROBANTE` y `PROC_ACT_TOTAL_COMPRO_DE_DET`, riesgo MEDIO: cambia la lógica (redondeo
    de impuestos a 2 decimales; neto e IVA desde `NETO_CALC`/`IVA_CALC`). Los llaman unos 50 SPs de facturación
    (`PROC_CREAR_FACT_*`, `PROC_FACTURAR_*`, `PROC_BAJA_CONTRATOS*`, `PROC_COPIAR_COMPROB*`, `PROC_GEN_FACT_*`,
    entre otros). `PROC_ACT_TOTAL_COMPRO_DE_DET` además se expone como webservice en `abm/FichaVisaciones`,
    `abm/ficha_visaciones`, `abm/FichaDePresupuestoDeCoberturaExt`, `abm/FichaDePresupuestoDeCoberturaInt` y
    `abm/portal_prestadores`. Así funciona hoy en tepic-prod y en Plenitud; en DESARROLLO cambia el resultado de
    esos circuitos.
  - `PROC_INSERT_DETCOMP`, riesgo ALTO: agrega un parámetro de entrada, `TEXTO_DETALLE`. En DESARROLLO lo llama
    `PROC_GEN_FACTURA_CONVENIO_CTACT` con 7 argumentos. Se mitiga declarando `TEXTO_DETALLE` con `DEFAULT NULL`,
    única diferencia respecto de tepic-prod, donde ese SP ya pasa 8. No tiene consumidores vía webservice.
- **Dependencias del formulario**: sin cambios en `dependencias/dependencias.json`.
