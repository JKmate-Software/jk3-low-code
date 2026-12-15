# feedback-operaciones-largas Specification

## Purpose

Dar feedback visible y evitar disparos duplicados en las dos salidas largas de `ConsultaCaja`
(`1111210224`): el botón `btn_exportar` (Exportar a Excel) y el botón `CONTROL_FORM_111121586`
(Reporte), cuyas llamadas a `PROC_GET_CONSULTACAJA_JK3` y al servicio `stimulsoft` son sincrónicas y
bloquean la interfaz.

## Requirements

### Requirement: Spinner visible durante Exportar
El handler `BTN_EXPORTAR_CLICK` de `btn_exportar` SHALL mostrar el spinner global `.spinner2` antes
de invocar `WebserviceJKMT.Ejecutar("PROC_GET_CONSULTACAJA_JK3", ...)` y SHALL ocultarlo una vez
finalizada la generación del archivo `.xlsx`, tanto si la llamada termina bien como si falla.

#### Scenario: Exportación con datos
- **WHEN** hay un usuario seleccionado en `Cb_Usuario` y una caja seleccionada en `GRILLACAJAS`, y el
  usuario presiona `btn_exportar`
- **THEN** el spinner `.spinner2` queda visible desde antes de la llamada a
  `PROC_GET_CONSULTACAJA_JK3` y se oculta recién después de que `XLSX.writeFile` disparó la descarga

#### Scenario: Error del webservice durante la exportación
- **WHEN** `WebserviceJKMT.Ejecutar("PROC_GET_CONSULTACAJA_JK3", ...)` invoca su callback de error
- **THEN** el spinner `.spinner2` se oculta y el error se informa al usuario, sin quedar el
  formulario tapado por el spinner

### Requirement: Spinner visible durante Reporte en todas las ramas
El handler de click de `CONTROL_FORM_111121586` y la función `MostrarReporte` SHALL mantener visible
el spinner `.spinner2` durante toda la generación del reporte `CR_ConsultaCaja_JK3`, incluida la rama
en que `existePrecompilador("PRJ_PLENITUD")` es verdadero y la salida se resuelve por
`ReporteJKMT.stimulsoft`.

#### Scenario: Reporte en instalación con PRJ_PLENITUD
- **WHEN** `existePrecompilador("PRJ_PLENITUD")` es verdadero y el usuario presiona
  `CONTROL_FORM_111121586` con usuario y caja seleccionados
- **THEN** el spinner `.spinner2` se muestra antes de invocar `ReporteJKMT.stimulsoft` y se oculta al
  terminar esa invocación

#### Scenario: Reporte en instalación sin PRJ_PLENITUD
- **WHEN** `existePrecompilador("PRJ_PLENITUD")` es falso y el usuario presiona
  `CONTROL_FORM_111121586` con usuario y caja seleccionados
- **THEN** el spinner `.spinner2` se muestra antes de la llamada
  `WebapiJKMT.llamada({ controlador: "stimulsoft", metodo: "getreportpdf" })` y se oculta tanto en el
  callback `completado` como en el callback `error`

### Requirement: Bloqueo de ambos botones mientras una salida está en curso
Al presionar `btn_exportar` o `CONTROL_FORM_111121586`, el sistema SHALL deshabilitar **ambos**
botones hasta que la operación en curso termine, de modo que un segundo click no vuelva a disparar
`PROC_GET_CONSULTACAJA_JK3` ni la generación de `CR_ConsultaCaja_JK3` sobre la misma selección.

#### Scenario: Doble click sobre Exportar
- **WHEN** el usuario presiona `btn_exportar` y vuelve a presionarlo mientras la exportación sigue en
  curso
- **THEN** el segundo click no produce ninguna llamada adicional a `PROC_GET_CONSULTACAJA_JK3` ni un
  segundo archivo `.xlsx`

#### Scenario: Click en Reporte mientras corre Exportar
- **WHEN** el usuario presiona `btn_exportar` y, mientras la exportación sigue en curso, presiona
  `CONTROL_FORM_111121586`
- **THEN** el click sobre `CONTROL_FORM_111121586` no dispara la generación del reporte

#### Scenario: Rehabilitación al terminar
- **WHEN** la operación disparada por `btn_exportar` o por `CONTROL_FORM_111121586` termina — con
  éxito o con error
- **THEN** ambos botones vuelven a quedar habilitados y clickeables

### Requirement: Validaciones fallidas no dejan la pantalla bloqueada
Cuando una salida se corta por validación —`BSAlert("Favor Seleccionar un Usuario")` o
`BSAlert("Favor Seleccionar una caja")` en `btn_exportar` y en `Previsualizar_ConsultaCaja`— el
sistema SHALL ocultar el spinner `.spinner2` y rehabilitar ambos botones antes de devolver el control
al usuario.

#### Scenario: Reporte sin usuario seleccionado
- **WHEN** el usuario presiona `CONTROL_FORM_111121586` sin valor en `Cb_Usuario`
- **THEN** se muestra `BSAlert("Favor Seleccionar un Usuario")`, el spinner `.spinner2` no queda
  visible y ambos botones quedan habilitados

#### Scenario: Exportar sin caja seleccionada en la grilla
- **WHEN** el usuario presiona `btn_exportar` con `Cb_Usuario` cargado pero sin ninguna fila
  seleccionada en `GRILLACAJAS`
- **THEN** se muestra `BSAlert("Favor Seleccionar una caja")`, el spinner `.spinner2` no queda visible
  y ambos botones quedan habilitados

### Requirement: El spinner y el bloqueo se pintan antes de la llamada bloqueante
Dado que tanto `WebserviceJKMT.Ejecutar(..., false)` como `WebapiJKMT.llamada({ asincrono: false })`
bloquean el hilo de UI, el sistema SHALL garantizar que el spinner `.spinner2` y el estado
deshabilitado de los botones sean efectivamente visibles antes de que arranque la llamada
sincrónica.

#### Scenario: Consulta pesada que tarda varios segundos
- **WHEN** el usuario presiona `btn_exportar` sobre una caja con muchos movimientos y
  `PROC_GET_CONSULTACAJA_JK3` tarda varios segundos
- **THEN** durante toda esa espera el usuario ve el spinner `.spinner2` y los botones `btn_exportar` y
  `CONTROL_FORM_111121586` en estado deshabilitado, no la pantalla sin cambios
