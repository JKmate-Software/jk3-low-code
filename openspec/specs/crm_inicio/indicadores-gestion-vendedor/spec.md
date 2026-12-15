# crm_inicio/indicadores-gestion-vendedor Specification

## Purpose

Define qué muestra el panel de indicadores del vendedor en el inicio del CRM (`abm/crm_inicio`),
tanto cuando hay datos reales como cuando no los hay, para que nunca se presenten valores
ficticios como si fueran reales.

## Requirements

### Requirement: El SP de estadísticas no devuelve valores ficticios
`PROC_GET_ESTADISTICAS_CRM` SHALL devolver `NULL` en `COTIZACIONES_X_CERRAR`, `VALOR_COMISION`,
`CALIFICACION`, `VALOR_VENTA`, `PORCENTAJE_PRESUPUESTO`, `RANKING`, `MORA` y `DIAS_SIN_ACTIVIDAD`
mientras no exista un cálculo real para ellos, con `TIPO = 'MES'` y con `TIPO = 'ANIO'`.
`FECHA_ACTUAL` SHALL seguir devolviendo el día actual. La firma del SP (parámetros `COD_USUARIO`,
`TIPO` y columnas de salida) MUST mantenerse igual.

#### Scenario: Consulta del mes actual
- **WHEN** se ejecuta `SELECT * FROM PROC_GET_ESTADISTICAS_CRM(<cod_usuario>, 'MES')`
- **THEN** devuelve una fila con `FECHA_ACTUAL` igual al día actual (formato `JKMT_DIA` + número de
  día) y con los ocho indicadores en `NULL`; no aparece ningún `4` ni `'ORO'`

#### Scenario: Consulta del año
- **WHEN** se ejecuta `SELECT * FROM PROC_GET_ESTADISTICAS_CRM(<cod_usuario>, 'ANIO')`
- **THEN** devuelve una fila con `FECHA_ACTUAL` igual al día actual y con los ocho indicadores en
  `NULL`; no aparece ningún `14`, `4` ni `'ORO'`

### Requirement: Indicador sin dato se muestra con guion
En `abm/crm_inicio`, los labels `lblValorComisiones`, `lblCalificacion`, `lblVentas`,
`lblPresupuesto`, `lblRanking` y `lblMora` SHALL mostrar "—" cuando el indicador correspondiente
llega vacío (`NULL`) desde el webservice `PROC_GET_ESTADISTICAS_CRM`. Los adornos de formato (`$`,
`%`, `#`) MUST NOT mostrarse junto al guion. En `lblValorComisiones` se conserva el rótulo:
"Ventas potenciales: —".

#### Scenario: Apertura del formulario sin datos
- **WHEN** el vendedor abre `abm/crm_inicio` (onLoad llama a `cargarEstadisticas("MES")`) y el SP
  devuelve los indicadores en `NULL`
- **THEN** `lblCalificacion`, `lblVentas`, `lblPresupuesto`, `lblRanking` y `lblMora` muestran "—",
  `lblValorComisiones` muestra "Ventas potenciales: —", y en ningún label aparece `null`, `null%`, `$null`, `#null`, `4` ni `ORO`

#### Scenario: Cambio a vista anual sin datos
- **WHEN** el vendedor cambia el toggle de "Mes actual" a la vista del año
  (`cargarEstadisticas("ANIO")`)
- **THEN** los mismos labels muestran "—" (y "Ventas potenciales: —"), sin `14`, `4` ni `ORO`

### Requirement: Bloques sin dato se ocultan
En `abm/crm_inicio` (HTMLBOX `CONTROL_FORM_1117411295`), los siguientes bloques del panel SHALL
ocultarse cuando su indicador llega vacío (`NULL`) desde `PROC_GET_ESTADISTICAS_CRM`, y SHALL
volver a mostrarse cuando llega con valor:
- `COTIZACIONES_X_CERRAR`: el número `lblNroCotizaciones` y el rótulo "Cotizaciones por cerrar".
  La flecha que lleva a `/abm/crm_cotizaciones` MUST seguir visible.
- `DIAS_SIN_ACTIVIDAD`: el renglón completo "<n> días sin actividad" (`.destacado-dias`).

#### Scenario: Apertura sin datos oculta los dos bloques
- **WHEN** el vendedor abre `abm/crm_inicio` y el SP devuelve `COTIZACIONES_X_CERRAR` y
  `DIAS_SIN_ACTIVIDAD` en `NULL`
- **THEN** no se ven el número de cotizaciones ni el rótulo "Cotizaciones por cerrar", ni el renglón
  "días sin actividad"; la flecha a `/abm/crm_cotizaciones` sigue visible

#### Scenario: El bloque reaparece cuando hay dato
- **WHEN** en una vista (Mes o Año) el indicador llega en `NULL` y, tras cambiar el toggle, en la
  otra vista llega con valor (por ejemplo `DIAS_SIN_ACTIVIDAD = 5`)
- **THEN** el bloque correspondiente vuelve a mostrarse con su valor ("5 días sin actividad")

#### Scenario: Valor cero no oculta el bloque
- **WHEN** `COTIZACIONES_X_CERRAR` llega con `0`
- **THEN** el bloque se muestra con "0" y el rótulo "Cotizaciones por cerrar"

### Requirement: Indicador con dato se muestra formateado
Cuando un indicador llega con valor, el label SHALL mostrarlo con el mismo formato que hoy:
`lblPresupuesto` y `lblMora` con sufijo `%`, `lblRanking` con prefijo `#`, `lblVentas` con prefijo
`$`, `lblValorComisiones` como "Ventas potenciales: $<valor>", y `lblNroCotizaciones`,
`lblCalificacion` y `lblDiasActividad` con el valor tal cual.

#### Scenario: SP devuelve valores reales
- **WHEN** `PROC_GET_ESTADISTICAS_CRM` devuelve, por ejemplo, `PORCENTAJE_PRESUPUESTO = 80`,
  `RANKING = 3`, `VALOR_VENTA = 1500` y `CALIFICACION = 'PLATA'`
- **THEN** `lblPresupuesto` muestra "80%", `lblRanking` muestra "#3", `lblVentas` muestra "$1500" y
  `lblCalificacion` muestra "PLATA"

#### Scenario: Valor cero no se trata como vacío
- **WHEN** un indicador numérico llega con valor `0`
- **THEN** el label muestra el `0` formateado (por ejemplo "0%" o "$0"), no "—"

### Requirement: Sin dato ficticio antes de la respuesta
El HTML inicial del panel en `CONTROL_FORM_1117411295` MUST NOT contener valores ficticios
precargados en los labels de indicadores (en particular, "Ventas potenciales: $4" en
`lblValorComisiones`).

#### Scenario: Webservice lento o con error
- **WHEN** el formulario se renderiza y `PROC_GET_ESTADISTICAS_CRM` todavía no respondió o falla
- **THEN** ningún label del panel muestra un número ni una calificación inventados
