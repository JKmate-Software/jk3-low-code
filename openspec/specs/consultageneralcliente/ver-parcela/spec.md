# ver-parcela Specification

## Purpose

Permite, desde la grilla Propuesta/Parcelas del formulario `abm/consultageneralcliente`, abrir la
ficha de la parcela asociada a la propuesta seleccionada sin salir del formulario.

## Requirements

### Requirement: Botón Ver Parcela siempre visible
En la grilla `GRILLAHOJA2` del panel "Propuesta, Parcelas", el control `BotonVerParcela` SHALL
permanecer siempre visible, sin importar si la fila seleccionada tiene o no `COD_PARCELA` asignado.
La validación de si existe parcela asociada se hace al momento del click (ver requirement
siguiente), no ocultando el botón.

> Nota de implementación: el ID originalmente previsto (`BotonVerDetalleParcela`) estaba ocupado por
> un control homónimo inactivo ya existente en el formulario; se usó `BotonVerParcela` en su lugar.

#### Scenario: Fila con parcela asociada
- **WHEN** el usuario selecciona en `GRILLAHOJA2` una fila cuyo campo `COD_PARCELA` no es nulo
- **THEN** el control `BotonVerParcela` permanece visible

#### Scenario: Fila sin parcela asociada
- **WHEN** el usuario selecciona en `GRILLAHOJA2` una fila cuyo campo `COD_PARCELA` es nulo
- **THEN** el control `BotonVerParcela` permanece visible igualmente

### Requirement: Click en Ver Parcela valida selección y parcela asociada antes de abrir el modal
Al hacer clic en `BotonVerParcela`, el sistema SHALL validar, en orden: (1) que haya una fila
seleccionada en `GRILLAHOJA2`, y (2) que esa fila tenga `COD_PARCELA` no nulo. Si ambas validaciones
pasan, SHALL mostrar el control modal `MODAL_INFO_PARCELA` con un iframe cuyo `src` apunta a
`/abm/infoparcelas`, pasando el `COD_PARCELA` de esa fila como parámetro de querystring `COD_PARCELA`
(reseteando antes el `src` del iframe a `about:blank`, para evitar mostrar el contenido de una
parcela previamente consultada). Si NO hay ninguna fila seleccionada, el sistema SHALL mostrar un
`BSAlert` distinto informando al usuario que debe seleccionar una fila primero, y SHALL NOT abrir el
modal. Si hay una fila seleccionada pero `COD_PARCELA` es nulo, el sistema SHALL mostrar el `BSAlert`
ya existente informando que esa propuesta no tiene parcela asociada, y SHALL NOT abrir el modal.

> Nota de implementación: el sistema SHALL obtener el `COD_PARCELA` de la fila vía
> `FuncionesGrillas.obtenerFila('GRILLAHOJA2', indexSeleccionado)`, no directo del retorno de
> `FuncionesGrillas.seleccionado('GRILLAHOJA2')` -- esta grilla no tiene columna `CLAVE_PRIMARIA`,
> por lo que `seleccionado()` devuelve el índice de fila, no `COD_PARCELA`.

#### Scenario: Click en Ver Parcela con fila seleccionada que tiene parcela asociada
- **WHEN** el usuario hace clic en `BotonVerParcela` habiendo una fila seleccionada en
  `GRILLAHOJA2` con `COD_PARCELA` = `<código>`
- **THEN** el iframe dentro del modal `MODAL_INFO_PARCELA` carga
  `/abm/infoparcelas?COD_PARCELA=<código>` y el modal se muestra

#### Scenario: Click en Ver Parcela con fila seleccionada sin parcela asociada
- **WHEN** el usuario hace clic en `BotonVerParcela` habiendo una fila seleccionada en
  `GRILLAHOJA2` con `COD_PARCELA` nulo
- **THEN** el sistema muestra un `BSAlert` informando que esa propuesta no tiene parcela asociada, y
  el modal `MODAL_INFO_PARCELA` NO se muestra

#### Scenario: Click en Ver Parcela sin ninguna fila seleccionada
- **WHEN** el usuario hace clic en `BotonVerParcela` sin haber seleccionado ninguna fila en
  `GRILLAHOJA2`
- **THEN** el sistema muestra un `BSAlert` distinto informando que debe seleccionar una fila primero,
  y el modal `MODAL_INFO_PARCELA` NO se muestra

#### Scenario: Click en Ver Parcela tras haber visto otra parcela
- **WHEN** el usuario ya cerró el modal habiendo visto la parcela `A`, y hace clic en
  `BotonVerParcela` en una fila con `COD_PARCELA` = `B`
- **THEN** el iframe se resetea a `about:blank` antes de cargar
  `/abm/infoparcelas?COD_PARCELA=B`, sin mostrar brevemente el contenido de la parcela `A`
