# alicuota-nueva-modal Specification

## Purpose

Define cómo se propone, valida y graba una alícuota nueva cargada a mano desde el modal "Alícuotas"
(`btnEditarAlicuotas`) del comprobante de proveedor en `ordenescompra` (1002011537), incluido el caso
de un artículo sin neto gravado.

## Requirements

### Requirement: Valores propuestos al elegir artículo y tipo de alícuota

Cuando en el modal están elegidos un artículo (`selArticulos`) y un tipo de alícuota (`tipoAlicuota`),
el formulario SHALL completar Tipo importe (`tipoImporte`), Base (`baseAlicuota`), Importe/Porcentaje
(`importe`) y Monto IVA (`txtMontoIvaCalc`) con lo que devuelve `getSemiComprteNuevaAlicuota`
(`PROC_GET_SEMI_COMP_PROV_NUEVA_A`), sin importar en qué orden se eligieron los dos controles.

#### Scenario: Elegir el tipo después del artículo
- **WHEN** el usuario elige el artículo en `selArticulos` y después IVA 21 en `tipoAlicuota`
- **THEN** el evento `onSelectItem` de `tipoAlicuota` llama a `getSemiComprteNuevaAlicuota` y completa
  `tipoImporte` = Porcentaje, `importe` = 21, `baseAlicuota` y `txtMontoIvaCalc`

#### Scenario: Elegir el artículo después del tipo
- **WHEN** el usuario elige IVA 21 en `tipoAlicuota` y después el artículo en `selArticulos`
- **THEN** `SELARTICULOS_ONSELECTITEM` completa los mismos campos que en el escenario anterior

#### Scenario: Falta uno de los dos
- **WHEN** se elige el artículo o el tipo de alícuota y el otro control está vacío
- **THEN** no se llama a `getSemiComprteNuevaAlicuota` y los campos propuestos quedan vacíos

### Requirement: Base del artículo sin neto gravado

Si la línea tiene `SEMI_DET_COMPROBANTES_PROV.NETO` en 0 o null, `PROC_GET_SEMI_COMP_PROV_NUEVA_A`
SHALL devolver como `NETO` el `TOTAL` de la línea (0 si es null), calcular `MONTO_IVA` sobre esa base y
devolver `SIN_NETO_GRAVADO` = 1; el modal SHALL mostrar el aviso de `lblSinNetoGravado` y mantener la
Base editable.

#### Scenario: Artículo todo no gravado
- **WHEN** la línea SER SOCIALES tiene `NETO` = 0, `NO_GRAVADO` = 1.000, `TOTAL` = 1.000 y se elige IVA 21
- **THEN** `baseAlicuota` = 1.000, `txtMontoIvaCalc` = 210 y `lblSinNetoGravado` muestra el aviso

#### Scenario: Base editada a mano
- **WHEN** en ese caso el usuario cambia la Base a 500 y sale del campo
- **THEN** `BASEALICUOTA_BLUR` recalcula `txtMontoIvaCalc` = 105

#### Scenario: Artículo con neto gravado
- **WHEN** la línea tiene `NETO` = 800
- **THEN** `baseAlicuota` = 800, `SIN_NETO_GRAVADO` = 0 y `lblSinNetoGravado` queda oculto

### Requirement: Validación y resultado al agregar la alícuota nueva

Al presionar Agregar (`BTNAGREGARALICUOTA_CLICK` → `agregarNuevaAlicuota`), el formulario SHALL exigir
artículo, tipo de alícuota, una Base numérica y un Importe/Porcentaje numérico antes de llamar a
`insSemiComprteNuevaAlic` (`PROC_SET_SEMI_COMP_PROV_NUEVA_A`), y el SP SHALL devolver `RESULTADO` = 0 cuando
la alícuota ya existe. Solo si la grabación devuelve `RESULTADO` = 1 SHALL refrescar las
grillas de alícuotas, los totales y limpiar los campos; si falla, SHALL mostrar el error y dejar los
campos como estaban.

#### Scenario: Base vacía
- **WHEN** `baseAlicuota` está vacía o no es un número y se presiona Agregar
- **THEN** se muestra un `BSAlert` pidiendo la base y no se llama a `insSemiComprteNuevaAlic`

#### Scenario: Importe vacío
- **WHEN** `importe` está vacío o no es un número y se presiona Agregar
- **THEN** se muestra un `BSAlert` pidiendo el Importe / Porcentaje y no se llama a `insSemiComprteNuevaAlic`

#### Scenario: Alícuota repetida
- **WHEN** `PROC_SET_SEMI_COMP_PROV_NUEVA_A` devuelve `RESULTADO` = 0 con "YA EXISTE"
- **THEN** se muestra ese mensaje y `GRILLA_ALICUOTAS`, los totales y los campos de la alícuota nueva no
  cambian

#### Scenario: Alta correcta
- **WHEN** la grabación devuelve `RESULTADO` = 1
- **THEN** la alícuota aparece en `GRILLA_ALICUOTAS` y `GRILLA_NUEVA_ALICUOTAS`, se recalculan los
  totales del modal y los campos de la alícuota nueva quedan limpios

### Requirement: Limpieza de los campos de la alícuota nueva

`limpiarNuevaAlicuota` SHALL dejar vacíos `tipoAlicuota`, `selArticulos`, `tipoImporte`, `baseAlicuota`,
`importe`, `txtMontoIvaCalc` y ocultar `lblSinNetoGravado`, tanto al abrir el modal
(`inicializarAlicuotas`) como después de un alta correcta.

#### Scenario: Reabrir el modal
- **WHEN** el usuario cargó valores en la alícuota nueva, cierra el modal y lo vuelve a abrir
- **THEN** los campos de la alícuota nueva aparecen vacíos y sin aviso
