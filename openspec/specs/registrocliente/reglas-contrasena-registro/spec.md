# registrocliente/reglas-contrasena-registro Specification

## Purpose

Define qué reglas debe cumplir la contraseña que elige el cliente en `/abm/registrocliente`, cómo se
le informan en pantalla y cómo se validan antes de continuar al paso de condiciones del servicio.

## Requirements

### Requirement: Leyenda con las reglas de la contraseña
El formulario `registrocliente` SHALL mostrar, debajo del control `CONTRASEÑA` y desde que el
formulario termina de cargar, la leyenda "La contraseña debe tener entre 6 y 20 caracteres.". Los
números de la leyenda MUST ser los mismos límites que usa la validación de *Siguiente*.

#### Scenario: Leyenda visible al abrir el formulario
- **WHEN** el cliente entra a `/abm/registrocliente` con una sesión `registro.CLIENTE` válida
- **THEN** debajo del campo `CONTRASEÑA` se ve el texto "La contraseña debe tener entre 6 y 20 caracteres."

#### Scenario: La leyenda no tapa ni mueve el campo de confirmación
- **WHEN** el formulario se muestra en pantalla de escritorio (`col-md-6`)
- **THEN** `CONTRASEÑA` y `CONFIRMAR_CONTRASEÑA` siguen en la misma fila y la leyenda queda dentro de la columna de `CONTRASEÑA`

### Requirement: Validación de la contraseña al presionar Siguiente
Al presionar *Siguiente* (`SIGUIENTE_CLICK`), después de las validaciones de los demás datos y
antes de llamar a la función externa `registroContinuar`, el formulario SHALL validar la contraseña
en este orden y, ante el primer error, MUST mostrarlo con `BSAlert` y no continuar:
1. `CONTRASEÑA` vacía → "Debe indicar su contraseña".
2. Largo de `CONTRASEÑA` menor a 6 o mayor a 20 caracteres → "La contraseña debe tener entre 6 y 20 caracteres".
3. `CONFIRMAR_CONTRASEÑA` distinta de `CONTRASEÑA` → "Las contraseñas no coinciden".

El largo MUST contarse sobre el valor tal cual lo escribió el cliente (sin recortar espacios), igual
que `STRLEN` en `CREAR_CLAVE_TELEMED`.

#### Scenario: Contraseña vacía
- **WHEN** el cliente completa todos los demás datos, deja `CONTRASEÑA` vacía y presiona *Siguiente*
- **THEN** aparece "Debe indicar su contraseña" y no se llama a `registroContinuar`

#### Scenario: Contraseña corta
- **WHEN** `CONTRASEÑA` y `CONFIRMAR_CONTRASEÑA` valen `abc12`
- **THEN** aparece "La contraseña debe tener entre 6 y 20 caracteres" y no se llama a `registroContinuar`

#### Scenario: Contraseñas distintas
- **WHEN** `CONTRASEÑA` vale `abc123` y `CONFIRMAR_CONTRASEÑA` vale `abc124`
- **THEN** aparece "Las contraseñas no coinciden" y no se llama a `registroContinuar`

#### Scenario: Contraseña válida
- **WHEN** `CONTRASEÑA` y `CONFIRMAR_CONTRASEÑA` valen `abc123`
- **THEN** se llama a `registroContinuar` con `CLAVE` = `abc123` y se navega a `/abm/condicionesservicio`

#### Scenario: Límites exactos
- **WHEN** la contraseña tiene exactamente 6 o exactamente 20 caracteres y ambas coinciden
- **THEN** la validación la acepta

### Requirement: El campo no admite más de 20 caracteres
El control `CONTRASEÑA` y el control `CONFIRMAR_CONTRASEÑA` SHALL limitar la escritura a 20
caracteres, el mismo máximo de la validación.

#### Scenario: Escribir o pegar más de 20 caracteres
- **WHEN** el cliente escribe o pega 25 caracteres en `CONTRASEÑA`
- **THEN** el campo conserva solo los primeros 20
