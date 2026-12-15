## ADDED Requirements

### Requirement: Intervalo de auto-refresh de 1 minuto
El dashboard SHALL volver a consultar `PROC_GET_SALIDAS_FUN_DIA` cada 1 minuto mediante el
auto-refresh periódico de `sfCargarSalidas` en `eventos/1125813951-FORM_SCRIPTS.js`, en vez de cada
5 minutos.

#### Scenario: El dashboard queda abierto varios minutos
- **WHEN** `#salidasFunTV` permanece abierto sin interacción del operador
- **THEN** el auto-refresh dispara una nueva llamada a `PROC_GET_SALIDAS_FUN_DIA` cada 1 minuto
