# ocultar-mensajes-por-categoria Specification

## Purpose

Permitir que cada base configure qué categorías de mensaje no se muestran en las consultas de mensajes del
cliente (grilla `GRID_MENSAJE_USUARIOS` de Consulta General de Cliente y demás consumidores de
`PROC_GET_MENSAJES_CLIENTES`), por ejemplo las gestiones de prospectos del CRM.

## Requirements

### Requirement: Marca de categoría oculta en CAT_MENSAJE

`CAT_MENSAJE` SHALL tener la columna `OCULTA_EN_MENSAJES_CLIENTE` (`SMALLINT`, valor por defecto 0). El
valor 1 indica que los mensajes de esa categoría no se muestran en las consultas de mensajes del cliente;
0 o NULL indican que se muestran. Las categorías existentes SHALL quedar en 0 al crear la columna.

#### Scenario: Categorías existentes sin marca

- **WHEN** se crea la columna en una base con categorías cargadas
- **THEN** todas las filas de `CAT_MENSAJE` tienen `OCULTA_EN_MENSAJES_CLIENTE` = 0

#### Scenario: Categoría nueva sin informar la marca

- **WHEN** se inserta una categoría en `CAT_MENSAJE` sin informar `OCULTA_EN_MENSAJES_CLIENTE`
- **THEN** la categoría queda con `OCULTA_EN_MENSAJES_CLIENTE` = 0

### Requirement: PROC_GET_MENSAJES_CLIENTES omite las categorías ocultas

`PROC_GET_MENSAJES_CLIENTES(COD_CLIENTE_ENTRA)` SHALL devolver los mensajes de `MENSAJES_CLIENTES` del
cliente excepto aquellos cuya categoría tenga `OCULTA_EN_MENSAJES_CLIENTE` = 1. Los mensajes sin categoría
(`COD_CATEGORIA_MENSAJE` NULL o inexistente en `CAT_MENSAJE`) y los de categorías con la marca en 0 o NULL
SHALL seguir devolviéndose. La firma, las columnas de salida y el orden (`FECHA_HORA` descendente) SHALL
mantenerse sin cambios.

#### Scenario: Mensaje de una categoría marcada

- **WHEN** un cliente tiene un mensaje de la categoría 40 y esa categoría tiene `OCULTA_EN_MENSAJES_CLIENTE` = 1
- **THEN** `PROC_GET_MENSAJES_CLIENTES` no devuelve ese mensaje y la grilla `GRID_MENSAJE_USUARIOS` de
  `abm/consultageneralcliente` no lo muestra

#### Scenario: Base sin categorías marcadas

- **WHEN** ninguna categoría tiene `OCULTA_EN_MENSAJES_CLIENTE` = 1
- **THEN** `PROC_GET_MENSAJES_CLIENTES` devuelve los mismos mensajes, columnas y orden que antes del cambio

#### Scenario: Mensaje sin categoría

- **WHEN** un cliente tiene un mensaje con `COD_CATEGORIA_MENSAJE` NULL
- **THEN** `PROC_GET_MENSAJES_CLIENTES` lo sigue devolviendo, con `CATEGORIA` vacía

#### Scenario: Los datos no se borran

- **WHEN** se marca una categoría con `OCULTA_EN_MENSAJES_CLIENTE` = 1
- **THEN** sus filas siguen en `MENSAJES_CLIENTES` y vuelven a mostrarse si la marca pasa a 0
