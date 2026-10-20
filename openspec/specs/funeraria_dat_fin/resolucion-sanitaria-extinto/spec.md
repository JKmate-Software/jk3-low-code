# resolucion-sanitaria-extinto Specification

## Purpose

Permitir registrar y consultar la Resolución Sanitaria asociada al certificado/acta de defunción
de un extinto, en la ficha de datos finales del formulario `abm/funeraria_dat_fin`, junto al resto
de los datos de certificado y acta de defunción.

## Requirements

### Requirement: Mostrar y editar la Resolución Sanitaria en la ficha
El formulario `abm/funeraria_dat_fin` SHALL mostrar un control "Resolución Sanitaria" (texto,
máximo 200 caracteres) en la sección "Datos de certificado y acta de defunción"
(`CONTROL_FORM_1123454`).

#### Scenario: Ficha de un extinto con Resolución Sanitaria ya cargada en base
- **WHEN** se abre la ficha de un extinto cuyo `EXTINTOS.RESOLUCION_SANITARIA` tiene un valor
  cargado
- **THEN** el control Resolución Sanitaria del formulario `abm/funeraria_dat_fin` muestra ese valor

#### Scenario: Ficha de un extinto sin Resolución Sanitaria cargada
- **WHEN** se abre la ficha de un extinto cuyo `EXTINTOS.RESOLUCION_SANITARIA` es `NULL`
- **THEN** el control Resolución Sanitaria del formulario `abm/funeraria_dat_fin` se muestra vacío

#### Scenario: Ingreso de un valor que excede el máximo permitido
- **WHEN** se intenta ingresar en el control Resolución Sanitaria un texto de más de 200 caracteres
- **THEN** el formulario no permite ingresar más de 200 caracteres en el control

### Requirement: Persistir la Resolución Sanitaria al grabar la ficha
El webservice `Insertar_Ext_Ficha` (`PROC_AM_EXTINTOS_FICHA`) SHALL aceptar la Resolución Sanitaria
como parámetro de entrada y persistirla en `EXTINTOS.RESOLUCION_SANITARIA`, tanto en alta como en
modificación.

#### Scenario: Alta de un extinto con Resolución Sanitaria cargada
- **WHEN** se crea un extinto nuevo desde `abm/funeraria_dat_fin` con un valor cargado en el
  control Resolución Sanitaria
- **THEN** el `INSERT` ejecutado por `PROC_AM_EXTINTOS_FICHA` persiste ese valor en
  `EXTINTOS.RESOLUCION_SANITARIA`

#### Scenario: Modificación de un extinto existente cambiando la Resolución Sanitaria
- **WHEN** se modifica la ficha de un extinto existente y se cambia el valor del control
  Resolución Sanitaria
- **THEN** el `UPDATE` ejecutado por `PROC_AM_EXTINTOS_FICHA` actualiza
  `EXTINTOS.RESOLUCION_SANITARIA` con el nuevo valor

#### Scenario: Grabado sin cargar Resolución Sanitaria
- **WHEN** se graba la ficha (alta o modificación) sin haber ingresado un valor en el control
  Resolución Sanitaria
- **THEN** el parámetro de Resolución Sanitaria no se envía al webservice `Insertar_Ext_Ficha` y el
  resto de los campos de la ficha se graban normalmente

### Requirement: No afectar otros consumidores existentes de los procedures modificados
Los procedures `PROC_GET_DETALLE_EXT` y `PROC_AM_EXTINTOS_FICHA` SHALL seguir devolviendo/aceptando
todos los campos y parámetros que ya exponían antes de este change, sin renombrar ni quitar
ninguno.

#### Scenario: Otros formularios que leen PROC_GET_DETALLE_EXT siguen funcionando
- **WHEN** otros formularios que invocan `Get_Dat_Fin` o `Get_Detalle_Ext` (ambos sobre
  `PROC_GET_DETALLE_EXT`) consultan la ficha de un extinto
- **THEN** siguen recibiendo todos los campos que ya consumían, sin errores, más el nuevo campo
  `RESOLUCION_SANITARIA`
