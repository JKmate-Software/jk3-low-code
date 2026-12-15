# asignacion_procesos_usuarios Specification

## Purpose

Asignar y consultar las estaciones de proceso de cada usuario por sucursal en `abm/asignacion_procesos_usuarios`,
incluido el check "Autoriza" que define `ESTACIONES_PROCESO_EJECUTA.AUTORIZA_AUTOMATICO`.

## Requirements

### Requirement: Guardar "Autoriza" en el proceso tildado
Al presionar `GUARDAR`, cada estación grabada (usuario × sucursal × proceso seleccionados en `GRILLA_USUARIOS`,
`GRILLA_SUCURSALES` y `GRILLA_PROCESOS`) SHALL llevar `AUTORIZA_AUTOMATICO = 1` si y solo si el check "Autoriza" de
la fila de ese proceso en `GRILLA_PROCESOS` está marcado, sin importar el orden ni la posición de los procesos
seleccionados, ni si la fila está visible al guardar.

#### Scenario: Dos procesos seleccionados, solo el segundo con Autoriza
- **WHEN** se seleccionan un usuario, una sucursal y dos procesos en `GRILLA_PROCESOS`, se tilda "Autoriza" solo en
  el proceso que aparece más abajo en la grilla y se presiona `GUARDAR`
- **THEN** `ESTACIONES_PROCESO_EJECUTA` queda con `AUTORIZA_AUTOMATICO = 1` en ese proceso y `0` en el otro, para ese
  usuario y sucursal

#### Scenario: Proceso tildado que no es el primero de la grilla
- **WHEN** se selecciona un único proceso que no es la primera fila de `GRILLA_PROCESOS`, se tilda su "Autoriza" y se
  presiona `GUARDAR`
- **THEN** la estación grabada para ese proceso tiene `AUTORIZA_AUTOMATICO = 1`

### Requirement: Indicador de carga al guardar
Al presionar `GUARDAR` con usuario, sucursal y proceso seleccionados, la ficha SHALL mostrar el control "Pantalla de cargando"
`#spinner` mientras graba las estaciones y SHALL ocultarlo al terminar, aunque el guardado falle. Si falta seleccionar usuario, sucursal o proceso, SHALL mostrar solo el mensaje
de validación, sin el indicador.

#### Scenario: Guardado con datos válidos
- **WHEN** se seleccionan usuario, sucursal y al menos un proceso y se presiona `GUARDAR`
- **THEN** se muestra `#spinner` mientras se graba, se oculta al terminar y después aparece
  `Datos actualizados correctamente.`

#### Scenario: Falta selección
- **WHEN** se presiona `GUARDAR` sin ningún proceso seleccionado
- **THEN** aparece `Debe seleccionar al menos un proceso.` y `#spinner` no se muestra

#### Scenario: Error al guardar
- **WHEN** el guardado falla
- **THEN** `#spinner` queda oculto al terminar

### Requirement: "Autoriza" en cualquier página o filtrado por el buscador
`GRILLA_PROCESOS` sigue paginada. El valor de "Autoriza" de cada proceso (el cargado por `ACTUALIZAR` y el que tilda o
destilda el usuario) SHALL conservarse aunque la fila esté en otra página o la oculte el buscador: SHALL mostrarse en
el check cada vez que la fila se muestre, y `GUARDAR` SHALL usar ese valor aunque la fila no esté visible.

#### Scenario: Proceso en la página 2 al consultar
- **WHEN** se consulta un usuario y un proceso suyo con `AUTORIZA_AUTOMATICO = 1` en todas las sucursales consultadas
  está en la página 2 de `GRILLA_PROCESOS`
- **THEN** al pasar a la página 2 ese proceso aparece seleccionado con "Autoriza" tildado

#### Scenario: Tildar en la página 2 y guardar desde la página 1
- **WHEN** con usuario + sucursal fijos se tilda "Autoriza" en un proceso seleccionado de la página 2, se vuelve a la
  página 1 y se presiona `GUARDAR`
- **THEN** `ESTACIONES_PROCESO_EJECUTA` queda con `AUTORIZA_AUTOMATICO = 1` en ese proceso

#### Scenario: Proceso oculto por el buscador
- **WHEN** se tilda "Autoriza" en un proceso seleccionado, se filtra `GRILLA_PROCESOS` con el buscador de modo que ese
  proceso quede oculto y se presiona `GUARDAR`
- **THEN** ese proceso se graba con `AUTORIZA_AUTOMATICO = 1`

#### Scenario: Destildar en la página 2
- **WHEN** en la página 2 se destilda "Autoriza" de un proceso que venía tildado de la consulta y se presiona
  `GUARDAR`
- **THEN** ese proceso se graba con `AUTORIZA_AUTOMATICO = 0`

### Requirement: Check "Autoriza" al consultar según todas las sucursales
Al presionar `ACTUALIZAR`, la ficha SHALL seleccionar en `GRILLA_PROCESOS` cada proceso devuelto por
`listUsuariosProcesosFormAsigProcUsua` y SHALL tildar su check "Autoriza" solo si todas las filas consultadas de ese
proceso tienen `AUTORIZA = 1`; si alguna tiene `0`, el check SHALL quedar sin tildar.

#### Scenario: Proceso con Autoriza en todas las sucursales consultadas
- **WHEN** se consulta por usuario y sucursal y la única estación de un proceso tiene `AUTORIZA_AUTOMATICO = 1`
- **THEN** el proceso aparece seleccionado en `GRILLA_PROCESOS` con "Autoriza" tildado

#### Scenario: Proceso con Autoriza solo en algunas sucursales
- **WHEN** se consulta solo por usuario y ese usuario tiene un proceso con `AUTORIZA_AUTOMATICO = 1` en una sucursal y
  `0` en otra
- **THEN** el proceso aparece seleccionado en `GRILLA_PROCESOS` con "Autoriza" sin tildar

#### Scenario: Proceso sin Autoriza
- **WHEN** todas las estaciones consultadas de un proceso tienen `AUTORIZA_AUTOMATICO = 0`
- **THEN** el proceso aparece seleccionado con "Autoriza" sin tildar

### Requirement: Aviso de "Autoriza" mixto por sucursal
Al presionar `ACTUALIZAR`, si para algún usuario y proceso las estaciones consultadas tienen `AUTORIZA = 1` en unas
sucursales y `0` en otras, la ficha SHALL mostrar un único `BSAlert` informativo (no bloquea la consulta ni el
guardado) que:
- empiece con: `Atención: el "Autoriza" automático no está marcado en todas las sucursales consultadas, por eso
  aparece sin tildar:`
- liste cada caso como `- <ALIAS> – <proceso>: marcado solo en <sucursales separadas por coma> (<n> de <total>
  sucursales).`, o `- <ALIAS> – <proceso>: marcado en <n> de <total> sucursales.` cuando las sucursales marcadas son
  más de 5;
- termine con: `Si guarda con esta selección, el valor del check se va a aplicar a todas las sucursales
  seleccionadas. Para cambiarlo en una sola sucursal, filtre por esa sucursal antes de guardar.`

Si no hay casos mixtos, la ficha SHALL NOT mostrar el aviso.

#### Scenario: Usuario con Autoriza en una de dos sucursales
- **WHEN** se consulta solo por un usuario que tiene "Orden de compra" con `AUTORIZA_AUTOMATICO = 1` en MEDELLIN y `0`
  en RIONEGRO
- **THEN** se muestra un aviso con la línea `- <ALIAS> – Orden de compra: marcado solo en MEDELLIN (1 de 2
  sucursales).` y el texto final sobre el guardado

#### Scenario: Más de 5 sucursales marcadas
- **WHEN** un usuario tiene un proceso con `AUTORIZA_AUTOMATICO = 1` en 6 de las 8 sucursales consultadas
- **THEN** la línea del aviso para ese caso es `- <ALIAS> – <proceso>: marcado en 6 de 8 sucursales.`, sin listar las
  sucursales

#### Scenario: Sin casos mixtos
- **WHEN** se consulta por usuario y sucursal, o todas las estaciones de cada proceso tienen el mismo valor de
  `AUTORIZA_AUTOMATICO`
- **THEN** no se muestra ningún aviso
