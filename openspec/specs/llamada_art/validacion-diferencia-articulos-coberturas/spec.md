# llamada_art / validacion-diferencia-articulos-coberturas Specification

## Purpose

Define cómo `llamada_art` decide si existe diferencia entre el total de Artículos y el total de
Coberturas antes de permitir la conversión de PreServicio a Servicio, evitando que un cambio de
formato de moneda rompa la validación en silencio.

## Requirements

### Requirement: Validación numérica de diferencia Artículos/Coberturas en iniciarValidacion()
La función `iniciarValidacion()` de `llamada_art` (`eventos/100384996-FORM_SCRIPTS.js`) SHALL
determinar si existe diferencia entre Artículos y Coberturas comparando numéricamente el campo
`DIFERENCIA_NUM` devuelto por `PROC_GET_TOTALES_ART_COB_LLAM` contra una tolerancia de `0.01`, en
vez de comparar el texto formateado del label `#lblDiferencia`. La consulta a
`PROC_GET_TOTALES_ART_COB_LLAM` SHALL estar vigente (recién ejecutada o garantizada como no
obsoleta) en el momento inmediatamente anterior a la decisión.

#### Scenario: Sin diferencia dentro de tolerancia
- **WHEN** `iniciarValidacion()` se ejecuta y `PROC_GET_TOTALES_ART_COB_LLAM` devuelve
  `DIFERENCIA_NUM` con valor absoluto menor o igual a `0.01`
- **THEN** la validación concluye que no hay diferencia y permite continuar la conversión de
  PreServicio a Servicio

#### Scenario: Diferencia fuera de tolerancia
- **WHEN** `iniciarValidacion()` se ejecuta y `PROC_GET_TOTALES_ART_COB_LLAM` devuelve
  `DIFERENCIA_NUM` con valor absoluto mayor a `0.01`
- **THEN** la validación concluye que existe diferencia y bloquea la conversión de PreServicio a
  Servicio

#### Scenario: Cambio de formato de moneda no afecta la validación
- **WHEN** el formato de presentación del label `#lblDiferencia` cambia (símbolo, separador decimal,
  espacios)
- **THEN** el resultado de `iniciarValidacion()` no se ve afectado, porque la decisión se basa en
  `DIFERENCIA_NUM` y no en el texto del label
