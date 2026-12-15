# Spec Delta

## Purpose

Define cómo se presenta el formulario de inicio de turnos (`abm/turnos_inicio`) en la pantalla vertical del kiosco de atención, sin alterar su presentación en una pantalla horizontal.

## ADDED Requirements

### Requirement: Imagen y botonera apiladas en pantalla vertical
En pantallas de menos de 1200px de ancho (pantalla vertical 1080x1920), el DIV de la imagen `CONTROL_FORM_100382777` y el DIV de la botonera `CONTROL_FORM_100382778` SHALL ocupar cada uno el ancho completo, con la imagen arriba y la botonera debajo. Desde 1200px de ancho SHALL mantenerse la distribución actual de 7/12 y 5/12 lado a lado.

#### Scenario: Pantalla vertical 1080x1920
- **WHEN** se abre `abm/turnos_inicio` en una pantalla de 1080x1920
- **THEN** `CONTROL_FORM_100382777` (imagen `fondoTurnos.jpg`) ocupa el ancho completo y `CONTROL_FORM_100382778` (botones `CONTROL_FORM_100381984`, `CONTROL_FORM_100381985`, `CONTROL_FORM_100381987`) aparece debajo, también a ancho completo

#### Scenario: Pantalla horizontal 1920x1080
- **WHEN** se abre `abm/turnos_inicio` en una pantalla de 1920x1080
- **THEN** `CONTROL_FORM_100382777` y `CONTROL_FORM_100382778` se muestran lado a lado como hoy (7/12 y 5/12)

### Requirement: Pantalla vertical sin scroll
En orientación vertical, el logo, la imagen de fondo y los tres botones `btn-turno` SHALL entrar completos en una pantalla de 1080x1920, sin scroll vertical ni horizontal y sin controles cortados ni superpuestos.

#### Scenario: Todo visible en 1080x1920
- **WHEN** se abre `abm/turnos_inicio` en una pantalla de 1080x1920
- **THEN** se ven el logo, la imagen `fondoTurnos.jpg` y los botones INFORMACIÓN, CLIENTE EXISTENTE y ASESOR COMERCIAL completos, sin barras de scroll

### Requirement: Botones de turno aptos para uso táctil en vertical
En orientación vertical, los botones `btn-turno` (`CONTROL_FORM_100381984` INFORMACIÓN, `CONTROL_FORM_100381985` CLIENTE EXISTENTE, `CONTROL_FORM_100381987` ASESOR COMERCIAL) SHALL ocupar el ancho completo de la botonera, con un alto y un tamaño de letra mayores que en horizontal.

#### Scenario: Botones a ancho completo
- **WHEN** se abre `abm/turnos_inicio` en una pantalla de 1080x1920
- **THEN** cada botón `btn-turno` ocupa el ancho completo de `CONTROL_FORM_100382778` y su texto se lee completo, sin cortes

#### Scenario: El click sigue generando el turno
- **WHEN** en la pantalla vertical se toca CLIENTE EXISTENTE (`CONTROL_FORM_100381985`)
- **THEN** se ejecuta `CONTROL_FORM_100381985_CLICK` igual que hoy (`Insertar_Turno`, `Asignar_Turnos_Cliente_Nuevo` e impresión con `ImprimirT`)

### Requirement: Botonera de tipos de turno del modal en vertical
En orientación vertical, el modal `MODBOT` SHALL ser más ancho que en horizontal, y los botones dinámicos `.botonm` que `generarTurno` arma en `DIVTIPOS` SHALL mostrarse de a 2 por fila.

#### Scenario: Modal con subtipos en vertical
- **WHEN** en la pantalla vertical `generarTurno` arma en `DIVTIPOS` la botonera de subtipos (`Get_Tipos_Turnos_Det` con resultados)
- **THEN** los botones `.botonm` se muestran de a 2 por fila, con el texto completo y sin desbordar el modal `MODBOT`

### Requirement: Presentación horizontal sin cambios
En orientación horizontal, el formulario SHALL verse igual que antes del cambio: mismos tamaños de botones, de imagen y de modal.

#### Scenario: Horizontal igual que antes
- **WHEN** se abre `abm/turnos_inicio` en una pantalla de 1920x1080
- **THEN** los botones `btn-turno`, la imagen `fondoTurnos.jpg` y el modal `MODBOT` mantienen los tamaños definidos hoy en el CSS de `CONTROL_FORM_100381983`
