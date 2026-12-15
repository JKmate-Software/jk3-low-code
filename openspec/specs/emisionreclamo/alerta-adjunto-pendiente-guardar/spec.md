# emisionreclamo/alerta-adjunto-pendiente-guardar Specification

## Purpose

Evita que un ticket se guarde en `emisionReclamo` creyendo que un archivo adjunto quedó cargado
cuando en realidad el usuario solo lo seleccionó en el input pero nunca lo agregó a la grilla.

## Requirements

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
