**Ticket JKmate:** #74155 -- FACTURACION EN EMPRESA FLORES PRESENTADO O NO PRES

## Why

Parque del Descanso factura servicios de sepelio a varios convenios/obras sociales y hoy no tiene en
JK3 forma de registrar qué facturas se presentaron a cobrar en cada folio, ni cuáles rechazó la
entidad para volver a presentarlas; con una obra social de mucho volumen el control manual no
alcanza. Escritorio lo resolvía con `PresentacionesFacturas_Altas` y
`PresentacionesFacturas_Modificacion`; se pide el equivalente web (presupuesto de 8 hs aceptado).

## What Changes

- Formulario web nuevo **Presentaciones de Facturas** (`presentaciones_facturas`) que unifica en un
  solo formulario los dos procesos de escritorio, con un selector de modo:
  - **Nueva presentación**: elegir entidad, tipo de comprobante (`Remito Presentación Fac.`),
    talonario y fecha; buscar las facturas pendientes de presentar
    (`PROC_GET_FACTURAS_A_PRESENTAR`), agregar facturas libres (no de sepelio) con un browser,
    seleccionar y guardar. El guardado genera el remito de presentación y su detalle.
  - **Modificar presentación**: elegir una presentación existente de la entidad con un browser,
    cargar sus facturas (`PROC_GET_FACTURAS_PRESENTADAS`) y registrar por factura la fecha, el
    motivo y la observación del rechazo. Las facturas rechazadas vuelven a quedar disponibles para
    una nueva presentación.
- Guardado en ambos modos con el patrón de filtro: `PROC_GENERAR_FILTRO` → una fila por factura en
  la tabla temporal (`PROC_INS_TABLA_TEMP_FILCOMP_ADC` / `PROC_INS_TABLA_TEMP_FILCOAD_CL1`) →
  `PROC_INS_PRESENTACION_FACT` / `PROC_UPD_PRESENTACION_FACT` con ese filtro (definido por
  Sebastian Flores).
- Exportar a Excel la grilla visible de facturas.
- SP nuevo `PROC_GET_ENTIDADES_PRES_FACT` para el combo de entidades (devuelve `COD_CLIENTE`, que
  es la clave que usan el resto de los SPs).

**Fuera de alcance:**
- Reporte de impresión de la presentación (`TQRComprobPresentacionFactura` en escritorio): se
  arranca en un change aparte cuando el formulario esté terminado y probado.
- Grilla de acciones administrativas pendientes por servicio (estaba en escritorio; se descarta).
- Exportación a Excel con la consulta de escritorio (gastos por reintegro, póliza): se exporta solo
  la grilla visible.
- Corrección de `PROC_INS_PRESENTACION_FACT` (numeración del remito, detalle en
  `DET_COMPROBANTES`, facturas libres): la hace Sebastian Flores; es dependencia externa de este
  change.

## Capabilities

### New Capabilities
- `presentaciones_facturas/presentacion-facturas-convenios`: alta de folios de presentación de
  facturas a una entidad y registro de rechazos sobre folios existentes.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario:** nuevo, `JK3-ADA/Forms/<codProceso>-presentaciones_facturas/` (el `codProceso` lo
  asigna `crear_formulario`). Categoría equivalente a la de escritorio: Procesos periódicos /
  Presentaciones.
- **Tools MCP:** `crear_formulario`, `crear_control`, `agregar_columna_grilla`,
  `crear_evento_formulario`/`crear_evento_control`, `crear_browser` + `agregar_columna_salida_browser`
  + `agregar_parametro_entrada_browser`, `linkear_browser_formulario`,
  `crear_webservice_desde_procedure`, `compilar_y_previsualizar`.
- **BD:** sin cambios de esquema. Un SP nuevo: `PROC_GET_ENTIDADES_PRES_FACT`
  (`db-scripts/presentaciones_facturas/pendientes/proc_get_entidades_pres_fact.sql`). No se modifica
  ningún objeto existente desde este change (`PROC_INS_PRESENTACION_FACT` lo corrige Sebastian).
- **Dependencias nuevas a declarar en `dependencias.json`:**
  - Webservices: `PROC_GET_ENTIDADES_PRES_FACT`, `PROC_GET_TIPO_COMP_X_TCUSUMOD`,
    `PROC_GET_TALONARIOS_ACT_X_TC`, `PROC_GET_MOTIVOS_RECHAZOS`, `PROC_GET_FACTURAS_A_PRESENTAR`,
    `PROC_GET_FACTURAS_PRESENTADAS`, `PROC_GENERAR_FILTRO`, `PROC_INS_TABLA_TEMP_FILCOMP_ADC`,
    `PROC_INS_TABLA_TEMP_FILCOAD_CL1`, `PROC_INS_PRESENTACION_FACT`, `PROC_UPD_PRESENTACION_FACT`.
  - Browsers nuevos: `BROW_PRESENTACIONES_FACTURAS`, `BROW_FACTURAS_LIBRES_CLIENTE`.
- **Dependencia externa bloqueante para probar el alta:** corrección de
  `PROC_INS_PRESENTACION_FACT` por Sebastian Flores.
