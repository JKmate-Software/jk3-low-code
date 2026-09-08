## Purpose

Permite acotar por rango de fechas de emisión los contratos que ve un vendedor (o jefe de equipo)
en la grilla de ventas de `abm/crm_ventas`, además de los filtros de texto y estado ya existentes.

## ADDED Requirements

### Requirement: Filtro de rango de fechas sobre la grilla de contratos del vendedor
El formulario `abm/crm_ventas` (`111741613-crm_ventas`) SHALL exponer dos controles de fecha,
`FILTRO_FECHA_DESDE` y `FILTRO_FECHA_HASTA`, y un botón `APLICARFILTROFECHA`. El filtro SHALL
aplicarse recién al hacer click en `APLICARFILTROFECHA`, no automáticamente al completar las
fechas. Al aplicarse, acota por `FECHA_EMISION` los contratos devueltos por
`PROC_GET_CONTRATOS_VENDEDOR_CRM` (parámetros `FECHA_DESDE`/`FECHA_HASTA`) en
`#contenedor-ventas`. Un rango vacío (ambos controles sin valor) SHALL devolver los mismos
resultados que antes de este change (sin acotar por fecha).

#### Scenario: Completar las fechas no dispara nada por sí solo
- **WHEN** el vendedor completa `FILTRO_FECHA_DESDE` y/o `FILTRO_FECHA_HASTA` sin hacer click en
  `APLICARFILTROFECHA`
- **THEN** `cargarVentas()` no se vuelve a invocar y `#contenedor-ventas` no cambia

#### Scenario: Vendedor aplica un rango de fechas
- **WHEN** el vendedor completa `FILTRO_FECHA_DESDE` y/o `FILTRO_FECHA_HASTA` y hace click en
  `APLICARFILTROFECHA`
- **THEN** `cargarVentas()` invoca `PROC_GET_CONTRATOS_VENDEDOR_CRM` pasando esos valores como
  `FECHA_DESDE`/`FECHA_HASTA`, y `#contenedor-ventas` muestra solo los contratos cuya
  `FECHA_EMISION` cae dentro del rango indicado (inclusive en ambos extremos)

#### Scenario: Rango vacío no filtra nada
- **WHEN** el vendedor hace click en `APLICARFILTROFECHA` con `FILTRO_FECHA_DESDE` y
  `FILTRO_FECHA_HASTA` vacíos (estado inicial del formulario, o luego de limpiarlos)
- **THEN** `PROC_GET_CONTRATOS_VENDEDOR_CRM` no aplica ninguna condición sobre `FECHA_EMISION` y
  devuelve los mismos contratos que antes de este change (sujeto a los demás filtros activos)

#### Scenario: Solo un extremo del rango completo
- **WHEN** el vendedor completa únicamente `FILTRO_FECHA_DESDE` (o únicamente
  `FILTRO_FECHA_HASTA`) y hace click en `APLICARFILTROFECHA`
- **THEN** `PROC_GET_CONTRATOS_VENDEDOR_CRM` acota solo por ese extremo (`FECHA_EMISION >=
  FECHA_DESDE`, o `FECHA_EMISION <= FECHA_HASTA`, respectivamente), sin exigir el otro
