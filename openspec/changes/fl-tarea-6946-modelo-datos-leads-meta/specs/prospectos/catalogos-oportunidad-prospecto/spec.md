# Spec Delta

## Purpose

Define los catalogos de fuente de lead, estado de oportunidad, etapa de oportunidad y oportunidad comercial que referencia `PROSPECTOS`, para que esas columnas dejen de ser enteros sueltos y queden validadas por clave foranea.

## ADDED Requirements

### Requirement: Catalogos de oportunidad
El sistema SHALL contar con las tablas `FUENTES_LEAD`, `ESTADOS_OPORTUNIDAD`, `ETAPAS_OPORTUNIDAD` y `OPORTUNIDADES_COMERCIALES`, cada una con clave numerica propia asignada por generador y una descripcion unica.

#### Scenario: Alta sin informar la clave
- **WHEN** se inserta una fila en `ESTADOS_OPORTUNIDAD` sin `COD_ESTADO_OPORTUNIDAD`
- **THEN** el trigger asigna la clave con `GEN_ESTADOS_OPORTUNIDAD`

#### Scenario: Descripcion repetida
- **WHEN** se inserta una segunda fila de `FUENTES_LEAD` con la misma `DESCRIPCION`
- **THEN** la base rechaza el alta por la restriccion unica

### Requirement: Valores iniciales de los catalogos
El sistema SHALL dejar cargados `FACEBOOK` e `INSTAGRAM` en `FUENTES_LEAD`, `NUEVA`, `EN SEGUIMIENTO`, `GANADA` y `PERDIDA` en `ESTADOS_OPORTUNIDAD`, y `NUEVO LEAD`, `CONTACTADO`, `COTIZADO` y `CIERRE` en `ETAPAS_OPORTUNIDAD`.

#### Scenario: Catalogos sembrados
- **WHEN** se consultan los tres catalogos despues de aplicar el change
- **THEN** cada uno contiene exactamente los valores indicados y `OPORTUNIDADES_COMERCIALES` esta vacia

### Requirement: Columna de etapa con nombre correcto
La columna de etapa de `PROSPECTOS` SHALL llamarse `COD_ETAPA_OPORTUNIDAD`, conservando sus datos.

#### Scenario: Renombre
- **WHEN** se consulta `RDB$RELATION_FIELDS` para `PROSPECTOS`
- **THEN** existe `COD_ETAPA_OPORTUNIDAD` y no existe `COD_ESTAPA_OPORTUNIDAD`

### Requirement: Clave foranea de las columnas de oportunidad
`PROSPECTOS.COD_FUENTE_LEAD`, `COD_OPORTUNIDAD_COMERCIAL`, `COD_ESTADO_OPORTUNIDAD` y `COD_ETAPA_OPORTUNIDAD` SHALL tener FK contra su catalogo, y seguir aceptando `NULL`.

#### Scenario: Valor inexistente
- **WHEN** se actualiza `PROSPECTOS.COD_ESTADO_OPORTUNIDAD` con un codigo que no esta en `ESTADOS_OPORTUNIDAD`
- **THEN** la base rechaza el cambio por la FK

#### Scenario: Prospecto sin oportunidad
- **WHEN** se inserta un prospecto sin ninguna de las cuatro columnas
- **THEN** el alta se acepta como hoy
