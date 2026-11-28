# Spec Delta

## ADDED Requirements

### Requirement: Artículo con código y descripción en el filtro
El SELECT AJAX `selArticulo` del formulario `abm/reclasificar_art_comprobantes_proveedores` SHALL mostrar cada artículo de `PROC_GET_ARTICULOS` como `COD_ARTICULO - DESCRIPCION` (ambos sin espacios sobrantes), ordenado por `DESCRIPCION`, y SHALL permitir buscarlo por el código o por la descripción. El valor elegido SHALL seguir siendo `COD_ARTICULO`, que se envía como `P_COD_ARTICULO` a `PROC_INS_SEMI_CORR_IVA_PROV`.

#### Scenario: Texto del artículo
- **WHEN** el usuario abre `selArticulo`
- **THEN** el artículo 'LIMP-0108' aparece como `LIMP-0108 - GEL SARRIT`

#### Scenario: Búsqueda por código
- **WHEN** el usuario escribe 'AF-0580' en `selArticulo`
- **THEN** la lista ofrece `AF-0580 - CAMARAS INFRAROJAS DE 24 LETS DE 3.5-0019`

#### Scenario: El filtro sigue usando el código
- **WHEN** el usuario elige `LIMP-0108 - GEL SARRIT` y presiona `btnPrevisualizar`
- **THEN** `PROC_INS_SEMI_CORR_IVA_PROV` recibe `P_COD_ARTICULO` 'LIMP-0108' y solo se evalúan renglones de ese artículo
