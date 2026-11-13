# Spec Delta

## Purpose

Consulta y carga de costos variables (costo de parcela con fecha desde y obra finalizada) y costos
fijos sobre un rango de parcelas, filtrado por zona parque, manzana, letra y número de ubicación.

## ADDED Requirements

### Requirement: Mensaje cuando el rango no tiene costos cargados
Al buscar costos variables o costos fijos, si el rango indicado no devuelve ninguna fila, el sistema
MUST mostrar "Este rango de parcelas aun no tiene costos cargados" y dejar vacía la grilla de la
solapa activa.

#### Scenario: Búsqueda de costos variables sin resultados
- **WHEN** el usuario está en la solapa "Costos variables", indica un rango sin costos cargados y
  presiona "Buscar"
- **THEN** se muestra el mensaje "Este rango de parcelas aun no tiene costos cargados"
- **AND** la grilla de costos variables queda vacía

#### Scenario: Búsqueda de costos fijos sin resultados
- **WHEN** el usuario está en la solapa "Costos fijos", indica un rango sin costos fijos y presiona
  "Buscar"
- **THEN** se muestra el mensaje "Este rango de parcelas aun no tiene costos cargados"
- **AND** la grilla de costos fijos queda vacía
- **AND** la grilla de costos variables no se modifica

#### Scenario: Búsqueda con resultados
- **WHEN** el rango indicado tiene costos cargados
- **THEN** la grilla de la solapa activa muestra los costos y no aparece ningún mensaje

### Requirement: Guardado sobre un rango sin parcelas
Al guardar costos variables o fijos, si zona, manzana, letras y números no encuentran ninguna
parcela, el sistema MUST rechazar el guardado con el mensaje "No hay parcelas en el rango indicado",
no grabar nada y no informar éxito.

#### Scenario: Guardar costos variables en un rango sin parcelas
- **WHEN** el usuario guarda un costo variable en un rango que no coincide con ninguna parcela (por
  ejemplo, parcelas sin letra ni número de ubicación cargados)
- **THEN** se muestra "No hay parcelas en el rango indicado"
- **AND** no se muestra "Costos guardados"
- **AND** no se graba ningún costo

#### Scenario: Guardar costos fijos en un rango sin parcelas
- **WHEN** el usuario guarda costos fijos en un rango que no coincide con ninguna parcela
- **THEN** se muestra "No hay parcelas en el rango indicado"
- **AND** no se muestra "Costos fijos guardados"

#### Scenario: Guardar en un rango con parcelas
- **WHEN** el rango coincide con al menos una parcela y pasa las demás validaciones
- **THEN** los costos se graban en todas las parcelas del rango y se muestra el mensaje de éxito,
  como hasta ahora

### Requirement: Respuesta vacía o con error al guardar
Si el guardado no recibe respuesta del servidor o recibe un error, el sistema MUST ocultar el
indicador de carga y mostrar un mensaje en el diálogo estándar de la aplicación, nunca quedar sin
aviso.

#### Scenario: Respuesta sin filas
- **WHEN** el servidor responde al guardado sin ninguna fila de resultado
- **THEN** se oculta el indicador de carga
- **AND** se muestra un mensaje de error en el diálogo estándar

#### Scenario: Error del servidor
- **WHEN** la llamada de búsqueda o de guardado falla
- **THEN** se oculta el indicador de carga
- **AND** el error se muestra en el diálogo estándar de la aplicación, no en un `alert` del
  navegador
