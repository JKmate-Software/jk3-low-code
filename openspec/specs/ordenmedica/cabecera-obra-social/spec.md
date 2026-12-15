# ordenmedica/cabecera-obra-social Specification

## Purpose

Define cómo la cabecera del ABM Orden Médica (`1000010195-ordenmedica`) busca y elige la obra social
y su plan en la función externa `innovamedOS`, igual que el Recetario, y cómo los exige y los muestra.

## Requirements

### Requirement: Búsqueda de obra social en innovamedOS
La cabecera SHALL tener el INPUT SEARCH `search_os` ("Obra social"). Su evento `ClickBuscar` SHALL
abrir el modal `rsLookupModal` con las obras sociales que devuelve
`WebserviceJKMT.FuncionExterna('innovamedOS', ...)`, filtradas por el texto escrito en `search_os`.

#### Scenario: Buscar con texto
- **WHEN** el usuario escribe "osde" en `search_os` y presiona el botón buscar
- **THEN** se abre `rsLookupModal` con `rsGridFilterField` en "osde" y la grilla muestra solo las obras sociales de `innovamedOS` que coinciden, con sus planes

### Requirement: Elección de obra social y plan
Al elegir una obra social en el modal, `btn_seleccionaOs(obj)` SHALL poner `obj.nombreComercial` en
`search_os` y ejecutar `PROC_SET_INNOVAME_TO_OS` con `IDFINANCIADOR`, `NOMBRECOMERCIAL`, `PLANES_ID` y
`PLANES_NOMBRE` (del primer plan, si tiene). Con lo que devuelve, SHALL cargar `_COD_OBRASOCIAL` y
`_COD_PLANOBRASOCIAL`. Si el webservice falla, SHALL avisar con `BSAlert`.

#### Scenario: Elegir una obra social con plan
- **WHEN** el usuario selecciona "OSDE" con el plan "210" en el modal
- **THEN** `search_os` muestra "OSDE", y `_COD_OBRASOCIAL` y `_COD_PLANOBRASOCIAL` quedan con los códigos que devuelve `PROC_SET_INNOVAME_TO_OS`

### Requirement: Limpiar la obra social elegida
El evento `ClickLimpiar` de `search_os` SHALL borrar el texto de `search_os` y dejar
`_COD_OBRASOCIAL` y `_COD_PLANOBRASOCIAL` en `null`.

#### Scenario: Limpiar después de elegir
- **WHEN** el usuario eligió una obra social y presiona el botón limpiar de `search_os`
- **THEN** `search_os` queda vacío y, al presionar `BGENERAR`, se avisa que falta la obra social

### Requirement: Obra social obligatoria al generar
`insertarOrdenMedica()` SHALL validar que `_COD_OBRASOCIAL` tenga valor. Si no tiene, SHALL mostrar
`BSAlert("Falta seleccionar la obra social")` y no llamar a `setInsertaOrdenMed`. Si tiene, SHALL
enviar `COD_OBRA_SOCIAL`, y `COD_PLAN_OBRA_SOCIAL` solo cuando `_COD_PLANOBRASOCIAL` tenga valor.

#### Scenario: Generar sin obra social
- **WHEN** el usuario completa el resto de la cabecera, no elige obra social y presiona `BGENERAR`
- **THEN** se muestra el aviso de que falta la obra social y no se genera la orden

#### Scenario: Generar con obra social
- **WHEN** el usuario eligió una obra social con plan, completó el resto de la cabecera y presiona `BGENERAR`
- **THEN** se genera la orden y la fila de `ORDENES_MEDICAS` queda con esos `COD_OBRA_SOCIAL` y `COD_PLAN_OBRA_SOCIAL`

### Requirement: Obra social visible al reabrir
Al abrir una orden existente, `getOrdenMedica()` SHALL mostrar en `search_os` el `OBRA_SOCIAL` que
devuelve `getOrdenMedica`, que es el nombre de la entidad sincronizada, y restaurar
`_COD_OBRASOCIAL`/`_COD_PLANOBRASOCIAL` desde `COD_OBRA_SOCIAL`/`COD_PLAN_OBRA_SOCIAL`. Las órdenes
sin obra social SHALL abrirse igual, con `search_os` vacío.

#### Scenario: Reabrir una orden con obra social
- **WHEN** se abre `1000010195-ordenmedica` con el `COD_ORDEN_MEDICA` de una orden generada con obra social
- **THEN** `search_os` muestra el nombre de la obra social grabada

#### Scenario: Reabrir una orden sin obra social
- **WHEN** se abre una orden cuyo `COD_OBRA_SOCIAL` es NULL
- **THEN** la orden se muestra sin errores y `search_os` queda vacío
