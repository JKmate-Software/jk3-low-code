# telefono-laboral-con-nombre-referencia Specification

## Purpose

Define cómo se arma el valor mostrado en el campo "Teléfono 3" (`TelefonoLaboralClienteGestionado`)
del ABM de Telecobranzas, para que el gestor de cobranzas vea a nombre de quién está ese teléfono al
llamar, sin abrir otra pantalla.

## Requirements

### Requirement: Teléfono 3 incluye el nombre de referencia del teléfono laboral
Al cargar los datos de un cliente gestionado en el ABM de Telecobranzas, el campo
`TelefonoLaboralClienteGestionado` ("Teléfono 3") SHALL mostrar la característica y el número de
`CLIENTES.TELEFONO_LABORAL` seguidos, cuando `CLIENTES.NOMBRE_REFERENCIA_TEL` tenga valor, del
separador `" - "` y el valor de `NOMBRE_REFERENCIA_TEL`. Cuando `NOMBRE_REFERENCIA_TEL` no tenga
valor, el campo SHALL mostrar únicamente característica + número, igual que antes de este cambio.
Este comportamiento aplica al flujo estándar (callback del webservice `getClientesXCodigo` en
`eventos/1002011527-FORM_SCRIPTS.js`); la rama con precompilador `PRJ_ECUADOR`, que usa el
webservice `Get_TelefonosStr_Cliente`, queda fuera de este requirement.

#### Scenario: Cliente con nombre de referencia cargado
- **WHEN** se selecciona un cliente gestionado cuyo registro en `CLIENTES` tiene
  `TELEFONO_LABORAL = '4444-1234'`, `CARACTERISTICA_LABORAL = '011'` y
  `NOMBRE_REFERENCIA_TEL = 'Juan Pérez'`
- **THEN** el campo `TelefonoLaboralClienteGestionado` muestra `"011-4444-1234 - Juan Pérez"`

#### Scenario: Cliente sin nombre de referencia cargado
- **WHEN** se selecciona un cliente gestionado cuyo registro en `CLIENTES` tiene
  `TELEFONO_LABORAL = '4444-1234'`, `CARACTERISTICA_LABORAL = '011'` y `NOMBRE_REFERENCIA_TEL` nulo
  o vacío
- **THEN** el campo `TelefonoLaboralClienteGestionado` muestra `"011-4444-1234"`, sin separador ni
  texto adicional colgando
