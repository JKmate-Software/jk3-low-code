# valor-defecto-items-sin-variable Specification

## Purpose

Define cómo debe resolverse el valor mostrado en cada item del checklist de
`100385004-formulario_servicio_sepelios` al cargar el formulario, según el item tenga o no una
variable asociada, para que el valor por defecto configurado en un item no se pierda cuando no
corresponde pisarlo.

## Requirements

### Requirement: Item sin variable asociada respeta su valor por defecto

Cuando un item del checklist (`ITEMS_TEMAS`) no tiene ninguna variable asociada
(`ITEMS_TEMAS.COD_VARIABLE IS NULL`), el sistema SHALL dejar el control con el valor por defecto
pintado al crearlo (`FRAMEFORMGEN_crearFormulario`, a partir de `VALOR_DEFECTO_CHAR`) y NO SHALL
pisarlo con un valor resuelto por `PROC_GET_VALORES_VARIABLE`, sin importar el TIPO del item
(Caracter, Memo, Lógico, Numérico, Entero, Fecha).

#### Scenario: Item Caracter con default y sin variable asociada

- **WHEN** se carga el checklist para un item `TIPO='Caracter'` que tiene `VALOR_DEFECTO_CHAR`
  configurado en `FORMULARIO_TEMAS_ITEMS_TEMAS` y `ITEMS_TEMAS.COD_VARIABLE IS NULL`
- **THEN** el control queda con el valor de `VALOR_DEFECTO_CHAR`, y `PROC_GET_VALORES_VARIABLE` no
  devuelve fila para ese `COD_ITEM_TEMA`

#### Scenario: Item de cualquier otro TIPO sin variable asociada

- **WHEN** se carga el checklist para un item `TIPO IN ('Memo', 'Lógico', 'Numérico', 'Entero',
  'Fecha')` con `ITEMS_TEMAS.COD_VARIABLE IS NULL`
- **THEN** `PROC_GET_VALORES_VARIABLE` no devuelve fila para ese `COD_ITEM_TEMA`, y el control
  conserva el estado con el que lo dejó `FRAMEFORMGEN_crearFormulario`

### Requirement: Item con variable asociada sigue resolviéndose igual que hoy

Cuando un item SÍ tiene una variable asociada (`ITEMS_TEMAS.COD_VARIABLE IS NOT NULL`),
`PROC_GET_VALORES_VARIABLE` SHALL seguir devolviendo una fila para ese item y resolviendo su valor
de la misma forma que hoy: vacío si la variable todavía no tiene un valor guardado en
`VARIABLES_FORMATOS` para el `NUM_SOLICITUD_FORMATO` actual, o el valor guardado si ya lo tiene.

#### Scenario: Item con variable asociada, sin valor guardado todavía

- **WHEN** se carga el checklist para un item con `ITEMS_TEMAS.COD_VARIABLE IS NOT NULL` y no
  existe fila en `VARIABLES_FORMATOS` para esa variable y el `NUM_SOLICITUD_FORMATO` actual
- **THEN** `PROC_GET_VALORES_VARIABLE` devuelve fila para ese item con `VALOR_CHAR = ''` (u
  homólogo vacío según el tipo), y el control queda en blanco — no se muestra el valor por defecto

#### Scenario: Item con variable asociada y valor ya guardado

- **WHEN** se carga el checklist para un item con `ITEMS_TEMAS.COD_VARIABLE IS NOT NULL` y existe
  una fila en `VARIABLES_FORMATOS` con un valor guardado para esa variable y el
  `NUM_SOLICITUD_FORMATO` actual
- **THEN** `PROC_GET_VALORES_VARIABLE` devuelve ese valor guardado, y el control lo muestra

### Requirement: No se altera la carga de respuestas ya guardadas del checklist

El camino que resuelve las respuestas ya guardadas del checklist (`Get_Resp_Form_Ser_Sep` →
`PROC_GET_RESP_FORM_HIST_SERVSEP`, sobre `HIST_FORM_TEMAS_ITEMS_TEMAS`) SHALL seguir funcionando sin
cambios — es independiente de `ITEMS_TEMAS.COD_VARIABLE` y no se ve afectado por este requirement.

#### Scenario: Item ya contestado y guardado, sin variable asociada

- **WHEN** un item sin variable asociada ya tiene una respuesta guardada en
  `HIST_FORM_TEMAS_ITEMS_TEMAS` para el `COD_FORM_HIST_SERV_SEP` actual
- **THEN** `Get_Resp_Form_Ser_Sep` sigue devolviendo esa respuesta y el control la muestra, igual
  que antes de este change
