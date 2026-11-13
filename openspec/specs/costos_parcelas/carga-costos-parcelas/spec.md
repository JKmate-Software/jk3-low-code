# costos_parcelas/carga-costos-parcelas Specification

## Purpose

Consulta y carga de costos variables (costo de parcela con fecha desde y obra finalizada) y costos
fijos sobre un rango de parcelas, filtrado por zona parque, manzana, letra y número de ubicación.

## Requirements

### Requirement: Mensaje cuando el rango no tiene costos cargados
Al buscar costos variables o costos fijos, si el rango indicado no devuelve ninguna fila, el sistema
MUST mostrar "Este rango de parcelas aun no tiene costos cargados" y dejar vacía la grilla de la
solapa activa.

#### Scenario: Búsqueda de costos variables sin resultados
- **WHEN** el usuario está en la solapa "Costos variables" (`CONTROL_FORM_1124638`), indica un rango
  sin costos cargados y presiona `btnBuscar` (`BuscarCostosVariables` en `FORM_SCRIPTS`, que llama a
  `PROC_GET_COSTOS_PARCELAS`)
- **THEN** se muestra con `BSAlert` el mensaje "Este rango de parcelas aun no tiene costos cargados"
- **AND** `grillaCostosParcelas` queda vacía

#### Scenario: Búsqueda de costos fijos sin resultados
- **WHEN** el usuario está en la solapa "Costos fijos" (`CONTROL_FORM_1124639`), indica un rango sin
  costos fijos y presiona `btnBuscar` (`BuscarCostosFijos` en `FORM_SCRIPTS`, que llama a
  `PROC_GET_COSTOS_FIJOS_PARCELAS`)
- **THEN** se muestra con `BSAlert` el mensaje "Este rango de parcelas aun no tiene costos cargados"
- **AND** `grillaCostosFijos` queda vacía
- **AND** `grillaCostosParcelas` no se modifica

#### Scenario: Búsqueda con resultados
- **WHEN** el rango indicado tiene costos cargados
- **THEN** la grilla de la solapa activa (`grillaCostosParcelas` o `grillaCostosFijos`) muestra los
  costos y no aparece ningún mensaje

### Requirement: Guardado sobre un rango sin parcelas
Al guardar costos variables o fijos, si zona, manzana, letras y números no encuentran ninguna
parcela, el sistema MUST rechazar el guardado con el mensaje "No hay parcelas en el rango indicado",
no grabar nada y no informar éxito.

#### Scenario: Guardar costos variables en un rango sin parcelas
- **WHEN** el usuario guarda un costo variable (`BTN_GUARDAR_CLICK`) en un rango que no coincide con
  ninguna parcela (por ejemplo, parcelas con `PARCELA.UBICACION_LETRA` / `UBICACION_NUMERO` en NULL)
- **THEN** `PROC_INS_COSTOS_PARCELAS` devuelve `RESULTADO = 0` y
  `MENSAJE_ERROR = 'No hay parcelas en el rango indicado'`, que se muestra con `BSAlert`
- **AND** no se muestra "Costos guardados"
- **AND** no se graba ninguna fila en `COSTOS_PARCELAS`

#### Scenario: Guardar costos fijos en un rango sin parcelas
- **WHEN** el usuario guarda costos fijos (`BTNGUARDARCOSTOSFIJOS_CLICK`) en un rango que no coincide
  con ninguna parcela
- **THEN** `PROC_INS_COSTOS_FIJOS_PARCELAS` devuelve `RESULTADO = 0` y
  `MENSAJE_ERROR = 'No hay parcelas en el rango indicado'`, que se muestra con `BSAlert`
- **AND** no se muestra "Costos fijos guardados"

#### Scenario: Guardar en un rango con parcelas
- **WHEN** el rango coincide con al menos una parcela y pasa las demás validaciones de
  `PROC_INS_COSTOS_PARCELAS` / `PROC_INS_COSTOS_FIJOS_PARCELAS`
- **THEN** los costos se graban en todas las parcelas del rango (`COSTOS_PARCELAS` o los
  `COSTO_FIJO_1..6` de `PARCELA`) y se muestra el mensaje de éxito, como hasta ahora

### Requirement: Respuesta vacía o con error al guardar
Si el guardado no recibe respuesta del servidor o recibe un error, el sistema MUST ocultar el
indicador de carga y mostrar un mensaje en el diálogo estándar de la aplicación, nunca quedar sin
aviso.

#### Scenario: Respuesta sin filas
- **WHEN** `PROC_INS_COSTOS_PARCELAS` o `PROC_INS_COSTOS_FIJOS_PARCELAS` responde al guardado
  (`BTN_GUARDAR_CLICK` / `BTNGUARDARCOSTOSFIJOS_CLICK`) sin ninguna fila de resultado
- **THEN** se oculta `#spinner`
- **AND** se muestra `BSAlert("No se recibió respuesta del servidor")`

#### Scenario: Error del servidor
- **WHEN** la llamada de búsqueda (`BuscarCostosVariables` / `BuscarCostosFijos`) o de guardado
  (`BTN_GUARDAR_CLICK` / `BTNGUARDARCOSTOSFIJOS_CLICK`) falla
- **THEN** se oculta `#spinner`
- **AND** el error se muestra con `BSAlert`, no en un `alert` del navegador
