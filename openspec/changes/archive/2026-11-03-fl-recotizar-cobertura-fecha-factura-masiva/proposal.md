## Why

`abm/facturacion_masiva` factura coberturas por convenio/entidad tomando `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE`
tal cual está guardado, sin recotizar. Si la cobertura tiene moneda extranjera configurada
(`COBERTURA.COD_MONEDA`, del change archivado `fl-pesificar-cobertura-convenio-entidad`), el monto
facturado puede quedar desactualizado respecto a la cotización vigente a la fecha elegida para la
factura (campo `#fecha` del formulario, ya existente y editable). El único procedure que recotiza
montos de cobertura (`PROC_RECOTIZAR_ART_COBERTURA`) existe pero no se invoca desde este flujo, y
además usa `CURRENT_DATE` fijo en vez de recibir una fecha — el mismo defecto existe, sin efecto
observable hoy, en su único consumidor actual (`PROC_CREAR_FACT_DE_COBERTURA`, facturación individual).

## What Changes

- `PROC_RECOTIZAR_ART_COBERTURA` pasa a recibir un parámetro `FECHA DATE` y usarlo en sus dos llamadas
  internas (`DATOS_MONEDA`, `PROC_COTIZAR_MONEDA`) en vez de `CURRENT_DATE`. **BREAKING** (cambia su
  firma; impacto relevado abajo).
- `PROC_CREAR_FACT_DE_COBERTURA` pasa su propio parámetro `FECHA` (ya existente) a
  `PROC_RECOTIZAR_ART_COBERTURA`, en vez de no pasarle ninguno. Verificado que sus dos consumidores
  reales (`abm/facturacion_serv_sepelio`, webservices `crearFacturaCoberturaFormFactSepelio` y
  `crearFacturaCoberturaFormFactSepelioFuturo`) siempre envían `moment().format("YYYY-MM-DD")` (hoy)
  como `FECHA` — sin selector de fecha en ese formulario — por lo que este cambio no altera ningún
  comportamiento observable hoy ahí.
- `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` (sin cambiar su firma) agrega, antes de armar el comprobante, un
  paso que recotiza cada cobertura seleccionada con `PROC_RECOTIZAR_ART_COBERTURA(..., :FECHA)` —
  usando la fecha de factura elegida por el usuario — y refresca el snapshot
  `SEMI_FACT_SERV_SEP_X_ENTIDADES.MONTO_CUBRE` con el valor recotizado antes de que el resto del
  procedure lo use.
- Sin cambios de UI en `abm/facturacion_masiva` (el campo `#fecha` ya existe y ya se envía).

## Capabilities

### New Capabilities
- `facturacion_masiva/recotizacion-cobertura-a-fecha-comprobante`: antes de generar el comprobante
  masivo, recotiza el monto cubierto de cada cobertura seleccionada a la fecha de factura elegida.
- `facturacion_serv_sepelio/recotizacion-cobertura-a-fecha-comprobante`: la facturación individual de
  una cobertura recotiza su monto cubierto usando la fecha del comprobante que se está generando, no
  siempre la fecha del día.

### Modified Capabilities
(ninguna — `PROC_RECOTIZAR_ART_COBERTURA` es un procedure interno compartido sin capability propia; su
cambio de firma es un detalle de implementación de las dos capabilities nuevas de arriba)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/1002011664-facturacion_masiva` (sin cambios de estructura, solo el procedure detrás
    de `generarFacturaSemiXEnt`)
  - `JK3-ADA/Forms/1000110353-facturacion_serv_sepelio` (sin cambios de estructura, solo el procedure
    detrás de `crearFacturaCoberturaFormFactSepelio`/`crearFacturaCoberturaFormFactSepelioFuturo`)
- **Tools MCP**: ninguna (no hay cambios de controles, eventos, webservices, browsers ni reportes —
  las firmas de los webservices existentes no cambian, solo el cuerpo de los procedures que invocan)
- **Cambios de BD**: 3 procedures modificados (`PROC_RECOTIZAR_ART_COBERTURA` cambia de firma,
  `PROC_CREAR_FACT_DE_COBERTURA` y `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` cambian solo lógica interna, sin
  cambios de esquema de tablas)
- **Dependencias nuevas**: ninguna
- **Riesgo por `JKMT_DONDE_SE_USA`** (criterio en `.claude/skills/_shared/donde-se-usa.md`):
  - `PROC_RECOTIZAR_ART_COBERTURA`: búsqueda por texto no encontró consumidores (falso negativo
    esperado — es una llamada SP-a-SP dentro del cuerpo de `PROC_CREAR_FACT_DE_COBERTURA`, no
    detectable por `CONTAINING` sobre JS de eventos/webservices). Confirmado por `get_dependencies`
    que su único consumidor real es `PROC_CREAR_FACT_DE_COBERTURA`. Riesgo **ALTO** (agrega parámetro
    de entrada), mitigado porque se actualiza su único consumidor en el mismo change.
  - `PROC_CREAR_FACT_DE_COBERTURA`: `JKMT_DONDE_SE_USA` encontró 3 webservices desde
    `abm/facturacion_serv_sepelio`: `crearFacturaCoberturaFormFactSepelio` y
    `crearFacturaCoberturaFormFactSepelioFuturo` (consumidores reales, firma sin cambios, riesgo
    **MEDIO** — solo cambia lógica interna) y `crearFacturaCoberturaFormFactSepelioART` (falso
    positivo: invoca `PROC_CREAR_FACT_DE_COBERTURA_2`, un procedure distinto no afectado por este
    change).
  - `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`: búsqueda por texto no encontró consumidores (mismo patrón de
    falso negativo). Confirmado por `consultar_webservice_por_nombre` que su único consumidor es el
    webservice `generarFacturaSemiXEnt`, usado por `abm/facturacion_masiva` (`BTNGENERAR_CLICK`).
    Firma sin cambios, riesgo **MEDIO**.
