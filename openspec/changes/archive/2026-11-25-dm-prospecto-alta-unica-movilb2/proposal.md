## Why

`MM_PROC_SET_PROSPECCION_MOVILB2` (webservice `setProspeccionMovilB_2`) tiene dos copias del alta de prospecto (`DOMICILIOS` + `PROSPECTOS`) que no coinciden. El alta del primer bloque (cliente de prospección, `COD_CLIENTE_FIREBIRD` = 0) carga `APELLIDO_MATERNO`. El del segundo bloque solo corre cuando el cliente ya existe y `COD_PROSPECTO` = 0, y ese no lo carga y arma `NOMBRE` sin apellido materno ni recorte a 100. Por eso los prospectos de clientes existentes quedan con datos distintos a los de prospección: en DESARROLLO, ninguno de los 23 prospectos de clientes existentes tiene apellido materno.

El reclamo original decía que con ambos códigos en 0 se duplicaban prospecto y domicilio, pero no se confirmó: el primer bloque asigna `COD_PROSPECTO`, así que el segundo pasa a la rama de actualización. Los 29 pares de prospectos repetidos que hay en DESARROLLO tienen un evento cada uno, o sea que vienen de dos llamadas distintas al SP y no de una sola.

## What Changes

- `MM_PROC_SET_PROSPECCION_MOVILB2`: el primer bloque (`COD_CLIENTE_FIREBIRD` = 0) **solo** resuelve el cliente de prospección (`CLIENTES` con `COD_CAT_CLIENTE` = 2000000) y ya no inserta `DOMICILIOS` ni `PROSPECTOS`.
- Alta y actualización de un prospecto quedan en **un único** `IF` (`COD_PROSPECTO` vacío o informado), ubicado **antes** del `INSERT` en `PROSPECTACION_MOVIL`. Esa tabla tiene la FK `FK_PROSPECTACION_MOVIL9` hacia `PROSPECTOS`, así que necesita un `COD_PROSPECTO` válido. La rama de actualización no cambia.
- El alta vale para cualquier cliente. Carga `APELLIDO_MATERNO` y compone `NOMBRE` igual que la actualización: `<APELLIDO_SOLO> <APELLIDO_MATERNO>, <NOMBRE_SOLO>`, con el materno solo si tiene texto y recortado a 100.
- Alta con cliente de prospección: el resultado final no cambia. Hoy la actualización posterior ya deja `NOMBRE` con esa fórmula. Lo único nuevo es que un nombre compuesto de más de 100 caracteres se recorta en lugar de fallar.
- Alta con cliente existente: ahora guarda el apellido materno y `NOMBRE` con el mismo formato. Además, si `COD_PROSPECTO` llega en 0 (no NULL), hoy la llamada falla por `FK_PROSPECTACION_MOVIL9`. Con el cambio, da de alta el prospecto.
- **Cliente de prospección inexistente**: si llega sin cliente y no hay ningún `CLIENTES` con `COD_CAT_CLIENTE` = 2000000, el SP devuelve `SALIDA` = -1 con el motivo en `MENSAJE_SALIDA` y no graba nada. Hoy crea el prospecto y la prospección sin cliente y no avisa. La elección del cliente cuando sí existe no cambia.
- Misma firma: 36 parámetros de entrada y salida `COD_PROSPECTACION_MOVIL`/`SALIDA`/`MENSAJE_SALIDA`. Se mantiene el contrato legado `SALIDA`/`MENSAJE_SALIDA`.
- Fuera de alcance:
  - Prospectos repetidos por doble llamada desde la app y la limpieza de los 29 pares.
  - Completar el apellido materno de los prospectos ya creados.
  - El pase a bases de clientes.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `crm_agenda/actualizacion-prospecto-al-guardar-evento`: se agrega el requirement "Cliente de prospección inexistente". Además, el requirement "Contrato del webservice sin cambios" decía que el alta de prospecto nuevo se comportaba igual que antes. Pasa a definir un alta única con apellido materno y `NOMBRE` compuesto, sin importar el cliente.

## Impact

- **Código/formularios afectados**: ningún formulario cambia código. El webservice `setProspeccionMovilB_2` mantiene su SSQL y sus parámetros. Consumidores según `JKMT_DONDE_SE_USA`, todos de **riesgo MEDIO** (solo cambia lógica interna, con la misma firma):
  - `abm/crm_agenda` (riesgo MEDIO): `CONTROL_FORM_112332205` y `CONTROL_FORM_112332254` (click).
  - `abm/frame_editar_prospecto_crm` (riesgo MEDIO): `FORM_SCRIPTS`. Es el alta de prospecto nuevo con cliente de prospección.
  - `abm/crm_clientes` (riesgo MEDIO): `AGE_bGuardar`. Probable llamador con cliente existente, que es el caso que cambia.
  - `abm/crm_calendario_prospeccion`, `abm/crm_prospeccion_nuevo`, `abm/crm_prospectacion` (riesgo MEDIO): `FORM_SCRIPTS`.
  - `abm/crm_datos_cliente`, `abm/crm_inicio`, `abm/widget_cotizar_producto` (riesgo MEDIO): webservice linkeado.
- **Tools MCP para cambio estructural**: ninguna.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE MM_PROC_SET_PROSPECCION_MOVILB2` (`db-scripts/crm_agenda/pendientes/mm-proc-set-prospeccion-movilb2-alta-unica.sql`), con respaldo previo en `db-scripts/crm_agenda/rollback/`. Sin cambios de esquema.
- **Dependencias nuevas**: ninguna.
