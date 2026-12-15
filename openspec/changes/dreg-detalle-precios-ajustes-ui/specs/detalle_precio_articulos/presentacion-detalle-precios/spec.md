## ADDED Requirements

### Requirement: Pestaña Liquidación Prestador no visible
El formulario "Detalles Precios de Articulos" SHALL no mostrar la pestaña "Liquidación Prestador" (`TAB_LIQ_PRESTA`) y el usuario no MUST poder activarla.

#### Scenario: Abrir el detalle de una lista
- **WHEN** el usuario abre el detalle de precios de una lista
- **THEN** la barra de pestañas no incluye "Liquidación Prestador"
- **AND** las demás pestañas (entre ellas Precio Galeno) siguen visibles y operables

### Requirement: Etiqueta "Nuevo precio galeno"
En la pestaña Precio Galeno, el campo `txtActuaCotizacion` SHALL mostrarse con la etiqueta "Nuevo precio galeno" en lugar de "Actualizar Cotizacion". El comportamiento del campo no cambia.

#### Scenario: Ver la pestaña Precio Galeno
- **WHEN** el usuario abre la pestaña Precio Galeno
- **THEN** el campo se rotula "Nuevo precio galeno"
- **AND** no aparece el texto "Actualizar Cotizacion" en la pestaña

#### Scenario: Actualizar el precio galeno
- **WHEN** el usuario carga un valor en el campo y usa la acción de actualización de la pestaña
- **THEN** la actualización se comporta igual que antes del cambio

### Requirement: Botón Exportar no visible
El formulario SHALL no mostrar el botón "Exportar" (`CONTROL_FORM_11112963`) que está junto a "Ver Historial", y la fila de botones no MUST dejar un hueco visible por su ausencia.

#### Scenario: Ver los botones de la grilla de precios
- **WHEN** el usuario abre el detalle de una lista
- **THEN** junto a "Ver Historial" y "Guardar" no aparece "Exportar"
- **AND** "Guardar" y "Ver Historial" siguen funcionando
