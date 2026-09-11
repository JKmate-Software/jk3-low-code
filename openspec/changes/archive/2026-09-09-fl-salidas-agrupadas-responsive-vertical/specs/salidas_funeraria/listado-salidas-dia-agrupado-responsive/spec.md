## Purpose

Define el orden en que se listan las salidas del día en la pantalla TV `#salidasFunTV` del
formulario `1125813951-salidasFuneraria`, y garantiza que ese listado sea completamente legible
tanto en un monitor horizontal como en uno vertical.

## ADDED Requirements

### Requirement: Orden agrupado por categoría de salida
El resultado de `PROC_GET_SALIDAS_FUN_DIA`, consumido por `sfCargarSalidas`/`sfPintarFilas` en
`eventos/1125813951-FORM_SCRIPTS.js` y pintado en el contenedor `#sfFilas` del control
`CONTROL_FORM_11258207`, SHALL listar primero todas las filas con `TIPO_SALIDA = 'Traslado'` y a
continuación todas las filas con `TIPO_SALIDA = 'Instalacion'`. Dentro de cada grupo, las filas
SHALL mantener el orden ascendente por `HORA_SALIDA` que ya tienen hoy.

#### Scenario: Salidas de ambos tipos programadas para el mismo día
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` se ejecuta para una fecha con salidas de tipo Traslado e
  Instalación mezcladas en distintos horarios
- **THEN** el resultado devuelve primero todas las filas de tipo Traslado ordenadas por
  `HORA_SALIDA` ascendente, y luego todas las filas de tipo Instalación también ordenadas por
  `HORA_SALIDA` ascendente

#### Scenario: Solo un tipo de salida programado
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` se ejecuta para una fecha con salidas de un solo
  `TIPO_SALIDA`
- **THEN** el resultado mantiene el orden ascendente por `HORA_SALIDA` dentro de ese único grupo,
  igual que el comportamiento actual

### Requirement: Layout legible en monitor vertical
El bloque `#salidasFunTV` del control `CONTROL_FORM_11258207` SHALL mostrar completas, sin recortes
ni superposición, las 5 columnas del listado (Hora, Extinto, Vehículo/Empleado, Origen—Destino,
Tipo) tanto en un viewport horizontal (layout TV original) como en un viewport angosto/vertical
(ej. ~1080x1920).

#### Scenario: Visualización en monitor vertical
- **WHEN** `#salidasFunTV` se renderiza en un viewport angosto/vertical (orientación portrait)
- **THEN** las 5 columnas de cada fila (`.sf-hora`, `.sf-extinto`, `.sf-vehiculos`, `.sf-trayecto`,
  `.sf-badge`) y sus encabezados (`.sf-encabezados`) se ven completos, sin que ninguna columna se
  corte o se superponga con otra

#### Scenario: Visualización en monitor horizontal (caso ya soportado)
- **WHEN** `#salidasFunTV` se renderiza en el viewport horizontal/TV original
- **THEN** el listado conserva el mismo layout (`--sf-grid-cols`, paddings y tipografía) que tenía
  antes de este cambio
