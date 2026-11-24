# datos-internos-afiliacion-ocultos Specification

## Purpose

Evita que Futuro vea los códigos internos de la afiliación (configuración, domicilio, lista de precios y otros) en Generación de Servicios Sociales (111161007), sin afectar el funcionamiento del formulario.

## Requirements

### Requirement: Códigos internos ocultos para Futuro
Con `PRJ_FUTURO`, el HTMLBOX `CONTROL_FORM_111121513` SHALL quedar oculto desde la carga del formulario. Contiene `txtPrimerVencimiento`, `txtMAXIMA_FACTURACIONES_PENDIENTES`, `txtCodListaPrecio`, `txtMAXIMA_EMISIONES_PENDIENTES`, `txtCodigoExterno2`, `txtCodConfiguracion` y `txtCodDomicilio`. Los controles MUST seguir existiendo y tomando sus valores.

#### Scenario: Futuro abre el formulario
- **WHEN** con `PRJ_FUTURO` se carga el formulario y se busca o crea una afiliación
- **THEN** los cuadros de códigos debajo de Afiliación no se ven

#### Scenario: El formulario sigue funcionando
- **WHEN** con `PRJ_FUTURO` el usuario busca una afiliación, agrega un integrante, presiona Actualizar y genera el certificado
- **THEN** las operaciones funcionan igual, porque `txtCodConfiguracion` y los demás inputs conservan sus valores

#### Scenario: Otro cliente
- **WHEN** sin `PRJ_FUTURO` se carga el formulario
- **THEN** `CONTROL_FORM_111121513` se ve como hasta ahora
