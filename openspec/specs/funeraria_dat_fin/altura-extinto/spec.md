# funeraria_dat_fin/altura-extinto Specification

## Purpose

Permitir registrar y consultar la altura (en centímetros) de un extinto en la ficha de datos
finales del formulario `abm/funeraria_dat_fin`, junto a los demás datos físicos (Peso, Complexión).

## Requirements

### Requirement: Mostrar y editar la altura del extinto en la ficha
El formulario `abm/funeraria_dat_fin` SHALL mostrar un control "Altura" en la sección
"Condiciones físicas y sociales" (`CONTROL_FORM_1123459`), ubicado entre el control Peso (`txtPes`)
y el control Complexión (`ddlCom`).

#### Scenario: Ficha de un extinto con altura ya cargada en base
- **WHEN** se abre la ficha de un extinto cuyo `EXTINTOS.ALTURA_CM` tiene un valor cargado
- **THEN** el control Altura del formulario `abm/funeraria_dat_fin` muestra ese valor

#### Scenario: Ficha de un extinto sin altura cargada
- **WHEN** se abre la ficha de un extinto cuyo `EXTINTOS.ALTURA_CM` es `NULL`
- **THEN** el control Altura del formulario `abm/funeraria_dat_fin` se muestra vacío

### Requirement: Persistir la altura al grabar la ficha
El webservice `Insertar_Ext_Ficha` (`PROC_AM_EXTINTOS_FICHA`) SHALL aceptar la altura como
parámetro de entrada y persistirla en `EXTINTOS.ALTURA_CM`, tanto en alta como en modificación.

#### Scenario: Alta de un extinto con altura cargada
- **WHEN** se crea un extinto nuevo desde `abm/funeraria_dat_fin` con un valor cargado en el
  control Altura
- **THEN** el `INSERT` ejecutado por `PROC_AM_EXTINTOS_FICHA` persiste ese valor en
  `EXTINTOS.ALTURA_CM`

#### Scenario: Modificación de un extinto existente cambiando la altura
- **WHEN** se modifica la ficha de un extinto existente y se cambia el valor del control Altura
- **THEN** el `UPDATE` ejecutado por `PROC_AM_EXTINTOS_FICHA` actualiza `EXTINTOS.ALTURA_CM` con el
  nuevo valor

#### Scenario: Grabado sin cargar altura
- **WHEN** se graba la ficha (alta o modificación) sin haber ingresado un valor en el control
  Altura
- **THEN** el parámetro de altura no se envía al webservice `Insertar_Ext_Ficha` y el resto de los
  campos de la ficha se graban normalmente

### Requirement: No afectar otros consumidores existentes de los procedures modificados
Los procedures `PROC_GET_DETALLE_EXT` y `PROC_AM_EXTINTOS_FICHA` SHALL seguir devolviendo/aceptando
todos los campos y parámetros que ya exponían antes de este change, sin renombrar ni quitar
ninguno.

#### Scenario: Otros formularios que leen PROC_GET_DETALLE_EXT siguen funcionando
- **WHEN** los formularios `abm/funeraria_parcelas`, `abm/pedido_placas` o `abm/funeraria_reg_civ`
  invocan `Get_Dat_Fin` o `Get_Detalle_Ext` (ambos sobre `PROC_GET_DETALLE_EXT`)
- **THEN** siguen recibiendo todos los campos que ya consumían, sin errores, más el nuevo campo
  `ALTURA_CM`
