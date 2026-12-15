## Purpose

Muestra, con datos reales traídos por webservice, qué procesos generan más carga de tickets y cuáles
no tienen documentación publicada, para que el equipo priorice qué documentar primero.

## ADDED Requirements

### Requirement: Origen de datos real de la grilla
La grilla principal de la vista "Prioridad por tickets" SHALL obtener sus filas mediante
`WebserviceJKMT.Ejecutar()` contra un webservice nuevo generado desde un stored procedure Firebird
nuevo, sin usar `fetch`/`XMLHttpRequest`/`$.ajax` directos.

#### Scenario: Carga de la grilla al abrir la vista
- **WHEN** el usuario entra a la vista "Prioridad por tickets"
- **THEN** la grilla se puebla con el resultado del webservice asociado al procedure nuevo

### Requirement: Columnas de la grilla de prioridad
La grilla SHALL mostrar exactamente estas columnas, en este orden: número de fila (#), Proceso (id +
nombre, con el módulo en texto muted/small debajo), Tickets 30 d, Consultas de uso, Guía usuario,
Guía técnica, Video, Prioridad. La columna "Reabiertos" SHALL NOT estar presente.

#### Scenario: Fila de la grilla con todos los datos
- **WHEN** el procedure devuelve una fila para un proceso con tickets en los últimos 30 días
- **THEN** la grilla muestra el número de fila, el id y nombre del proceso con el módulo debajo en
  estilo muted/small, y los valores de tickets 30 días, consultas de uso, las 3 columnas de
  documentación y la prioridad, sin ninguna columna "Reabiertos"

### Requirement: Tendencia de tickets 30 días
La columna "Tickets 30 d" SHALL mostrar el valor numérico junto a un ícono de tendencia de
`lucide-react`: flecha roja hacia arriba si el valor aumentó respecto del período anterior, flecha
verde hacia abajo si disminuyó, o el símbolo "=" si quedó igual. El dato de tendencia SHALL venir
calculado desde el procedure, no calculado en el frontend.

#### Scenario: Proceso con aumento de tickets
- **WHEN** el procedure indica que el proceso tuvo más tickets en los últimos 30 días que en el
  período anterior
- **THEN** la celda muestra el valor junto a una flecha roja hacia arriba

#### Scenario: Proceso con disminución de tickets
- **WHEN** el procedure indica que el proceso tuvo menos tickets en los últimos 30 días que en el
  período anterior
- **THEN** la celda muestra el valor junto a una flecha verde hacia abajo

#### Scenario: Proceso sin cambios en tickets
- **WHEN** el procedure indica que el proceso tuvo la misma cantidad de tickets que en el período
  anterior
- **THEN** la celda muestra el valor junto al símbolo "="

### Requirement: Badges de estado de documentación
Las columnas "Guía usuario", "Guía técnica" y "Video" SHALL mostrar un badge con uno de tres estados
según el valor devuelto por el procedure: verde "Publicada", amarillo "Borrador", rojo "Falta".

#### Scenario: Guía de usuario publicada
- **WHEN** el procedure indica que la guía de usuario del proceso está publicada
- **THEN** la columna "Guía usuario" muestra un badge verde con el texto "Publicada"

#### Scenario: Guía técnica en borrador
- **WHEN** el procedure indica que la guía técnica del proceso está en borrador
- **THEN** la columna "Guía técnica" muestra un badge amarillo con el texto "Borrador"

#### Scenario: Video faltante
- **WHEN** el procedure indica que el proceso no tiene video
- **THEN** la columna "Video" muestra un badge rojo con el texto "Falta"

### Requirement: Badge y borde de prioridad
La columna "Prioridad" SHALL mostrar un badge con la misma paleta de colores de prioridad usada en
`misTicketsInterno` (plantilla `portal_de_tickets`), según el valor devuelto por el procedure. Cada
fila de la grilla SHALL tener un borde izquierdo coloreado según esa misma prioridad, igual al
comportamiento ya implementado en `misTicketsInterno`.

#### Scenario: Fila de prioridad alta
- **WHEN** el procedure devuelve prioridad "Alta" para un proceso
- **THEN** la fila muestra el badge de prioridad "Alta" y el borde izquierdo con el color de prioridad
  alta de la paleta de `misTicketsInterno`
