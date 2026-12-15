## ADDED Requirements

### Requirement: Columnas Expediente, Cód. Atención y Tipo Atención visibles
La grilla de la pestaña Consumo Visaciones (`GRILLA_TAZA_USO`) SHALL mostrar las columnas Expediente, Cód. Atención y Tipo Atención tanto al ingresar a la pestaña como después de listar el consumo, en todos los proyectos.

#### Scenario: Ingresar a la pestaña
- **WHEN** el usuario abre la pestaña Consumo Visaciones
- **THEN** la grilla muestra las columnas Expediente, Cód. Atención y Tipo Atención

#### Scenario: Listar el consumo
- **WHEN** el usuario lista el consumo de visaciones
- **THEN** las columnas siguen visibles y muestran los valores devueltos por la consulta

#### Scenario: Proyecto que no es AMSA
- **WHEN** el formulario se usa en otro proyecto (ODONTOS, FUTURO, PARAGUAY)
- **THEN** las tres columnas también se muestran
