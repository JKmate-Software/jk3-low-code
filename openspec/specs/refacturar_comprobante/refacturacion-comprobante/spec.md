# refacturar_comprobante/refacturacion-comprobante Specification

## Purpose

Permite refacturar un comprobante timbrado desde `abm/refacturar_comprobante`: el comprobante original
se cancela y se genera uno nuevo con los datos del receptor corregidos, de forma confirmada,
secuencial y sin posibilidad de refacturar dos veces el mismo comprobante.

## Requirements

### Requirement: Selección de comprobante carga los datos del receptor
Al marcar una fila de `GRILLA_COMPROBANTES`, el evento `GRILLA_COMPROBANTES_SELECCIONFILA` SHALL
seguir estos pasos:

1. Limpiar `#FILTRO`, `#CLIENTE`, `#NRO_DOCUMENTO`, `#CODIGO_POSTAL`, `USO_CFDI33` y
   `REGIMEN_FISCAL_MEX`.
2. Obtener un filtro nuevo con el webservice `PROC_GENERAR_FILTRO`.
3. Llamar a `PROC_INS_SEMI_FIL_DATCOMP` con `FILTRO`, `COD_TALONARIO` y `NRO_COMPROBANTE` de la fila.
4. Volcar en esos controles lo que devuelva.

`#fecha_refacturar` MUST NOT modificarse al seleccionar una fila.

#### Scenario: Selección exitosa
- **WHEN** el usuario marca una fila y `PROC_INS_SEMI_FIL_DATCOMP` devuelve una fila con `RESULTADO = 1`
- **THEN** `#FILTRO` queda con el `CODIGO` de `PROC_GENERAR_FILTRO`
- **AND** `#CLIENTE`, `#NRO_DOCUMENTO` y `#CODIGO_POSTAL` muestran `CLIENTE`, `NRO_DOCUMENTO` y
  `CODIGO_POSTAL`
- **AND** `USO_CFDI33` y `REGIMEN_FISCAL_MEX` quedan seleccionados con `COD_USO_CFDI33`/`USO_CFDI33` y
  `COD_REGIMEN_FISCAL_MEX`/`REGIMEN_FISCAL_MEX`

#### Scenario: El SP rechaza la carga
- **WHEN** `PROC_INS_SEMI_FIL_DATCOMP` devuelve `RESULTADO = 0`
- **THEN** se muestra `BSAlert` con su `MENSAJE`
- **AND** `#FILTRO` y los datos del receptor quedan vacíos

#### Scenario: El SP no devuelve filas
- **WHEN** `PROC_INS_SEMI_FIL_DATCOMP` devuelve un array vacío
- **THEN** se muestra `BSAlert` indicando que no se pudieron obtener los datos del comprobante, sin
  error de JavaScript
- **AND** `#FILTRO` queda vacío

#### Scenario: Falla de red en la selección
- **WHEN** `PROC_GENERAR_FILTRO` o `PROC_INS_SEMI_FIL_DATCOMP` fallan (callback de error)
- **THEN** se muestra `BSAlert` con el error
- **AND** `#FILTRO` queda vacío, de modo que Refacturar no reutilice el filtro de una selección anterior

#### Scenario: Deselección de fila
- **WHEN** el usuario desmarca la fila (`checked` falso)
- **THEN** `#FILTRO` y los datos del receptor se limpian y no se llama a ningún webservice

### Requirement: Validaciones previas a refacturar
`BTNREFACTURAR_CLICK` MUST verificar, antes de llamar a cualquier webservice, que haya un comprobante
seleccionado en `GRILLA_COMPROBANTES`, que `#selMotivoCancelacion` tenga valor, que `#FILTRO` tenga
valor y que `#fecha_refacturar` sea una fecha válida. Ante el primer incumplimiento SHALL mostrar
`BSAlert` con el motivo y detenerse.

#### Scenario: Sin fila seleccionada
- **WHEN** el usuario presiona `btnRefacturar` sin fila seleccionada (incluso antes de filtrar)
- **THEN** se muestra `BSAlert("Debe seleccionar un comprobante.")`, sin error de JavaScript y sin llamadas a webservices

#### Scenario: Sin motivo de cancelación
- **WHEN** hay fila seleccionada pero `#selMotivoCancelacion` está vacío
- **THEN** se muestra `BSAlert` pidiendo el motivo de cancelación y no se llama a ningún webservice

#### Scenario: Datos del receptor sin cargar
- **WHEN** hay fila y motivo pero `#FILTRO` está vacío
- **THEN** se muestra `BSAlert` indicando que no se cargaron los datos del comprobante y no se llama a ningún webservice

### Requirement: Confirmación explícita de la refacturación
Superadas las validaciones, `BTNREFACTURAR_CLICK` SHALL pedir confirmación con `BSConfirm`, indicando
el número del comprobante y la fecha de la nueva factura. Solo al confirmar se inicia la secuencia de
webservices.

#### Scenario: El usuario cancela
- **WHEN** el usuario cancela el `BSConfirm`
- **THEN** no se llama a `PROC_UPD_SEMI_FIL_DATCOMP` ni a `PROC_REFACTURAR_COMP`

### Requirement: Secuencia guardado de receptor y refacturación
Al confirmar, el formulario SHALL llamar primero a `PROC_UPD_SEMI_FIL_DATCOMP` con estos parámetros:

| Parámetro | Valor |
|---|---|
| `FILTRO` | `#FILTRO` |
| `COD_TALONARIO`, `NRO_COMPROBANTE` | los de la fila |
| `CLIENTE` | `#CLIENTE` |
| `NRO_DOCUMENTO` | `#NRO_DOCUMENTO` |
| `COD_USO_CFDI33` | valor de `USO_CFDI33` |
| `COD_REGIMEN_FISCAL_MEX` | valor de `REGIMEN_FISCAL_MEX` |
| `CODIGO_POSTAL` | `#CODIGO_POSTAL` |

Los valores vacíos van como `undefined`.

Solo si esa llamada termina con `RESULTADO = 1` SHALL llamar a `PROC_REFACTURAR_COMP` con estos
parámetros:

| Parámetro | Valor |
|---|---|
| `PCOD_TALONARIO`, `PNRO_COMPROBANTE` | los de la fila |
| `PCOD_USUARIO` | `_cod_usuario` |
| `PFECHA_NUEVA` | `#fecha_refacturar` en `YYYY-MM-DD` |
| `PCOD_CFDI_MOTIVO_CANCEL_CFDI` | `#selMotivoCancelacion` |
| `PMANTENER_ASIENTO_CONTABLE` | 1 si `#chkMantenerAsientoContable` está marcado, 0 si no |
| `PFILTRO_DATOS_COMP` | `#FILTRO` |

El formulario MUST NOT enviar parámetros que el webservice no declara (p. ej. `PFECHA_COMP`).

#### Scenario: Falla el guardado del receptor
- **WHEN** `PROC_UPD_SEMI_FIL_DATCOMP` devuelve `RESULTADO = 0` o su callback de error se ejecuta
- **THEN** se muestra `BSAlert` con el `MENSAJE` o el error
- **AND** `PROC_REFACTURAR_COMP` no se llama

#### Scenario: Mantener asiento contable marcado
- **WHEN** `#chkMantenerAsientoContable` está marcado al refacturar
- **THEN** `PROC_REFACTURAR_COMP` recibe `PMANTENER_ASIENTO_CONTABLE = 1`

#### Scenario: Datos del receptor editados
- **WHEN** el usuario cambia `#CODIGO_POSTAL`, `USO_CFDI33` o `REGIMEN_FISCAL_MEX` antes de refacturar
- **THEN** `PROC_UPD_SEMI_FIL_DATCOMP` recibe esos valores y no el contenido de `#FILTRO` como código postal

### Requirement: Fecha de la nueva factura
`#fecha_refacturar` SHALL representar la fecha de la nueva factura. Al abrir el formulario vale hoy,
el usuario puede editarla y se envía como `PFECHA_NUEVA`. La fecha contable de la nueva factura
(`COMPROBANTES.FECHA_CONTABLE`) sigue siendo la del comprobante original, como hoy en
`PROC_REFACTURAR_COMP`.

#### Scenario: Fecha por defecto
- **WHEN** el usuario abre el formulario y selecciona una fila sin tocar la fecha
- **THEN** `#fecha_refacturar` muestra la fecha de hoy y `PROC_REFACTURAR_COMP` recibe `PFECHA_NUEVA` = hoy

#### Scenario: Fecha editada
- **WHEN** el usuario carga otra fecha en `#fecha_refacturar`
- **THEN** la nueva factura queda con `COMPROBANTES.FECHA` igual a esa fecha

### Requirement: Resultado de la refacturación y recarga
`PROC_REFACTURAR_COMP` MUST devolver `RESULTADO = 1` cuando genera el nuevo comprobante, y
`RESULTADO = 0` con `MENSAJE` cuando lo rechaza (comprobante ya anulado o ya cancelado). Con
`RESULTADO = 1`, el formulario SHALL hacer lo siguiente:

- Mostrar `BSAlert` con `NUEVO_NRO_COMPROBANTE`.
- Volver a ejecutar la búsqueda de `BTNFILTRAR_CLICK` con los filtros vigentes.
- Limpiar la selección, `#FILTRO`, los datos del receptor, `#selMotivoCancelacion` y
  `#chkMantenerAsientoContable` (queda desmarcado).

#### Scenario: Refacturación exitosa
- **WHEN** `PROC_REFACTURAR_COMP` devuelve `RESULTADO = 1`
- **THEN** se muestra "Nuevo comprobante generado: <NUEVO_NRO_COMPROBANTE>"
- **AND** `GRILLA_COMPROBANTES` se recarga y el comprobante refacturado ya no aparece, porque
  `verComprobante` filtra `PESTADO_COMPROBANTE = 0`
- **AND** `#selMotivoCancelacion` queda vacío y `#chkMantenerAsientoContable` desmarcado

#### Scenario: Segundo intento sobre el mismo comprobante
- **WHEN** se llama a `PROC_REFACTURAR_COMP` sobre un comprobante ya refacturado
- **THEN** devuelve `RESULTADO = 0` con `MENSAJE` "ya fue Anulado" o "ya fue Cancelados", y el formulario lo muestra con `BSAlert`

### Requirement: Indicador de carga y mensajes de error
Las operaciones de Filtrar, selección de fila y Refacturar SHALL mostrar `#spinner` mientras corren
y ocultarlo al terminar, tanto en éxito como en error. Todo callback de error de webservice o browser
del formulario MUST avisar al usuario con `BSAlert`; ningún evento del formulario MUST usar `alert()`.

#### Scenario: Falla el filtro
- **WHEN** falla la llamada a `verComprobante` en `BTNFILTRAR_CLICK`
- **THEN** `#spinner` se oculta y se muestra `BSAlert` con el error

#### Scenario: Falla el reporte del comprobante
- **WHEN** falla `PROC_GET_FORMATO_COMPROBANTE` desde el ícono de ver comprobante
- **THEN** se muestra `BSAlert` con el error (y con `MENSAJE_ERROR` si devuelve `RESULTADO = 0`)

### Requirement: Ver comprobante desde la grilla sin HTML frágil
La columna `BTN_VER_COMP` de `GRILLA_COMPROBANTES` SHALL abrir el reporte del comprobante de su fila
(`PROC_GET_FORMATO_COMPROBANTE` + `ReporteJKMT.stimulsoft`) sin interpolar `NRO_COMPROBANTE` dentro
de código JavaScript inline en el HTML de la celda.

#### Scenario: Número con caracteres especiales
- **WHEN** un `NRO_COMPROBANTE` contiene comillas o caracteres HTML
- **THEN** la celda se renderiza sin romper el HTML y el clic abre el reporte de ese comprobante
