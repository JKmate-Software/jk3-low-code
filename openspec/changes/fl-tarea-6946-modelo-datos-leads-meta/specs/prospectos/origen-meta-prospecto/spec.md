# Spec Delta

## Purpose

Guarda el origen Meta de un prospecto (fuente, campania y formulario) y las preguntas y respuestas que el lead completo, para poder saber de que anuncio vino y que contesto.

## ADDED Requirements

### Requirement: Datos de origen del lead
El sistema SHALL guardar en `PROSPECTOS_META` una fila por lead de Meta, con el prospecto (`COD_PROSPECTO`), la fuente (`COD_FUENTE_LEAD`), `CAMPANIA_ID`, `NOMBRE_CAMPANIA` y `FORM_ID`.

#### Scenario: Lead de Instagram
- **WHEN** se inserta en `PROSPECTOS_META` un lead con `COD_FUENTE_LEAD` de INSTAGRAM, `CAMPANIA_ID`, `NOMBRE_CAMPANIA` y `FORM_ID`
- **THEN** la fila queda ligada a su prospecto por `FK_PROSPECTOS_META_PROSPECTO`

#### Scenario: Prospecto inexistente
- **WHEN** se inserta una fila con un `COD_PROSPECTO` que no existe
- **THEN** la base rechaza el alta por la FK

### Requirement: Varios leads por prospecto
El sistema SHALL permitir mas de una fila en `PROSPECTOS_META` para el mismo prospecto, una por cada lead de Meta que genere.

#### Scenario: Mismo prospecto, dos formularios
- **WHEN** el mismo `COD_PROSPECTO` se inserta dos veces con distinto `FORM_ID`
- **THEN** ambas filas se guardan

### Requirement: Preguntas y respuestas del formulario
El sistema SHALL guardar en `PROSPECTOS_META_RESPUESTAS` cada par pregunta/respuesta del lead, ligado a su fila de `PROSPECTOS_META`, con un orden de aparicion.

#### Scenario: Lead con tres respuestas
- **WHEN** se insertan tres filas en `PROSPECTOS_META_RESPUESTAS` para el mismo `COD_PROSPECTO_META`
- **THEN** una consulta ordenada por `ORDEN` devuelve los tres pares en el orden cargado

#### Scenario: Baja del lead
- **WHEN** se borra una fila de `PROSPECTOS_META`
- **THEN** se borran en cascada sus filas de `PROSPECTOS_META_RESPUESTAS`

### Requirement: Fuente del prospecto
La fuente SHALL guardarse en `PROSPECTOS_META.COD_FUENTE_LEAD` para cada lead, y MAY repetirse en `PROSPECTOS.COD_FUENTE_LEAD` como fuente principal del prospecto.

#### Scenario: Fuente por lead
- **WHEN** un prospecto tiene un lead de FACEBOOK y otro de INSTAGRAM
- **THEN** cada fila de `PROSPECTOS_META` conserva su propia fuente
