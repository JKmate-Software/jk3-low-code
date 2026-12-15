# encabezado-carga-asiento Specification

## Purpose

Define qué datos pide el encabezado de un asiento en `abm/ingreso_asientos`, en qué orden se presentan y cuáles son de solo lectura porque los asigna la base, de modo que el contexto contable (ejercicio y empresa) se cargue antes que los datos que dependen de él.

## Requirements

### Requirement: Orden de carga del encabezado

El encabezado del formulario SHALL presentar sus controles en este orden, de arriba hacia abajo: `ejercicio` (100202290), `empresa` (100202289), `codigo_asiento` (100202370) junto a `fecha` (100202286) compartiendo una misma fila, `concepto` (100202287) y por último `asiento` (100202288).

El ejercicio y la empresa MUST quedar por encima del código, porque el código sugerido depende de ambos.

#### Scenario: Apertura del formulario

- **WHEN** el usuario abre `abm/ingreso_asientos`
- **THEN** el encabezado muestra, en orden, Ejercicio, Empresa, la fila que comparten Código y Fecha, Concepto y Nro registro

#### Scenario: Ancho de los controles

- **WHEN** se renderiza el encabezado
- **THEN** `ejercicio`, `empresa` y `concepto` ocupan `col-md-12`, y `codigo_asiento`, `fecha` y `asiento` ocupan `col-md-6` cada uno, de modo que Código y Fecha entran en la misma fila

#### Scenario: Tipo de control del código

- **WHEN** se renderiza el control `codigo_asiento` (100202370)
- **THEN** es un campo de texto de una línea (`INPUT TEXT`, `COD_TIPO_CONTROL` 1) y no un input numérico (`INPUT INT`, `COD_TIPO_CONTROL` 24)

### Requirement: El número de registro es de solo lectura y lo asigna la base

El control `asiento` (100202288) SHALL titularse `Nro registro` y MUST ser de solo lectura para el usuario.

Durante el alta el control SHALL permanecer vacío, porque el valor que le corresponde todavía no existe: `COD_ASIENTO` lo asigna el trigger `CRE_ASIENTOS` con `GEN_ID(GEN_ASIENTOS, 1)` recién al insertar la fila. El formulario MUST NOT llenarlo con el resultado de `getMaxCodAsiento`, que devuelve el `MAX(COD_ASIENTO)` vigente y por lo tanto identifica a otro asiento.

Una vez guardado el asiento, el control SHALL mostrar el `COD_ASIENTO` real de ese registro.

#### Scenario: Alta de un asiento nuevo

- **WHEN** el usuario abre el formulario en alta
- **THEN** el control `Nro registro` está vacío, no es editable, y no se invoca el webservice `getMaxCodAsiento`

#### Scenario: Asiento ya guardado

- **WHEN** el usuario abre un asiento existente desde el browser
- **THEN** el control `Nro registro` muestra el `COD_ASIENTO` de ese asiento y sigue sin ser editable

### Requirement: El formato de la grilla de detalle sobrevive a la limpieza del encabezado

La eliminación de los controles `ejercicio_activo` (100202293) y `CONTROL_FORM_10084166` (10084166) MUST NOT alterar la presentación de la grilla `GRILLA_DET_ASIENTOS`, que depende de las clases `#minus`, `#minus:hover`, `.col-eliminar` y `.col-cuentas` hoy declaradas dentro del htmlbox `ejercicio_activo`.

#### Scenario: Grilla de detalle después del cambio

- **WHEN** el usuario abre el formulario una vez eliminados ambos controles
- **THEN** la columna Cuentas conserva su ancho, la columna de eliminación su ancho reducido, y el ícono de quitar fila conserva su borde redondeado y su resaltado al pasar el mouse
