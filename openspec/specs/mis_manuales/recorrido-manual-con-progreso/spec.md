# recorrido-manual-con-progreso Specification

## Purpose

Le da al usuario logueado un recorrido guiado por los manuales de onboarding que le
corresponden, mostrando modulos, ayudas asistidas y el progreso de cada una, sin bloquear
el uso del resto del sistema mientras el manual queda incompleto.

## Requirements

### Requirement: Listado de manuales del usuario
El formulario "Mis Manuales" SHALL listar los manuales de `MANUALES` visibles para el
usuario logueado, mostrando para cada uno sus modulos (`MODULOS_DE_MANUALES`) en el orden
definido por `MANUALES_MODULOS.ORDEN`.

#### Scenario: Usuario ve el manual piloto con su modulo
- **WHEN** un usuario logueado abre "Mis Manuales"
- **THEN** ve el manual "Funeraria" (`COD_MANUAL=1`) con el modulo "Configuracion Inicial"
  (`COD_MODULO=12`) listado como su primer modulo

### Requirement: Estado de cada ayuda dentro de un modulo
Dentro de cada modulo, el formulario SHALL listar las ayudas asistidas vinculadas via
`MODULOS_AYUDAS` (en el orden de `MODULOS_AYUDAS.ORDEN`) y mostrar si estan pendientes o
completadas para el usuario actual, segun `PROGRESO_AYUDA.COMPLETADO`.

#### Scenario: Ayuda ya completada se distingue de una pendiente
- **WHEN** el usuario actual tiene un registro en `PROGRESO_AYUDA` con `COMPLETADO = 1` para
  una ayuda del modulo
- **THEN** esa ayuda se muestra como completada y el resto de las ayudas del modulo sin
  registro (o con `COMPLETADO = 0`) se muestran como pendientes

### Requirement: Barra de progreso por modulo y por manual
El formulario SHALL calcular el porcentaje de avance de cada modulo y de cada manual
on-the-fly (join contra `PROGRESO_AYUDA`, sin persistir un flag de completado), como la
proporcion de ayudas completadas sobre el total de ayudas vinculadas.

#### Scenario: Modulo con todas sus ayudas completas muestra 100%
- **WHEN** todas las ayudas vinculadas a un modulo via `MODULOS_AYUDAS` tienen
  `PROGRESO_AYUDA.COMPLETADO = 1` para el usuario actual
- **THEN** la barra de progreso de ese modulo muestra 100%

### Requirement: Semantica de alcance del manual
Cuando `MANUALES.ALCANCE = 'E'` (empresa), el manual SHALL considerarse completo para
cualquier usuario apenas exista al menos un usuario cuyo `PROGRESO_AYUDA` cubra el 100% de
las ayudas del manual - sin requerir que cada usuario lo recorra individualmente. Cuando
`MANUALES.ALCANCE = 'U'` (usuario, valor por defecto), el progreso SHALL calcularse siempre
por usuario.

#### Scenario: Manual de alcance empresa completado por un usuario se ve completo para otro
- **WHEN** el usuario A completa el 100% de las ayudas de un manual con `ALCANCE = 'E'`
- **THEN** el usuario B, que no registro ningun `PROGRESO_AYUDA` propio para ese manual, ve
  ese manual como completo al abrir "Mis Manuales"

### Requirement: El manual no bloquea el uso del sistema
Un manual incompleto SHALL ser solo informativo: el sistema NO SHALL restringir el acceso a
ningun otro formulario, control o funcionalidad por tener manuales pendientes.

#### Scenario: Usuario con manual incompleto sigue operando otras pantallas
- **WHEN** un usuario tiene el manual "Funeraria" con progreso menor a 100%
- **THEN** puede igualmente abrir y operar cualquier otro formulario del sistema sin
  restriccion
