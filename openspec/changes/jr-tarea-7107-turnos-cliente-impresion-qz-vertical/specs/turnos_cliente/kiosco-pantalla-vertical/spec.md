# Spec Delta

## Purpose

Define cómo se presenta `abm/turnos_cliente` (ingreso de documento con teclado en pantalla) en la pantalla vertical del kiosco de atención, sin alterar su presentación en una pantalla horizontal.

## ADDED Requirements

### Requirement: Logo y teclado apilados en pantalla vertical
En pantallas de menos de 1200px de ancho, el DIV del logo y ATRÁS (`CONTROL_FORM_100382006`) y el DIV del teclado (`CONTROL_FORM_100382003`) SHALL ocupar cada uno el ancho completo, con el logo y ATRÁS arriba y el teclado debajo. Desde 1200px de ancho SHALL mantenerse la distribución actual (3/12 y 6/12).

#### Scenario: Pantalla vertical 1080x1920
- **WHEN** se abre `abm/turnos_cliente` en una pantalla de 1080x1920
- **THEN** `CONTROL_FORM_100382006` (logo y ATRÁS `CONTROL_FORM_100382007`) se ve arriba a ancho completo y `CONTROL_FORM_100382003` (`txtNroDoc`, dígitos 0-9, BORRAR y ACEPTAR) debajo, también a ancho completo

#### Scenario: Pantalla horizontal 1920x1080
- **WHEN** se abre `abm/turnos_cliente` en una pantalla de 1920x1080
- **THEN** `CONTROL_FORM_100382006` y `CONTROL_FORM_100382003` se muestran lado a lado como hoy

### Requirement: Teclado apto para uso táctil en vertical
En orientación vertical, la caja `txtNroDoc` y los botones `btn-turno` del teclado SHALL ser más altos y de letra más grande que en horizontal, de a 3 por fila, sin desbordar el ancho de la pantalla, y SHALL entrar completos en 1920 de alto sin scroll.

#### Scenario: Teclado completo y sin scroll horizontal
- **WHEN** se abre `abm/turnos_cliente` en una pantalla de 1080x1920
- **THEN** `txtNroDoc` y los botones 1-9, BORRAR, 0 y ACEPTAR se ven completos, de a 3 por fila, sin barra de scroll horizontal ni vertical

#### Scenario: Ingreso de documento
- **WHEN** en la pantalla vertical se tocan los dígitos y ACEPTAR
- **THEN** `txtNroDoc` recibe los dígitos y `CONTROL_FORM_100381991_CLICK` busca el documento igual que hoy

### Requirement: Botonera de tipos de turno del modal en vertical
En orientación vertical, el modal `MODBOT` SHALL ser más ancho que en horizontal, y los botones `.botonm` de `DIVTIPOS` SHALL mostrarse de a 2 por fila sin desbordar el modal.

#### Scenario: Elegir tipo de turno en vertical
- **WHEN** en la pantalla vertical ACEPTAR encuentra el documento y abre `MODBOT` con los tipos de `Get_Tipos_Turnos`
- **THEN** los botones `.botonm` se muestran de a 2 por fila, con el texto completo

### Requirement: Presentación horizontal sin cambios
En orientación horizontal, `turnos_cliente` SHALL verse igual que antes del cambio.

#### Scenario: Horizontal igual que antes
- **WHEN** se abre `abm/turnos_cliente` en una pantalla de 1920x1080
- **THEN** `txtNroDoc`, el teclado, ATRÁS y el modal `MODBOT` mantienen los tamaños definidos hoy en el CSS de `CONTROL_FORM_100381990`
