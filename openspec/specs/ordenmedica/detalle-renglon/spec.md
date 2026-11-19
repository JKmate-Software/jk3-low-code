# ordenmedica/detalle-renglon Specification

## Purpose

Define qué datos lleva cada renglón del detalle del ABM Orden Médica (`1000010195-ordenmedica`)
(práctica, diagnóstico heredado de la cabecera, cantidad y observaciones), cómo se validan y se
graban, y cómo se ven en la grilla.

## Requirements

### Requirement: Diagnóstico del renglón heredado de la cabecera
Los inputs del renglón SHALL tener el INPUT SEARCH `search_diag_det` ("Diagnóstico"). Al habilitarse
el detalle (orden generada o reabierta) y después de cada renglón agregado, `search_diag_det`,
`_DIAGNOSTICO_DET` y `_COD_DIAGNOSTICO_DET` SHALL tomar el diagnóstico de cabecera (`_DIAGNOSTICO`,
`_COD_DIAGNOSTICO`).

#### Scenario: Detalle recién habilitado
- **WHEN** se genera una orden con diagnóstico de cabecera "Hipertensión arterial"
- **THEN** `search_diag_det` muestra "Hipertensión arterial" y `_COD_DIAGNOSTICO_DET` es igual a `_COD_DIAGNOSTICO`

### Requirement: Cambiar el diagnóstico del renglón sin tocar la cabecera
El evento `ClickBuscar` de `search_diag_det` SHALL fijar `dxDestino = "detalle"` y abrir el modal
`dxLookupModal` con el texto del campo. `btn_seleccionarDiagnostico` SHALL dejar el resultado en
`search_diag_det`, `_DIAGNOSTICO_DET` y `_COD_DIAGNOSTICO_DET` (este último con el código que
devuelve `PROC_SET_INNOVAME_TO_DIAG`) y no SHALL modificar `search_diag`, `_DIAGNOSTICO` ni
`_COD_DIAGNOSTICO`. El `ClickBuscar` de `search_diag` SHALL fijar `dxDestino = "cabecera"`, así el
modal sigue llenando la cabecera cuando se lo abre desde ahí. El `ClickLimpiar` de
`search_diag_det` SHALL vaciar el campo y las dos variables del renglón.

#### Scenario: Elegir otro diagnóstico para el renglón
- **WHEN** el usuario busca "faringitis" desde `search_diag_det` y elige un diagnóstico
- **THEN** el renglón queda con ese diagnóstico, y `search_diag` y `_COD_DIAGNOSTICO` siguen con el de cabecera

### Requirement: Cantidad entera obligatoria
Los inputs del renglón SHALL tener el INPUT INT `CANTIDAD`, con valor inicial 1. Al agregar, la
cantidad SHALL ser un entero mayor a 0.

#### Scenario: Cantidad inválida
- **WHEN** el usuario deja `CANTIDAD` vacía o en 0 y presiona `BAGREGAR`
- **THEN** se muestra un `BSAlert` avisando que la cantidad debe ser un entero mayor a 0 y no se graba

### Requirement: Agregar el renglón con los datos nuevos
`setInsertarDetalleOrdenMedica()` SHALL validar práctica elegida (`_COD_PRACTICA`), diagnóstico del
renglón (`_COD_DIAGNOSTICO_DET`) y cantidad. Ante el primero que falte SHALL mostrar un `BSAlert` y
no grabar. Si están todos, SHALL llamar a `setInsertaDetOrMed` con:
- `COD_ORDEN_MEDICA`
- `COD_PRACTICA` = `_COD_PRACTICA`, `PRACTICA` = `_PRACTICA`
- `COD_DIAGNOSTICO` = `_COD_DIAGNOSTICO_DET`, `DIAGNOSTICO` = `_DIAGNOSTICO_DET`
- `CANTIDAD`
- `OBSERVACIONES` = el valor de `DETALLES`

Sin `COD_ARTICULO` ni `COD_CODIGO_CIE`. Si la respuesta trae `RESULTADO` distinto de 1, o el
webservice falla, SHALL avisar con `BSAlert`. Si sale bien, SHALL limpiar práctica, cantidad (a 1) y
observaciones, restaurar el diagnóstico de cabecera y recargar `GRILLADETALLES`.

#### Scenario: Falta la práctica
- **WHEN** el usuario presiona `BAGREGAR` sin haber elegido práctica
- **THEN** se muestra un `BSAlert` avisando que falta la práctica y no se graba

#### Scenario: Renglón completo
- **WHEN** el usuario elige una práctica (id 117), deja el diagnóstico de cabecera, pone cantidad 2, escribe observaciones y presiona `BAGREGAR`
- **THEN** `DET_ORDENES_MEDICAS` tiene un renglón con `COD_PRACTICA = 117`, `PRACTICA`, `COD_DIAGNOSTICO`, `DIAGNOSTICO`, `CANTIDAD = 2`, `OBSERVACIONES` y `COD_ARTICULO` NULL, la grilla lo muestra, los campos quedan limpios con cantidad 1 y el diagnóstico vuelve al de cabecera

### Requirement: Grilla del detalle
`GRILLADETALLES` SHALL mostrar las columnas Práctica (`PRACTICA`), Diagnóstico (`DIAGNOSTICO`),
Cantidad (`CANTIDAD`), Observaciones (`OBSERVACIONES`) y la columna de operaciones con el borrado
existente. La columna `COD_ORDEN_MEDICA` SHALL seguir oculta.

#### Scenario: Ver y borrar un renglón
- **WHEN** la orden tiene un renglón y el usuario presiona el ícono de borrar y confirma
- **THEN** antes de borrar, la grilla muestra Práctica, Diagnóstico, Cantidad y Observaciones del renglón, y después de confirmar el renglón desaparece

### Requirement: Controles viejos del renglón desactivados
`PRACTICA`, `DIAGNOSTICO` y `COD_CODIGO_CIE` del renglón SHALL quedar con `ACTIVO = 0`, sin borrarse,
y ningún código del formulario SHALL depender de ellos.

#### Scenario: Pantalla del detalle
- **WHEN** se abre una orden existente
- **THEN** en el renglón se ven solo Práctica (búsqueda), Diagnóstico (búsqueda), Cantidad y Observaciones, y no hay errores de JS por los controles desactivados
