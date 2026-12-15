# longitud-contrasena Specification

## Purpose

Define cuántos caracteres admite el campo Contraseña del formulario `abm/loginclientes` y qué le
indica al cliente su texto de ayuda, para que pueda ingresar claves de 6 a 20 caracteres.

## Requirements

### Requirement: El campo PASSWORD admite hasta 20 caracteres
El control `PASSWORD` de `abm/loginclientes` SHALL permitir escribir hasta 20 caracteres y MUST
impedir escribir un caracter número 21.

#### Scenario: Clave de 20 caracteres
- **WHEN** el cliente escribe una clave de 20 caracteres en `PASSWORD`
- **THEN** el campo conserva los 20 caracteres y el click en `bIniciarSesion` envía la clave completa

#### Scenario: Intento de escribir más de 20 caracteres
- **WHEN** el cliente intenta escribir un caracter número 21 en `PASSWORD`
- **THEN** el campo no lo acepta y queda con 20 caracteres

### Requirement: El placeholder de PASSWORD indica el rango de 6 a 20 caracteres
El control `PASSWORD` SHALL mostrar el placeholder "Contraseña (6 a 20 caracteres)" mientras está
vacío.

#### Scenario: Campo vacío al abrir el login
- **WHEN** el cliente abre `abm/loginclientes`
- **THEN** el campo `PASSWORD` muestra el placeholder "Contraseña (6 a 20 caracteres)"

### Requirement: El login no valida el largo de la clave en el front
El evento `CP1_BINICIARSESION_CLICK` SHALL enviar la clave ingresada sin validar su largo; la
validación de la clave MUST quedar en el backend/webservice de login.

#### Scenario: Clave de menos de 6 caracteres
- **WHEN** el cliente ingresa una clave de 4 caracteres y hace click en `bIniciarSesion`
- **THEN** el formulario no muestra un aviso propio de largo y envía la clave al login, que responde
  según su validación
