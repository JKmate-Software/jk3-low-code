# validacion-datos-renovacion Specification

## Purpose

Evitar que una configuración con datos de renovación incompletos haga fallar o deje a medias la
renovación masiva de `abm/actualizacionImporteSolicitudesPlanes`, y mostrarle al usuario cuáles son.

## Requirements

### Requirement: Validación de datos de renovación antes de grabar con renovación
Al hacer click en `btnGrabarRenovacion`, el formulario SHALL ejecutar el webservice
`PROC_LIST_CONFIG_RENOV_INCOMP` con la sesión, el rango `codConfigDesde`/`codConfigHasta` y los mismos
criterios de selección que se le pasan a `PROC_GRABAR_ACTPREMAS_SS` (`checkForzarCambioImp`,
`checkCambiaronImporte`, `checkCambiaronPlan`, `COD_CONTRATO_SS`). Lo hace después de las validaciones
de rango que ya existen y antes de llamar a `PROC_GRABAR_ACTPREMAS_SS`. El procedure MUST devolver
una fila por cada configuración que `PROC_GRABAR_ACTPREMAS_SS` renovaría por configuración y que
tenga `FECHA_ULTIMA_RENOVACION`, `FECHA_PROXIMA_RENOVACION`, `PERIODO_RENOVACION` o
`TIEMPO_PERIODO_CUOTA_RENOV` nulos en `CONFIG_CUOTAS_PERIODICAS`, con un `MOTIVO` que nombre cada
dato faltante. El procedure MUST NOT modificar datos.

#### Scenario: Una configuración del lote sin fecha de última renovación
- **WHEN** la sesión tiene seleccionadas para renovar varias configuraciones y una de ellas (p. ej.
  la 471917) tiene `FECHA_ULTIMA_RENOVACION` nula, y el usuario hace click en `btnGrabarRenovacion`
- **THEN** `PROC_LIST_CONFIG_RENOV_INCOMP` devuelve esa configuración con `MOTIVO` "Sin fecha de
  última renovación", `PROC_GRABAR_ACTPREMAS_SS` no se ejecuta y ninguna configuración del lote se
  renueva

#### Scenario: Configuración sin fecha de próxima renovación o sin período
- **WHEN** una configuración a renovar tiene `FECHA_PROXIMA_RENOVACION`, `PERIODO_RENOVACION` o
  `TIEMPO_PERIODO_CUOTA_RENOV` nulos
- **THEN** aparece en el resultado de `PROC_LIST_CONFIG_RENOV_INCOMP` con el motivo correspondiente
  (varios motivos separados por coma si le falta más de un dato) y la renovación se bloquea igual

#### Scenario: Lote sin datos incompletos
- **WHEN** ninguna configuración a renovar tiene esos datos nulos
- **THEN** `PROC_LIST_CONFIG_RENOV_INCOMP` no devuelve filas y `btnGrabarRenovacion` llama a
  `PROC_GRABAR_ACTPREMAS_SS` con los mismos parámetros y el mismo mensaje final que antes de este
  cambio

#### Scenario: Configuración incompleta que no se va a renovar
- **WHEN** una configuración con datos nulos está en la sesión pero no se renovaría: destildada y sin
  quedar incluida por `checkCambiaronImporte`/`checkCambiaronPlan`, fuera del rango, sin cambio con
  `checkForzarCambioImp` destildado, o con un contrato de tipo de vencimiento distinto de 1 y 4
- **THEN** no aparece en el resultado y no bloquea la renovación

#### Scenario: Renovación por contrato
- **WHEN** `COD_CONTRATO_SS` tiene valor (la renovación se hace por contrato, no por configuración)
- **THEN** `PROC_LIST_CONFIG_RENOV_INCOMP` no devuelve filas y el flujo sigue como hoy

#### Scenario: Error al validar
- **WHEN** la llamada a `PROC_LIST_CONFIG_RENOV_INCOMP` falla o devuelve una fila con `RESULTADO` 0
- **THEN** se informa el error con `BSAlert` y `PROC_GRABAR_ACTPREMAS_SS` no se ejecuta

### Requirement: Listado de configuraciones con datos incompletos
Cuando `PROC_LIST_CONFIG_RENOV_INCOMP` devuelve filas, el formulario SHALL abrir el modal
`modalRenovIncompletas` con la grilla `GRILLA_RENOV_INCOMPLETAS` llena con todas las filas devueltas.
La grilla muestra configuración, contrato, cliente (código y nombre), fecha de última renovación,
fecha de próxima renovación, período, unidad del período y motivo. El modal MUST indicar que no se
renovó ninguna configuración y que hay que corregir las listadas antes de volver a grabar.

#### Scenario: Ver las configuraciones a corregir
- **WHEN** la validación bloquea la renovación
- **THEN** `modalRenovIncompletas` se abre con una fila por configuración devuelta, las fechas nulas
  se ven vacías (no "Invalid date") y el texto aclara que no se renovó nada

#### Scenario: Reintentar después de corregir
- **WHEN** el usuario corrige los datos de las configuraciones listadas y vuelve a hacer click en
  `btnGrabarRenovacion`
- **THEN** la validación no devuelve filas y la renovación se ejecuta
