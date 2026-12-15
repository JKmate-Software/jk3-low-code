## Why

En `abm/loginclientes` el campo Contraseña corta la escritura en 6 caracteres y su placeholder dice
"Contraseña (6 caracteres)". Las contraseñas de clientes pueden tener entre 6 y 20 caracteres
(`CLIENTES.CLAVE` es `VARCHAR(20)`), así que un cliente con una clave de más de 6 caracteres no puede
ingresarla completa y el texto de ayuda le indica un largo incorrecto.

## What Changes

- El control `PASSWORD` (`COD_PROCESO_SISTEMA_CONTROL` 100477, tipo 36) pasa a permitir hasta 20
  caracteres (`LONGITUD` 6 → 20, que se refleja como `maxlength="20"`).
- Su placeholder pasa de "Contraseña (6 caracteres)" a "Contraseña (6 a 20 caracteres)".
- El front no valida el largo mínimo ni máximo al iniciar sesión: la validación de la clave queda en
  el backend/webservice de login, como hoy.

Fuera de alcance:
- El botón "Solicitar contraseña" (`/abm/buscarpaciente`): no está disponible en Colombia.
- El formulario `abm/recuperarcuenta` (destino de "Olvidé mi contraseña"): no está montado en esta
  instancia. Si allí la clave nueva está limitada a 6 caracteres, se revisa en un change aparte.

## Capabilities

### New Capabilities
- `loginclientes/longitud-contrasena`: largo admitido y texto de ayuda del campo Contraseña del login
  de clientes.

### Modified Capabilities
<!-- Ninguna -->

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1004711259-loginclientes/` (`abm/loginclientes`), control
  `PASSWORD` (100477).
- **Tools MCP**: `modificar_control` (LONGITUD y PLACEHOLDER del control 100477) y
  `compilar_y_previsualizar`.
- **Base de datos**: sin cambios de esquema (`CLIENTES.CLAVE` ya es `VARCHAR(20)`).
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`; no se tocan eventos.
