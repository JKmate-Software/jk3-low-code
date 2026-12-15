## Why

En la ficha ABM `planes_mov` se puede guardar un plan de movimiento con tipo de contrato de
categoría "Parcela" sin haber seleccionado una lista de precios, aunque ese dato es indispensable
para ese tipo de contrato. Hoy no hay ninguna validación que lo impida.

## What Changes

- Se agrega una validación de guardado (alta y edición) en la ficha `planes_mov`: si el tipo de
  contrato elegido (`select_contrato`) tiene `CATEGORIA = 'Parcela'` en `TIPOS_CONTRATOS`, el campo
  lista de precios (`select_lista`) pasa a ser obligatorio. Si queda vacío, se bloquea el guardado
  con un mensaje indicando que falta completarlo.
- Si el tipo de contrato no es de categoría Parcela, no se aplica ninguna restricción sobre la lista
  de precios (se mantiene el comportamiento actual).
- Se agrega un evento `ONSELECTITEM` nuevo sobre `select_contrato` que consulta la categoría del
  tipo de contrato elegido y la deja disponible para la validación de guardado.
- Se ajusta `FORM_ONLOADRECORD` para que, al editar un plan existente, la categoría del tipo de
  contrato quede resuelta sin depender de que el usuario vuelva a tocar el combo.

## Capabilities

### New Capabilities
- `planes_mov/lista-precio-obligatoria-parcela`: reglas de obligatoriedad de la lista de precios en
  la ficha `planes_mov` según la categoría del tipo de contrato seleccionado.

### Modified Capabilities
(ninguna — no existe capability previa documentada para este formulario)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1002011580-planes_mov` (ficha ABM de planes de movimiento).
- **Controles existentes involucrados** (sin cambios estructurales, se agrega evento):
  `select_contrato` (`COD_TIPO_CONTRATO`), `select_lista` (`COD_LISTA_PRECIO`).
- **Tools MCP para el cambio estructural**: `crear_evento_control` (evento `ONSELECTITEM` nuevo
  sobre `select_contrato`). No se crean, modifican ni eliminan controles ni columnas de grilla.
- **Eventos existentes a editar directo en `/eventos/`** (ya existen, se edita su `.js`):
  `FORM_ONLOADRECORD`, `FORM_ONBEFOREINSERTRECORD`, `FORM_ONBEFOREUPDATERECORD`.
- **Cambios de BD**: sin cambios de esquema. No se crea ni modifica ninguna tabla, procedure, vista,
  trigger ni índice. No se ejecuta ningún `INSERT`.
- **Dependencias nuevas a declarar en `dependencias.json`**: `PROC_GET_TIPOS_CONTRATO` (hoy solo se
  usa como DATASET embebido del combo `select_contrato`; para esta validación se invoca también
  desde JS vía `WebserviceJKMT.Ejecutar`, por lo que pasa a ser una dependencia explícita del
  formulario — a linkear con confirmación explícita en la etapa de implementación).
