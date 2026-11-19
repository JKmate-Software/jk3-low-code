**Tarea JKmate:** #6381 -- Desarrollar informe de egresos con motivo y selecciones guardadas de grilla (Plenitud)
**Ticket JKmate:** #74814 -- Ajuste reporte de compras

## Why

Plenitud concilia Compras contra Contabilidad emparejando a mano, en el Excel del Informe Control Contable
Módulo, cada pago con la factura que cancela. El cliente pidió llenar `NRO_COMPROBANTE_ASOCIADO` en los pagos,
pero esa columna ya indica la reversión de un pago, y un pago puede cancelar varias facturas o venir neto de una
NC (validación en `docs/explorations/74814-informe_control_contable-comprobante_asociado_pagos-validacion.md`).
Se acordó con Carolina Rincón otra salida: un listado de los egresos del período con el motivo de cada uno. No
tiene que cuadrar con el Informe Control Contable Módulo.

## What Changes

- Formulario nuevo `abm/informe_egresos_motivo` ("Informe de Egresos con Motivo"). Filtra por Desde/Hasta,
  Empresa y los tipos de comprobante marcados en una grilla. Lista los egresos (`MOVIMIENTOS_FONDOS`) con su
  motivo y los exporta a Excel.
- Motivo de cada egreso, en este orden:
  1. Cuotas aplicadas en `CUOTAS_PROVEEDORES`: una fila por factura cancelada, con el monto aplicado.
  2. Proveedor o cliente en el movimiento (anticipo a proveedor, devolución a cliente).
  3. Tercero de las líneas al DEBE de `DET_MOVIMIENTOS_FONDOS`.
  4. Si no hay nada de lo anterior, solo el concepto.
- Las retenciones de cada factura (Fuente, ICA, IVA) se muestran como columnas, en la fila del primer pago que
  la cancela, no como egresos. En Plenitud la retención es un movimiento propio, vinculado solo a la factura.
- Quedan fuera las reversiones (categoría "Reversión de fondos") y los movimientos revertidos.
- Selecciones guardadas con nombre de la grilla de tipos de comprobante:
  - Se cargan desde un desplegable. "Guardar" pisa la selección cargada y "Guardar como" crea una nueva.
  - Son compartidas: las ve cualquier usuario y queda registrado quién las creó y quién las modificó por última
    vez.
  - No se pueden eliminar. Sin selección cargada, la grilla arranca sin nada marcado.
  - La selección marcada en pantalla se puede usar para un listado sin guardarla.
- Tablas nuevas `GRILLA_SELECCIONES` / `DET_GRILLA_SELECCIONES`, genéricas por formulario y control de grilla,
  para poder llevarlas después a una pieza de plataforma.

## Capabilities

### New Capabilities
- `informe_egresos_motivo/informe-egresos-motivo`: listado de egresos de un período con su motivo (factura
  cancelada, anticipo, cliente, tercero o concepto), retenciones de la factura en su primer pago, exclusión de
  reversiones y exportación a Excel.
- `informe_egresos_motivo/selecciones-guardadas-grilla`: guardar, cargar y modificar con nombre la selección de
  la grilla de tipos de comprobante, compartida entre usuarios, con registro del creador.

### Modified Capabilities
- Ninguna.

## Impact

- **Formulario afectado**: nuevo, `JK3-ADA/Forms/<codProceso>-informe_egresos_motivo/`. Lo crea el
  desarrollador desde el IDE JK3 o con `crear_formulario`: categoría 415, plantilla 1, módulo Contabilidad, como
  el Informe Control Contable Módulo (111741549). No se toca ningún formulario existente.
- **Tools MCP para el cambio estructural**: `crear_control`, `agregar_columna_grilla`,
  `crear_webservice_desde_procedure`, `linkear_webservice_formulario`, `crear_evento_formulario`,
  `crear_evento_control` y `compilar_y_previsualizar`.
- **Cambios de BD** (scripts en `db-scripts/informe_egresos_motivo/pendientes/`, ninguno modifica objetos
  existentes):
  - Tablas `GRILLA_SELECCIONES` y `DET_GRILLA_SELECCIONES`, con el generador `GEN_GRILLA_SELECCIONES`.
  - SPs nuevos:
    - `PRV_SET_DET_GRILLA_SELECCION`
    - `PROC_INS_GRILLA_SELECCION`
    - `PROC_MOD_GRILLA_SELECCION`
    - `PROC_LIST_GRILLA_SELECCIONES`
    - `PROC_LIST_TIPOS_COMP_EGRESOS`
    - `PROC_LIST_EGRESOS_MOTIVO`
  - Se reutiliza sin cambios `PROC_LLENAR_TABLA_TEMP_FILTRO` → `TABLA_TEMPORAL_FILTRO`.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**:
  - Webservices nuevos: `PROC_INS_GRILLA_SELECCION`, `PROC_MOD_GRILLA_SELECCION`,
    `PROC_LIST_TIPOS_COMP_EGRESOS` y `PROC_LIST_EGRESOS_MOTIVO`.
  - Webservice existente: `PROC_LLENAR_TABLA_TEMP_FILTRO` (111121135).
  - `PROC_LIST_GRILLA_SELECCIONES` y `PROC_GET_EMPRESAS` se usan como `DATASET` de SELECT AJAX, no como
    webservice.
- **Impacto sobre objetos existentes**: ninguno. No se modifica ningún SP, webservice, browser ni reporte, así
  que no aplica `JKMT_DONDE_SE_USA`. `PROC_LIST_CONTROL_MOV_CONTABLE` y el Informe Control Contable Módulo
  quedan fuera de alcance.
- **Despliegue**: el desarrollo y las pruebas se hacen en DESARROLLO. Los criterios de aceptación de la tarea
  usan datos de Plenitud (tipos 128, 130 y 10368, pago P-0101-00006819), así que se verifican después del pase.
