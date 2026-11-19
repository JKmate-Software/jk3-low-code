**Tarea JKmate:** #6396 -- Bienes de uso: grilla de comprobantes de compra (proveedor y garantía) en Artículos
**Ticket JKmate:** #74905 -- Artículos (bienes de uso): Nro Comp Compra no busca facturas y no se guarda

## Why

En `abm/articulos`, el campo "Nro Comp Compra" de un bien de uso no busca facturas ni graba nada. El
cliente (Inmobiliaria de Cortes) necesita ver desde el bien con quién se compró y hasta cuándo tiene
garantía. Además, la compra de un bien suele traer otros comprobantes (flete, instalación,
complementos), a veces por artículo y a veces por concepto. Por último, modificar un bien borra (pone
en NULL) datos que el formulario no envía. Validación:
`docs/explorations/74905-articulos-nro-comp-compra-validacion.md`.

Revisión 2026-10-30 (decisión de Andrés Pelaez): `CONCEPTOS_COMPRAS_BIENES_USO` no se toca, porque
sirve para asociar cosas que se le compran a un bien (p. ej. memorias para una PC). La factura de
compra y la garantía van en el bien; los demás comprobantes que afectaron la compra van en una tabla
nueva.

## What Changes

- **Factura de compra**: el control `nro_comp_compra` (INPUT SEARCH, COD 100012918) abre un buscador
  de facturas de proveedor no anuladas y graba la elegida en `BIENES_USO.COD_COMPROBANTE_PROVEEDOR`,
  tanto en el alta como en la modificación. Se puede vaciar.
- **Garantía**: nueva columna `BIENES_USO.GARANTIA_HASTA` y un control de fecha `garantia_hasta` en
  la pestaña "Información para Amortización".
- **Comprobantes asociados**: nueva tabla `BIENES_USO_COMP_ASOCIADOS` y nueva grilla "Otros
  comprobantes de la compra" (solo en la agrupación `Bienes de uso`). Cada fila es un comprobante de
  proveedor completo o una de sus líneas (`ORDEN` opcional), con un monto (por defecto, el total de la
  línea o del comprobante, editable) y observaciones. Un comprobante o una línea puede asociarse a
  varios bienes con monto parcial, pero no repetirse en el mismo bien, y en un mismo bien no se mezcla
  el comprobante completo con una de sus líneas. La grilla se graba en una sola llamada al guardar el
  artículo.
- **Corrección**: `PROC_GRABAR_BIENES_DE_USO_WEB` deja de poner en NULL, al modificar, las columnas
  que el formulario no maneja (póliza, aseguradora, factura en texto, tabla de amortización, tipo de
  comprobante y regla de distribución). `FORM_ONAFTERUPDATERECORD` pasa a enviar el tipo de
  comprobante y la regla de distribución cuando están elegidos, igual que el alta. Al reabrir un
  bien, los selectores de tipo de comprobante y regla de distribución (nacionales y NIF) muestran lo
  grabado: `PROC_GET_BIEN_USO` suma esas salidas (revisión 2026-11-13, prueba manual 4).

## Capabilities

### New Capabilities

_Ninguna._

### Modified Capabilities

- `articulos/bienes-uso`: se agregan los requisitos de la factura de compra y la garantía del bien,
  de la grilla de comprobantes asociados (carga, buscador, grabado y validaciones) y de conservar las
  columnas no manejadas al modificar un bien.

## Impact

**Formulario**: `JK3-ADA/Forms/1111111731-articulos/` (`abm/articulos`, COD_PROCESO_SISTEMA
1111111731), contenedor `container_info_amortizacion` (100012910). Eventos: `FORM_SCRIPTS`,
`FORM_ONAFTERINSERTRECORD`, `FORM_ONAFTERUPDATERECORD`, `FORM_ONAFTERNEWRECORD` y un evento nuevo de
búsqueda en `nro_comp_compra`.

**Tools MCP para la estructura**: `crear_control` (fecha, SELGRID y botones), `agregar_columna_grilla`
/ `modificar_columna_grilla`, `crear_evento_control`, `crear_browser` +
`agregar_parametro_entrada_browser` + `agregar_columna_salida_browser`,
`crear_webservice_desde_procedure`, `agregar_parametro_webservice`, `compilar_y_previsualizar`.

**Base de datos** (scripts en `db-scripts/articulos/pendientes/`):
- `BIENES_USO`: nueva columna `GARANTIA_HASTA` DATE.
- Nueva tabla `BIENES_USO_COMP_ASOCIADOS`, con generador `GEN_BIENES_USO_COMP_ASOC` y trigger
  `CRE_BIENES_USO_COMP_ASOC`.
- Modificado `PROC_GET_BIEN_USO`: nuevas salidas al final (rollback previo): `GARANTIA_HASTA` y
  (revisión 2026-11-13) código y descripción de tipo de comprobante y regla de distribución,
  nacionales y NIF.
- Modificado `PROC_GRABAR_BIENES_DE_USO_WEB`: nuevo parámetro `GARANTIA_HASTA` al final y COALESCE en
  las columnas no manejadas (rollback previo).
- Nuevo `PROC_LIST_FACT_COMPRA`: facturas (y, opcionalmente, sus líneas) para los dos buscadores.
- Nuevo `PROC_LIST_COMP_ASOC_BIEN_USO`: filas de la grilla de un bien.
- Nuevo `PROC_INS_COMP_ASOC_BIEN_USO`: graba en bloque las filas de un bien (contrato
  `RESULTADO`/`MENSAJE_ERROR`).

**Consumidores de objetos modificados** (`JKMT_DONDE_SE_USA`, a confirmar en la task 1.1):
- `abm/articulos` (riesgo MEDIO): `FORM_ONAFTERINSERTRECORD` y `FORM_ONAFTERUPDATERECORD` usan
  `grabarBienesUsoWeb` → `PROC_GRABAR_BIENES_DE_USO_WEB`, cuya firma suma un parámetro al final (hay
  que agregarlo al webservice). `FORM_SCRIPTS` usa `getArticuloBienDeUso` → `PROC_GET_BIEN_USO`, que
  suma una salida al final.

**Dependencias nuevas a declarar en `dependencias.json`**: webservices `PROC_LIST_COMP_ASOC_BIEN_USO`
y `PROC_INS_COMP_ASOC_BIEN_USO` (linkeados por `crear_webservice_desde_procedure`), y browsers
`BROW_PROC_LIST_FACT_COMPRA` y `BROW_PROC_LIST_FACT_COMPRA_LIN` (linkeados por `crear_browser`).

**Fuera de alcance**: `CONCEPTOS_COMPRAS_BIENES_USO` y `CONCEPTOS_BIENES_FACTURADOS` (no se tocan),
`DET_COMPROBANTES_PROV_ASOC` (circuito entre comprobantes, sin relación), la columna de texto
`BIENES_USO.FACTURA`, garantía por comprobante asociado, sumar los montos al valor de origen o a la
amortización, sugerir automáticamente comprobantes, cargar el vínculo desde el formulario de
comprobantes de proveedor, y vaciar un tipo de comprobante o una regla de distribución ya grabados
(decisión 7 de design.md: el COALESCE los conserva).
