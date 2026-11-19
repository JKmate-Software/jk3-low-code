# busqueda-comprobante-por-numero Specification

## Purpose

Define cómo el usuario encuentra y elige el comprobante de proveedor a modificar: directamente por su número, sin pasar por otro formulario.

## Requirements

### Requirement: Búsqueda por número con browser
El botón de búsqueda (`CONTROL_FORM_111122779`) SHALL abrir el browser `BROW_PROC_LIST_COMP_PROV_X_NRO`, filtrado por el número ingresado en el control `CONTROL_FORM_111122778` (coincidencia parcial; sin número, lista sin filtrar). Solo lista comprobantes no anulados y muestra número, proveedor, tipo de comprobante, fecha y total.

#### Scenario: Número que se repite entre proveedores
- **WHEN** el usuario ingresa un número que existe para dos proveedores y presiona la lupa
- **THEN** el browser lista los dos comprobantes con su proveedor, tipo, fecha y total para elegir uno

#### Scenario: Número inexistente
- **WHEN** el número ingresado no coincide con ningún comprobante no anulado
- **THEN** el browser se muestra sin resultados y no se carga nada en el formulario

### Requirement: Carga del comprobante elegido
Al aceptar un registro del browser, el formulario SHALL cargar el comprobante elegido (cabecera, totales, `GRIDARTICULOS`, `GRILLA_CUOTAS` y archivos PDF/XML) usando su `COD_COMPROBANTE_PROVEEDOR`. Si se cancela, el formulario no cambia.

#### Scenario: Selección
- **WHEN** el usuario elige un comprobante en el browser
- **THEN** el formulario muestra sus datos y habilita `btnArchivos`

#### Scenario: Cancelación
- **WHEN** el usuario cierra el browser sin elegir
- **THEN** el formulario conserva lo que tenía cargado

