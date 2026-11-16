## ADDED Requirements

### Requirement: Talonarios de baja del bien de uso
`PROC_GET_BIEN_USO` SHALL devolver en `TALONARIO_BAJA_AMOR` la descripción del talonario
`BIENES_USO.COD_TALONARIO_BAJA_AMOR` y en `TALONARIO_BAJA_AMOR_NIF` la del talonario
`BIENES_USO.COD_TALONARIO_BAJA_AMOR_NIF`, cada una de su propio talonario. Al abrir un bien de uso en
`abm/articulos`, `cargarDatosArticuloBienDeUso` SHALL mostrar seleccionados en los selects `talonario`
y `talonario_nif` los talonarios grabados (o dejarlos vacíos si el bien no tiene). Al modificar el bien
(`FORM_ONAFTERUPDATERECORD` → `grabarBienesUsoWeb`), `BIENES_USO.COD_TALONARIO_BAJA_AMOR` y
`COD_TALONARIO_BAJA_AMOR_NIF` MUST quedar con lo que muestran esos selects: si el usuario no los tocó,
conservan su valor.

#### Scenario: Talonarios normal y NIF distintos
- **WHEN** se ejecuta `PROC_GET_BIEN_USO` para un bien con `COD_TALONARIO_BAJA_AMOR` y
  `COD_TALONARIO_BAJA_AMOR_NIF` distintos
- **THEN** `TALONARIO_BAJA_AMOR` y `TALONARIO_BAJA_AMOR_NIF` devuelven la `DESCRIPCION` de
  `TALONARIOS` de cada uno, distintas entre sí

#### Scenario: Abrir un bien con talonarios cargados
- **WHEN** el usuario abre en `abm/articulos` un bien de uso con los dos talonarios de baja cargados
- **THEN** `talonario` y `talonario_nif` muestran seleccionado cada talonario con su descripción

#### Scenario: Modificar el bien sin tocar los talonarios
- **WHEN** el usuario abre ese bien, cambia otro dato (p. ej. `ubicacion`) y guarda
- **THEN** `BIENES_USO.COD_TALONARIO_BAJA_AMOR` y `COD_TALONARIO_BAJA_AMOR_NIF` conservan sus valores
  y no quedan en `NULL`

#### Scenario: Bien sin talonarios
- **WHEN** el usuario abre un bien de uso sin talonarios de baja
- **THEN** `talonario` y `talonario_nif` quedan vacíos y guardar el bien no carga ningún talonario
