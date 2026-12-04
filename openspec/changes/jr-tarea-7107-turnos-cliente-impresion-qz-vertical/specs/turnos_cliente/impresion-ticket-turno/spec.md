# Spec Delta

## Purpose

Define cómo se imprime el ticket del turno generado desde `abm/turnos_cliente` y qué hace el formulario después de imprimir, alineado con la impresión de `abm/turnos_inicio`.

## ADDED Requirements

### Requirement: Ticket impreso por QZ Tray en la impresora POS-80C
Cuando `generarTurno` inserta un turno con `Insertar_Turno`, `ImprimirT(NRO_TICKET)` de `FORM_SCRIPTS` SHALL enviar a la impresora `POS-80C`, por QZ Tray y en formato raw ESC/POS, el mismo ticket que imprime `turnos_inicio`: "TURNO", el `NRO_TICKET`, la fecha y hora actuales, y el corte de papel.

#### Scenario: Turno de cliente impreso
- **WHEN** un cliente ingresa su documento en `txtNroDoc`, presiona ACEPTAR (`CONTROL_FORM_100381991`) y elige un tipo de turno sin subtipos en `DIVTIPOS`
- **THEN** `Insertar_Turno` devuelve `NRO_TICKET` y la impresora `POS-80C` imprime un ticket con "TURNO", ese `NRO_TICKET` y la fecha/hora, con el mismo formato que el que imprime `turnos_inicio`

#### Scenario: Ya no se usa la Zebra
- **WHEN** se genera un turno desde `turnos_cliente`
- **THEN** no se invoca `BrowserPrint.getDefaultDevice` ni se envía ZPL

### Requirement: Firma de los pedidos a QZ Tray
`FORM_SCRIPTS` de `turnos_cliente` SHALL configurar `qz.security` (certificado, algoritmo SHA512 y firma con la clave privada) igual que `turnos_inicio`, de modo que QZ Tray acepte el pedido de impresión sin pedir confirmación en la estación.

#### Scenario: Impresión sin diálogo de QZ Tray
- **WHEN** en una estación con QZ Tray que ya confía en el certificado de `turnos_inicio` se imprime un turno desde `turnos_cliente`
- **THEN** QZ Tray imprime sin mostrar el aviso de sitio no confiable

### Requirement: Volver al inicio después de imprimir
Después de que `qz.print` termine sin error, `turnos_cliente` SHALL redirigir a `/abm/turnos_inicio`.

#### Scenario: Impresión exitosa
- **WHEN** `qz.print` resuelve correctamente para el `NRO_TICKET` generado
- **THEN** el navegador vuelve a `/abm/turnos_inicio`

### Requirement: Error de impresión visible
Si la conexión a QZ Tray o la impresión fallan, `turnos_cliente` SHALL mostrar el error con `BSAlert`, incluyendo el `NRO_TICKET` generado, y SHALL quedarse en la pantalla sin redirigir.

#### Scenario: QZ Tray no disponible
- **WHEN** QZ Tray no está corriendo en la estación y se genera un turno
- **THEN** se muestra un `BSAlert` con el error de impresión y el `NRO_TICKET`, y el formulario sigue en `turnos_cliente`
