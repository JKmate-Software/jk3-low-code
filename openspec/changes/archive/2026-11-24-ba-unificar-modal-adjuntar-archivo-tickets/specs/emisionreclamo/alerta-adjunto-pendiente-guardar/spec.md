## REMOVED Requirements

### Requirement: Alerta de adjunto pendiente al guardar
**Reason**: El input de archivo `CONTROL_FORM_1704259` pasa a subir el archivo automáticamente al
seleccionarlo (clase `jkmt-dropzone-file`, sin botón "Agregar"), por lo que ya no puede existir un
estado de "archivo seleccionado pero no agregado a la grilla" que bloquee el guardado.
**Migration**: Ver el nuevo requirement "Guardado sin bloqueo por adjunto" (`ADDED`) — el guardado
ya nunca se detiene por causa del adjunto.

Al ejecutarse el evento `CONTROL_FORM_1704266_CLICK` (click en el botón "Guardar"), el sistema
SHALL verificar si el input de archivo `CONTROL_FORM_1704259` tiene un archivo seleccionado que
todavía no fue agregado a la grilla `CONTROL_FORM_1704263`. Si esa condición se cumple, el sistema
SHALL abrir un modal (mismo formato que el modal "Finalizar ticket" de
`mi-abm/detalleTicketInterno`: header con título, cuerpo informando que hay un adjunto
seleccionado que no fue agregado y que para cargarlo hay que presionar "Agregar", y botones
"Cancelar"/"Guardar" alineados a la derecha) y SHALL detener el flujo de guardado (no debe
ejecutarse el alta del ticket) hasta que el usuario resuelva el modal. Si el usuario presiona
"Cancelar" en el modal, este SHALL cerrarse sin ejecutar el alta del ticket. Si el usuario
presiona "Guardar" en el modal, el sistema SHALL continuar con el alta del ticket descartando el
archivo pendiente (mismo resultado que si no hubiera sido seleccionado).

#### Scenario: Archivo seleccionado sin presionar Agregar
- **WHEN** el usuario selecciona un archivo en `CONTROL_FORM_1704259` y, sin presionar
  `BTN_AGREGAR_AD`, hace click en `CONTROL_FORM_1704266` ("Guardar")
- **THEN** se abre el modal de adjunto pendiente y el guardado del ticket no se ejecuta

#### Scenario: Cancelar en el modal de adjunto pendiente
- **WHEN** el modal de adjunto pendiente está abierto y el usuario presiona su botón "Cancelar"
- **THEN** el modal se cierra, el ticket no se guarda, y el archivo sigue seleccionado en
  `CONTROL_FORM_1704259` para que el usuario pueda presionar `BTN_AGREGAR_AD`

#### Scenario: Guardar en el modal de adjunto pendiente
- **WHEN** el modal de adjunto pendiente está abierto y el usuario presiona su botón "Guardar"
- **THEN** el modal se cierra y el alta del ticket se ejecuta descartando el archivo que había
  quedado pendiente

#### Scenario: Input de adjunto vacío
- **WHEN** el usuario hace click en `CONTROL_FORM_1704266` ("Guardar") sin haber seleccionado
  ningún archivo en `CONTROL_FORM_1704259`
- **THEN** el guardado continúa normalmente, sin abrir el modal de adjunto pendiente

#### Scenario: Archivo ya agregado a la grilla
- **WHEN** el usuario presionó `BTN_AGREGAR_AD` (el archivo ya figura como fila en
  `CONTROL_FORM_1704263`) y el input `CONTROL_FORM_1704259` quedó vacío, y luego hace click en
  `CONTROL_FORM_1704266` ("Guardar")
- **THEN** el guardado continúa normalmente, sin abrir el modal de adjunto pendiente

### Requirement: Reacomodo visual del panel de Adjuntos
**Reason**: El input de archivo deja de compartir panel con la grilla y con el botón "Agregar"
(que se elimina): pasa a ubicarse directo en el formulario, debajo de Descripción, y la grilla
pasa a tener su propio panel.
**Migration**: Ver el nuevo requirement "Adjunto e input fuera de un panel compartido" (`ADDED`).

La grilla de adjuntos `CONTROL_FORM_1704263` SHALL estar ubicada dentro del mismo panel que el
input de Adjunto (`CONTROL_FORM_1704291`), y SHALL mostrarse únicamente cuando tiene al menos una
fila cargada. Los botones "Cancelar"/"Guardar" (`CONTROL_FORM_1704264`) SHALL estar en un panel
separado del panel de Adjunto, ya no agrupados junto a la grilla.

#### Scenario: Grilla sin filas
- **WHEN** no se agregó ningún adjunto a la grilla `CONTROL_FORM_1704263`
- **THEN** la grilla no se muestra dentro del panel de Adjunto

#### Scenario: Grilla con al menos un adjunto agregado
- **WHEN** el usuario presionó `BTN_AGREGAR_AD` y hay al menos una fila en
  `CONTROL_FORM_1704263`
- **THEN** la grilla se muestra dentro del panel de Adjunto, debajo del input file y el botón
  "Agregar"

#### Scenario: Botones de Cancelar/Guardar separados del panel de Adjunto
- **WHEN** se visualiza el formulario `emisionReclamo`
- **THEN** los botones "Cancelar"/"Guardar" (`CONTROL_FORM_1704264`) aparecen en un panel propio,
  fuera del panel de Adjunto (`CONTROL_FORM_1704291`)

## ADDED Requirements

### Requirement: Guardado sin bloqueo por adjunto
Al ejecutarse el evento `CONTROL_FORM_1704266_CLICK` (click en el botón "Guardar"), el sistema
SHALL continuar siempre con el alta del ticket sin detener el flujo de guardado por causa del
adjunto: el input de archivo `CONTROL_FORM_1704259` sube el archivo automáticamente al
seleccionarlo (no requiere presionar ningún botón "Agregar"), por lo que nunca existe un adjunto
"pendiente de agregar" al momento de guardar. El modal `modal-adjunto-pendiente`
(`COD_PROCESO_SISTEMA_CONTROL 170772643`) SHALL eliminarse del formulario, junto con el evento que
lo disparaba.

#### Scenario: Archivo seleccionado se sube solo, sin bloquear el guardado
- **WHEN** el usuario selecciona un archivo en `CONTROL_FORM_1704259` y luego hace click en
  `CONTROL_FORM_1704266` ("Guardar")
- **THEN** el archivo ya fue subido automáticamente al seleccionarse (antes de llegar a
  "Guardar"), y el alta del ticket se ejecuta sin abrir ningún modal de adjunto pendiente

#### Scenario: Input de adjunto vacío
- **WHEN** el usuario hace click en `CONTROL_FORM_1704266` ("Guardar") sin haber seleccionado
  ningún archivo en `CONTROL_FORM_1704259`
- **THEN** el guardado continúa normalmente, sin abrir ningún modal relacionado a adjuntos

#### Scenario: Modal de adjunto pendiente ya no existe
- **WHEN** se visualiza o se guarda el formulario `emisionReclamo`
- **THEN** no se dispara ni se renderiza el modal `modal-adjunto-pendiente`

### Requirement: Adjunto e input fuera de un panel compartido
El input de archivo `CONTROL_FORM_1704259` (o el control que lo reemplace) SHALL ubicarse directo
en el formulario, debajo del campo Descripción `MENSAJE` (`1704258`), con `RESPONSIVE: col-md-4` y
clase `jkmt-dropzone-file` (reemplazando el CSS manual `ADJUNTO_XU` actual), sin estar envuelto por
ningún panel general junto a la grilla o al botón "Agregar". El botón "Agregar" (`BTN_AGREGAR_AD`,
`1704267`) SHALL eliminarse. La grilla de adjuntos `CONTROL_FORM_1704263` (o la que la reemplace)
SHALL ubicarse dentro de su propio panel (`panel-sin-header`, `RESPONSIVE: col-12`), separado del
input de archivo, y SHALL mostrarse únicamente cuando tiene al menos una fila cargada. Los botones
"Cancelar"/"Guardar" (`CONTROL_FORM_1704264`) SHALL seguir en su propio panel, separado tanto del
input de Adjunto como del panel de la grilla.

#### Scenario: Input de adjunto sin panel compartido
- **WHEN** se visualiza el formulario `emisionReclamo`
- **THEN** el input de archivo aparece debajo del campo Descripción, en `col-md-4`, sin ningún
  panel general que lo agrupe junto a la grilla o a un botón "Agregar"

#### Scenario: Botón Agregar ya no existe
- **WHEN** se visualiza el formulario `emisionReclamo`
- **THEN** no se renderiza ningún control `BTN_AGREGAR_AD`

#### Scenario: Grilla sin filas
- **WHEN** no se subió ningún adjunto
- **THEN** el panel de la grilla de adjuntos no se muestra

#### Scenario: Grilla con al menos un adjunto subido
- **WHEN** el usuario seleccionó un archivo en el input y este se subió automáticamente
- **THEN** la grilla de adjuntos se muestra en su propio panel (`col-12`), separado del input de
  archivo

#### Scenario: Botones de Cancelar/Guardar en panel propio
- **WHEN** se visualiza el formulario `emisionReclamo`
- **THEN** los botones "Cancelar"/"Guardar" (`CONTROL_FORM_1704264`) aparecen en un panel propio,
  separado del input de Adjunto y del panel de la grilla
