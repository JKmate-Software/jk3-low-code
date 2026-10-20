## Purpose

Define cómo `llamada_cob_paq` decide si existe diferencia entre el total de Artículos y el total de
Coberturas antes de permitir la conversión de PreServicio a Servicio, con el mismo criterio numérico
que `llamada_art` en vez de depender de un valor cacheado en el DOM.

## ADDED Requirements

### Requirement: Validación numérica de diferencia Artículos/Coberturas en el click de conversión
Las funciones `obtenerDiferenciaTotal()`/`tieneDiferenciaEnCero()` de `llamada_cob_paq`
(`eventos/100384995-10038942-CONTROL_FORM_10038942_CLICK.js`) SHALL determinar si existe diferencia
entre Artículos y Coberturas comparando numéricamente el campo `DIFERENCIA_NUM` devuelto por
`PROC_GET_TOTALES_ART_COB_LLAM` contra una tolerancia de `0.01`, en vez de leer el input hidden
`#hidDiferencia`. `PROC_GET_TOTALES_ART_COB_LLAM` SHALL re-ejecutarse (o su vigencia SHALL
garantizarse explícitamente) en el momento de la validación, sin depender de que otro flujo previo
haya refrescado el hidden.

#### Scenario: Sin diferencia dentro de tolerancia
- **WHEN** se dispara el click de conversión y `PROC_GET_TOTALES_ART_COB_LLAM` devuelve
  `DIFERENCIA_NUM` con valor absoluto menor o igual a `0.01`
- **THEN** `tieneDiferenciaEnCero()` concluye que no hay diferencia y permite continuar la conversión
  de PreServicio a Servicio

#### Scenario: Diferencia fuera de tolerancia
- **WHEN** se dispara el click de conversión y `PROC_GET_TOTALES_ART_COB_LLAM` devuelve
  `DIFERENCIA_NUM` con valor absoluto mayor a `0.01`
- **THEN** `tieneDiferenciaEnCero()` concluye que existe diferencia y bloquea la conversión de
  PreServicio a Servicio

#### Scenario: Hidden desactualizado no afecta la validación
- **WHEN** el input hidden `#hidDiferencia` quedó desactualizado porque `cargarTotalesResumenLlamada()`
  no se ejecutó inmediatamente antes del click
- **THEN** la validación sigue siendo correcta porque `obtenerDiferenciaTotal()` re-ejecuta
  `PROC_GET_TOTALES_ART_COB_LLAM` en el momento de la decisión en vez de leer el hidden cacheado

#### Scenario: Mismo criterio que llamada_art
- **WHEN** se comparan los resultados de la validación de `llamada_cob_paq` y de `llamada_art` para
  los mismos totales de Artículos y Coberturas
- **THEN** ambos formularios concluyen lo mismo, porque usan el mismo campo (`DIFERENCIA_NUM`) y la
  misma tolerancia (`0.01`)
