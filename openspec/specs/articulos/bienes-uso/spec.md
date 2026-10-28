# articulos/bienes-uso Specification

## Purpose

Definir el comportamiento de la agrupación "Bienes de uso" del ABM Artículos (`abm/articulos`): qué
datos NIF se muestran y exigen según la configuración de la base, cómo se graba el empleado
responsable y cómo se muestran y calculan el Valor Original y el Valor Residual.

## Requirements

### Requirement: Sección NIF según configuración BUUSANIF
El sistema SHALL leer la macro `BUUSANIF` de `CONFIGURACION_GENERAL` (vía
`PROC_GET_CONFIG_BIENES_USO`, columna `USA_NIF`). Si `USA_NIF = 0`, en la agrupación `Bienes de uso`
el panel "Normas Internacionales" (`CONTROL_FORM_100012921`) MUST quedar oculto y `verificarCampos`
MUST NOT exigir `vida_util_nif` ni `periodo_amort_nif`. Si la macro no existe o vale 1
(`USA_NIF = 1`), el panel se muestra y la validación NIF se mantiene como hasta ahora. Las demás
agrupaciones no cambian.

#### Scenario: Alta de bien de uso en una base sin NIF
- **WHEN** `BUUSANIF` vale 0 y el usuario da de alta un artículo de agrupación `Bienes de uso` con
  todos los datos obligatorios no NIF y sin `vida_util_nif` ni `periodo_amort_nif`
- **THEN** el panel `CONTROL_FORM_100012921` no se ve, `FORM_ONBEFOREINSERTRECORD` no muestra los
  `BSAlert` "Debe cargar la vida util ... Normas Internacionales." ni "Debe seleccionar un Periodo
  Amortizacion ... Normas Internacionales." y el artículo y su fila en `BIENES_USO` se graban, con
  `BIENES_USO.VIDA_UTIL_NIF = 0` y `PERIODO_AMORTIZACION_NIF = 'Mes'` (columnas NOT NULL; los envían
  `FORM_ONAFTERINSERTRECORD`/`FORM_ONAFTERUPDATERECORD` a `grabarBienesUsoWeb` cuando el panel NIF
  oculto quedó vacío)

#### Scenario: Modificación de bien de uso en una base sin NIF
- **WHEN** `BUUSANIF` vale 0 y el usuario abre y guarda un bien de uso existente sin datos NIF
- **THEN** el panel NIF no se ve y `FORM_ONBEFOREUPDATERECORD` completa el guardado sin pedir datos NIF

#### Scenario: Base con NIF o sin la macro
- **WHEN** `BUUSANIF` vale 1 o no existe en `CONFIGURACION_GENERAL`, y el usuario guarda un bien de
  uso sin `vida_util_nif`
- **THEN** el panel NIF se muestra y `verificarCampos` muestra "Debe cargar la vida util para el bien
  de uso correspondiente a Normas Internacionales." y cancela el guardado, como hasta ahora

### Requirement: Grabado del empleado responsable
Al dar de alta (`FORM_ONAFTERINSERTRECORD`) y al modificar (`FORM_ONAFTERUPDATERECORD`) un artículo de
agrupación `Bienes de uso`, el sistema SHALL enviar el valor del control `empleado` como
`COD_EMPLEADO_RESPONSABLE` al webservice `grabarBienesUsoWeb`. Si no hay empleado elegido, el
parámetro MUST omitirse (no se envía `null` explícito).

#### Scenario: Alta con empleado elegido
- **WHEN** el usuario da de alta un bien de uso eligiendo un empleado en `empleado`
- **THEN** `BIENES_USO.COD_EMPLEADO_RESPONSABLE` queda con el `COD_EMPLEADO` elegido y, al reabrir el
  bien, `cargarDatosArticuloBienDeUso` lo muestra seleccionado en `empleado`

#### Scenario: Modificación conserva o cambia el empleado
- **WHEN** el usuario abre un bien de uso con empleado responsable cargado y lo guarda (cambiando o
  no el empleado)
- **THEN** `BIENES_USO.COD_EMPLEADO_RESPONSABLE` queda con el empleado que muestra el combo, sin
  quedar en `NULL`

### Requirement: Valor Original desde el precio de compra
En la agrupación `Bienes de uso`, el control `valor_original` SHALL mostrar
`ARTICULOS.PRECIO_COMPRA`: al abrir un bien existente (`FORM_ONLOADRECORD`/
`cargarDatosArticuloBienDeUso`) y al cambiar `precio_compra` durante la carga. El sistema MUST NOT
forzar `valor_original` a 0 al abrir el registro ni en `verificarCampos`. `valor_original` es solo
de visualización: no se persiste en ninguna columna nueva.

#### Scenario: Abrir un bien de uso existente
- **WHEN** el usuario abre un bien de uso cuyo `ARTICULOS.PRECIO_COMPRA` es mayor que 0
- **THEN** `valor_original` muestra ese mismo importe

#### Scenario: Guardar no pone el Valor Original en cero
- **WHEN** el usuario guarda un bien de uso con precio de compra cargado
- **THEN** después de `verificarCampos` `valor_original` sigue mostrando el precio de compra

### Requirement: Valor Residual automático en el alta según BUPORCRES
El sistema SHALL leer la macro `BUPORCRES` (porcentaje, `VALOR_NUMERICO`) vía
`PROC_GET_CONFIG_BIENES_USO`, que devuelve `PORC_VALOR_RESIDUAL` y
`VALOR_RESIDUAL = P_PRECIO_COMPRA * PORC_VALOR_RESIDUAL / 100` redondeado a 2 decimales. Si hay
porcentaje configurado (mayor que 0), en el **alta** de un artículo de agrupación `Bienes de uso`
el control `valor_residual` MUST completarse con ese `VALOR_RESIDUAL`, recalcularse cada vez que
cambia `precio_compra`, quedar deshabilitado para edición y persistirse en
`ARTICULOS.VALOR_RESIDUAL`. En la modificación de un bien existente, `valor_residual` MUST mostrar
el valor grabado sin recalcularlo y mantiene su comportamiento actual. Sin porcentaje configurado
(macro inexistente, `NULL` o 0), `valor_residual` se comporta como hasta ahora en el alta.

#### Scenario: Alta con 1 % configurado
- **WHEN** `BUPORCRES` vale 1 y el usuario da de alta un bien de uso con `precio_compra` 156331.61
- **THEN** `valor_residual` muestra 1563.32, no se puede editar, y al guardar
  `ARTICULOS.VALOR_RESIDUAL` queda en 1563.32

#### Scenario: Cambio de precio durante el alta
- **WHEN** `BUPORCRES` vale 1, el usuario carga `precio_compra` 1000 y luego lo cambia a 2000 antes
  de guardar
- **THEN** `valor_residual` pasa de 10.00 a 20.00

#### Scenario: Bien de uso existente conserva su residual
- **WHEN** `BUPORCRES` vale 1 y el usuario abre y guarda un bien de uso existente cuyo
  `ARTICULOS.VALOR_RESIDUAL` no es el 1 % de su precio
- **THEN** `valor_residual` muestra el valor grabado y, si el usuario no lo cambia, se conserva

#### Scenario: Base sin porcentaje configurado
- **WHEN** `BUPORCRES` no existe o vale `NULL`/0 y el usuario da de alta un bien de uso
- **THEN** `valor_residual` inicia en 0, es editable y no se recalcula al cambiar el precio

### Requirement: Otras agrupaciones sin cambios
Los artículos de agrupación `Bienes de cambio`, `Servicios` e `Insumos` MUST NOT cambiar de
comportamiento por este change: no consultan `PROC_GET_CONFIG_BIENES_USO` al guardar ni ven
alterados sus validaciones o controles.

#### Scenario: Alta de un bien de cambio
- **WHEN** el usuario da de alta un artículo de agrupación `Bienes de cambio`
- **THEN** las validaciones de `verificarCampos` y el grabado con `grabarBienesCambio` son los mismos
  que antes del change
