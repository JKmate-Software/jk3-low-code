## Purpose

Evita que un ticket se guarde en `emisionReclamo` creyendo que un archivo adjunto quedó cargado
cuando en realidad el usuario solo lo seleccionó en el input pero nunca lo agregó a la grilla.

## ADDED Requirements

### Requirement: Alerta de adjunto pendiente al guardar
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
