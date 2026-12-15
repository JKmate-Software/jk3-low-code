# visualizacion-documentos-cliente Specification

## Purpose

Define cómo debe renderizarse la grilla `GRDDOCUMENTOS` de la solapa "Documentos" en
`abm/ConsultaMostradorServiciosSociales`, para que las filas de documentos escaneados del cliente
siempre muestren su valor real, sin importar la configuración de precompiladores de la instancia.

## Requirements

### Requirement: Renderizado de celdas de la grilla de documentos

El evento `GRDDOCUMENTOS_ONPINTARCELDA` del control `grddocumentos`
(`COD_PROCESO_SISTEMA_CONTROL 10079317`) SHALL devolver siempre un valor definido para cada celda que
pinta, tanto si el precompilador `PRJ_ODONTOS` está activo en la instancia como si no lo está.

#### Scenario: PRJ_ODONTOS no está activo

- **WHEN** la grilla `grddocumentos` pinta una celda de cualquier columna (`RUTA`, `DESCRIPCION`,
  `ACCION`) para una fila cargada desde el webservice `escaneosClientes`, y el precompilador
  `PRJ_ODONTOS` no está activo en la instancia
- **THEN** el evento `GRDDOCUMENTOS_ONPINTARCELDA` devuelve el valor original de la celda (`valor`)
  sin transformarlo, en vez de `undefined`

#### Scenario: PRJ_ODONTOS está activo y la columna es ACCION

- **WHEN** la grilla `grddocumentos` pinta una celda de la columna `ACCION` y el precompilador
  `PRJ_ODONTOS` está activo en la instancia
- **THEN** el evento `GRDDOCUMENTOS_ONPINTARCELDA` conserva el comportamiento ya existente: si
  `valor` tiene contenido, devuelve el link `<a>` con `onclick="verarchivo(...)"` generado a partir
  de `valor`

#### Scenario: PRJ_ODONTOS está activo y la columna no es ACCION

- **WHEN** la grilla `grddocumentos` pinta una celda de una columna distinta de `ACCION` (`RUTA` o
  `DESCRIPCION`) y el precompilador `PRJ_ODONTOS` está activo en la instancia
- **THEN** el evento `GRDDOCUMENTOS_ONPINTARCELDA` devuelve el valor original de la celda (`valor`)
  sin transformarlo
