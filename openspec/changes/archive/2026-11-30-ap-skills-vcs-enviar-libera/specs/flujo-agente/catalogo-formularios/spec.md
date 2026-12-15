## ADDED Requirements

### Requirement: El primer envío da de alta y libera el formulario creado

Al ofrecer enviar un formulario recién creado, el skill SHALL aclarar que el primer envío lo da de alta
en la central y lo libera en las dos bases (con ADA ≥ 1.9.0), y que para seguir editándolo hay que
volver a tomarlo, así que conviene enviarlo cuando esté terminado. SHALL NOT sugerir reiniciar el
servicio ADAJK3FS para ver el formulario en `JK3-ADA/Forms/`.

#### Scenario: Formulario creado que no aparece en la primera lectura

- **WHEN** después de `crear_formulario` la carpeta no aparece en el primer listado de `JK3-ADA/Forms/`
- **THEN** el skill relee una vez y, si sigue sin aparecer, lo reporta indicando que la fila ya está en la base, sin sugerir reiniciar el servicio

#### Scenario: Ofrecer el primer envío

- **WHEN** el skill ofrece enviar el formulario recién creado `111741730`
- **THEN** aclara que el envío lo da de alta en la central y lo libera, y que para seguir editándolo hay que volver a tomarlo

## REMOVED Requirements

### Requirement: El primer envío deja el formulario creado tomado

**Reason**: Con ADA 1.9.0 todo envío libera el formulario, también el primero. Lo reemplaza "El primer envío da de alta y libera el formulario creado".
**Migration**: Para seguir editando un formulario después de su primer envío, solicitar (si hace falta) y tomarlo con `jkmate-form-checkout`.
