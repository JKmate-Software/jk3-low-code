# orden-modulos-en-manual Specification

## Purpose

Permite al equipo armar manuales asignando y ordenando sus modulos desde el ABM existente
"Manuales", sin depender de cargar `MANUALES_MODULOS` a mano por SQL o por MCP directo.

## Requirements

### Requirement: Grilla de modulos dentro del ABM Manuales
El ABM "Manuales" (proceso `111741575`) SHALL exponer una grilla hija que liste, agregue y
quite vinculos de `MANUALES_MODULOS` para el manual en edicion, seleccionando el modulo
entre los existentes en `MODULOS_DE_MANUALES`.

#### Scenario: Vincular un modulo existente a un manual
- **WHEN** un usuario del equipo edita el manual "Funeraria" (`COD_MANUAL=1`) y agrega el
  modulo "UNICA" (`COD_MODULO=8`) desde la grilla
- **THEN** se crea el registro correspondiente en `MANUALES_MODULOS` con
  `COD_MANUAL=1, COD_MODULO=8`

### Requirement: Orden de modulos editable
La grilla SHALL permitir editar `MANUALES_MODULOS.ORDEN` para cada modulo vinculado a un
manual, y ese orden SHALL ser el que usa "Mis Manuales" para mostrar los modulos del
manual.

#### Scenario: Cambiar el orden de un modulo ya vinculado
- **WHEN** un usuario del equipo cambia el `ORDEN` del modulo "Configuracion Inicial" dentro
  del manual "Funeraria" de 1 a 2
- **THEN** `MANUALES_MODULOS.ORDEN` queda actualizado a 2 para ese par
  `(COD_MANUAL=1, COD_MODULO=12)`

### Requirement: No duplicar el vinculo modulo-manual
La grilla SHALL impedir que exista mas de un registro de `MANUALES_MODULOS` para el mismo par
(`COD_MANUAL`, `COD_MODULO`), respetando su clave primaria compuesta. Esto se cumple hoy por
el binding nativo de la grilla contra la clave primaria (comportamiento tipo upsert): intentar
"agregar" un modulo ya vinculado no crea una fila nueva, sino que actualiza `ORDEN` sobre el
registro existente -- no hay, ni se agrega en este change, un mensaje de error o bloqueo
explicito distinto de ese upsert (ver design.md > "Comportamiento real de 'no duplicar': upsert,
no rechazo con error").

#### Scenario: Intento de vincular un modulo ya vinculado
- **WHEN** un usuario del equipo intenta agregar el modulo "Configuracion Inicial"
  (`COD_MODULO=12`) al manual "Funeraria" (`COD_MANUAL=1`), que ya lo tiene vinculado, con un
  `ORDEN` distinto al actual
- **THEN** `MANUALES_MODULOS` sigue teniendo un unico registro para ese par
  (`COD_MANUAL=1, COD_MODULO=12`) y su `ORDEN` queda actualizado al valor recien ingresado --
  no se crea un segundo registro
