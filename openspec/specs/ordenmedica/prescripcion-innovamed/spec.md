# ordenmedica/prescripcion-innovamed Specification

## Purpose

Permite prescribir una orden médica en Innovamed desde el formulario `ordenmedica`, ver los PDF de
las prácticas generadas y dejar la orden bloqueada una vez prescripta.

## Requirements

### Requirement: Prescribir la orden en Innovamed
El formulario `ordenmedica` SHALL mostrar el botón `BPRESCRIBIR` ("Prescribir en Innovamed") en
`ACCIONESORDEN` solo cuando la orden está guardada (`_cod_orden_medica` distinto de -1). Al hacer click
SHALL:
- si `GRILLADETALLES` no tiene ningún renglón, avisar con `BSAlert` y no llamar a Innovamed;
- si no, deshabilitar el botón mientras espera, ejecutar la función externa `innovamedPracticasGen`
  con `{P_COD_PRACTICA_MEDICA: _cod_orden_medica}` y, con la respuesta, abrir el modal de prácticas
  generadas y pasar la orden a estado prescripta;
- si la función devuelve error, mostrarlo con `BSAlert` (incluido el mensaje de Innovamed), volver a
  habilitar el botón y dejar la orden editable.

#### Scenario: Orden sin renglones
- **WHEN** el usuario hace click en `BPRESCRIBIR` y `GRILLADETALLES` está vacía
- **THEN** aparece un `BSAlert` avisando que la orden no tiene prácticas y no se ejecuta `innovamedPracticasGen`

#### Scenario: Prescripción exitosa
- **WHEN** el usuario hace click en `BPRESCRIBIR` en una orden guardada, no prescripta y con renglones con `COD_PRACTICA`
- **THEN** se ejecuta `innovamedPracticasGen`, se graban filas en `PRACTICAS_INNOVAMED` y `LOG_PRACTICA_INNOVAMED` para ese `COD_ORDEN_MEDICA`, se abre el modal con un renglón por práctica generada y la orden queda bloqueada

#### Scenario: Innovamed rechaza el pedido
- **WHEN** `innovamedPracticasGen` devuelve error (por ejemplo "400 Bad Request: QBI156 - ...")
- **THEN** se muestra el error con `BSAlert`, `BPRESCRIBIR` vuelve a estar habilitado, la orden sigue editable y queda una fila en `LOG_PRACTICA_INNOVAMED` con `APROBADO = 0`

#### Scenario: Orden nueva
- **WHEN** el formulario se abre con `COD_ORDEN_MEDICA=-1`
- **THEN** `BPRESCRIBIR` no está visible

### Requirement: Modal de prácticas generadas
El formulario SHALL mostrar las prácticas devueltas por `innovamedPracticasGen` en un modal
"Prácticas generadas", con un renglón por práctica que incluye `numeroPrescripcion`, `fecha`, un link
"Ver PDF" a `s3Link` y un link "Verificar" a `verificador`, ambos en una pestaña nueva. Si la lista
viene vacía SHALL mostrar "No se encontraron prácticas para mostrar". El modal SHALL poder abrirse
varias veces sin duplicarse y sin afectar a los modales existentes (`pxLookupModal`, `rsModal`,
`dxModal`).

#### Scenario: Dos prácticas generadas
- **WHEN** `innovamedPracticasGen` devuelve dos elementos
- **THEN** el modal muestra dos renglones, cada uno con su número de prescripción, fecha y los links "Ver PDF" y "Verificar"

#### Scenario: Reabrir el modal
- **WHEN** el usuario cierra el modal y vuelve a hacer click en el botón
- **THEN** se muestra un solo modal con la lista actual

### Requirement: Orden prescripta bloqueada
Al cargar una orden existente, el formulario SHALL consultar el webservice
`PROC_GET_PRACTICAS_INNOVAMED` con `COD_PRACTICA_MEDICA = _cod_orden_medica`. Si devuelve al menos una
fila, la orden está prescripta y el formulario SHALL:
- ocultar `BGENERAR`, la sección de alta de renglones (`BAGREGAR` y sus campos) y `BELIMINAR`;
- dejar la cabecera bloqueada;
- no mostrar el ícono de eliminar en la columna `OPERACIONES` de `GRILLADETALLES`;
- mostrar el botón con el texto "Ver prácticas", que al hacer click abre el modal con las prácticas ya
  guardadas sin generar una prescripción nueva.

`BVER` y `BVOLVER` SHALL seguir visibles. Si la consulta falla, SHALL avisarse con `BSAlert`.

#### Scenario: Reabrir una orden prescripta
- **WHEN** se abre el formulario con el `COD_ORDEN_MEDICA` de una orden que tiene filas en `PRACTICAS_INNOVAMED`
- **THEN** no se ven `BGENERAR`, `BAGREGAR` ni `BELIMINAR`, `GRILLADETALLES` no tiene íconos de eliminar, y el botón dice "Ver prácticas"

#### Scenario: Ver prácticas no vuelve a prescribir
- **WHEN** en una orden prescripta el usuario hace click en "Ver prácticas"
- **THEN** el modal muestra los mismos PDF y no aparecen filas nuevas en `PRACTICAS_INNOVAMED` ni en `LOG_PRACTICA_INNOVAMED`

#### Scenario: Orden no prescripta
- **WHEN** se abre una orden guardada sin filas en `PRACTICAS_INNOVAMED`
- **THEN** la orden se ve como hoy (alta y eliminación de renglones disponibles, `BELIMINAR` visible) y el botón dice "Prescribir en Innovamed"
