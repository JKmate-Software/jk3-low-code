# ordenmedica/flujo-generar-orden Specification

## Purpose

Define qué se ve y qué se puede editar en el ABM Orden Médica (`1000010195-ordenmedica`) antes y
después de generar la orden, y qué hace el botón "Generar Orden Médica".

## Requirements

### Requirement: Orden nueva sin detalle
Al abrir `1000010195-ordenmedica` sin `COD_ORDEN_MEDICA` (o con -1), `verificarOrden()` SHALL dejar
visibles y habilitados los controles de la cabecera (`CONTROL_FORM_11208982`), `BGENERAR` y
`BVOLVER`, y SHALL ocultar `divDetallesEstudios` completo (inputs del renglón, `BAGREGAR` y
`GRILLADETALLES`), `COD_ORDEN_MEDICA`, `BVER` y `BELIMINAR`. Esto SHALL cumplirse también con el
precompilador `PRJ_AMSA` activo.

#### Scenario: Abrir una orden nueva
- **WHEN** se abre el formulario sin `COD_ORDEN_MEDICA` en la URL
- **THEN** no se ve ningún control de `divDetallesEstudios`, ni `BVER`, ni `BELIMINAR`, y la cabecera se puede editar

#### Scenario: Orden nueva con PRJ_AMSA
- **WHEN** se abre una orden nueva con `existePrecompilador("PRJ_AMSA")` en verdadero
- **THEN** `divObservaciones` se ve y `divDetallesEstudios` sigue oculto

### Requirement: Validación de la cabecera al generar
Al presionar `BGENERAR`, `insertarOrdenMedica()` SHALL validar, en este orden: Tipo de Examen
(`COD_TIPO_ORDEN_MEDICA`), matrícula, nro. de afiliado, obra social, diagnóstico, indicaciones y
observaciones. Ante el primer campo vacío SHALL mostrar un `BSAlert` que lo nombre y no llamar a
`setInsertaOrdenMed`. `CONFIDENCIAL` no se valida y se envía siempre como 0 o 1.

#### Scenario: Falta el tipo de examen
- **WHEN** el usuario completa todo menos Tipo de Examen y presiona `BGENERAR`
- **THEN** se muestra un `BSAlert` avisando que falta el tipo de examen y no se graba nada

### Requirement: Generar bloquea la cabecera y habilita el detalle
Cuando `setInsertaOrdenMed` devuelve `COD_ORDEN_MEDICA`, el formulario SHALL, sin recargar la página:
- poner ese código en la URL;
- cargar la cabecera con `getOrdenMedica()`;
- deshabilitar todos los controles de la cabecera, incluidos los botones buscar/limpiar de
  `search_os` y `search_diag` y los de los SELECT AJAX;
- ocultar `BGENERAR`;
- mostrar habilitados `divDetallesEstudios`, `COD_ORDEN_MEDICA`, `BVER` y `BELIMINAR`.

#### Scenario: Generar con la cabecera completa
- **WHEN** el usuario completa la cabecera y presiona `BGENERAR`
- **THEN** la orden se graba, la URL incluye su `COD_ORDEN_MEDICA`, la cabecera queda bloqueada, `BGENERAR` desaparece y se ven el detalle, el Nro de orden, `BVER` y `BELIMINAR`

#### Scenario: Cabecera bloqueada después de generar
- **WHEN** después de generar el usuario intenta escribir en `INDICACIONES`, cambiar `cbo_matricula` o presionar buscar en `search_os`
- **THEN** los controles no responden porque están deshabilitados

### Requirement: Orden existente con cabecera bloqueada y detalle visible
Al abrir el formulario con un `COD_ORDEN_MEDICA` existente en la URL, `verificarOrden()` SHALL
cargar la cabecera con `getOrdenMedica()`, dejarla bloqueada, ocultar `BGENERAR` y mostrar
`divDetallesEstudios` con sus renglones, `COD_ORDEN_MEDICA`, `BVER` y `BELIMINAR`. `getOrdenMedica()`
no SHALL rehabilitar ningún control de la cabecera.

#### Scenario: Reabrir una orden generada
- **WHEN** se abre `1000010195-ordenmedica` con el `COD_ORDEN_MEDICA` de una orden con renglones
- **THEN** se ven los datos de la cabecera bloqueados, el detalle con sus renglones en `GRILLADETALLES` y los botones `BVER`, `BELIMINAR` y `BVOLVER`, y no se ve `BGENERAR`

### Requirement: Distribución de la cabecera
Los controles de la cabecera SHALL ir en este orden, con estos anchos (`RESPONSIVE`):
1. `COD_ORDEN_MEDICA`: `col-md-4 offset-md-8`.
2. `COD_TIPO_ORDEN_MEDICA`, `cbo_matricula` y `NRO_AFILIADO`: `col-md-4` cada uno.
3. `search_os`, `search_diag` y `CONFIDENCIAL`: `col-md-4` cada uno.
4. `INDICACIONES` y `divObservaciones`: `col-md-12`.
5. `BGENERAR`, al final.

Debajo SHALL ir `divDetallesEstudios` y, al final, `ACCIONESORDEN`.

#### Scenario: Distribución en una orden existente
- **WHEN** se abre una orden existente en pantalla de escritorio
- **THEN** el Nro de orden aparece solo en la primera fila, a la derecha; Tipo de Examen, Matrícula y Nro. afiliado comparten la segunda; Obra social, Diagnóstico y Confidencial la tercera; y después Indicaciones y Observaciones ocupan una fila cada uno

#### Scenario: Distribución en una orden nueva
- **WHEN** se abre una orden nueva en pantalla de escritorio
- **THEN** no se ve el Nro de orden, y Tipo de Examen, Matrícula y Nro. afiliado quedan en la primera fila
