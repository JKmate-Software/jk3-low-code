**Ticket JKmate:** #75441 -- ACTUALIZAR FORMULARIO CRM_AGENDA (Jardín de la Paz - Asunción)

## Why

En Jardines Paraguay, guardar cambios de un evento desde `abm/crm_agenda` (botón "GUARDAR CAMBIOS", `CONTROL_FORM_112332205`) falla con `validation error for column "PROSPECTOS"."NOMBRE", value "*** null ***" At procedure 'MM_PROC_SET_PROSPECCION_MOVILB2' line: 264`: el botón manda `COD_PROSPECTO` sin `NOMBRE_SOLO`/`APELLIDO_SOLO`, y el `UPDATE PROSPECTOS` de la rama "prospecto existente" pisa todos los campos con lo recibido (si `NOMBRE` admitiera NULL, borraría además teléfono, email, documento, fecha de nacimiento y CUIT). En DESARROLLO ese `UPDATE` está comentado (sin rastro de quién ni por qué), lo que evita el error pero hace que el modal de `abm/frame_editar_prospecto_crm` deje de guardar las correcciones de datos de un prospecto existente. Además, en ambas bases el `UPDATE DOMICILIOS` de esa misma rama borra la dirección cuando el llamador no la manda (caso de `crm_agenda`).

## What Changes

- `MM_PROC_SET_PROSPECCION_MOVILB2`, rama "prospecto existente" (`COD_PROSPECTO` informado): se reactiva el `UPDATE PROSPECTOS` con **actualización parcial**: cada campo toma el valor recibido solo si no es NULL (`COALESCE(:PARAM, P.CAMPO)`); `NOMBRE` se recompone como `<APELLIDO_SOLO> <APELLIDO_MATERNO>, <NOMBRE_SOLO>` con los valores resultantes (materno solo si tiene texto, recortado a 100) y, si aun así quedara NULL, conserva el actual.
- Se **quita** `COD_VENDEDOR` de ese `UPDATE`: guardar un evento ya no reasigna el prospecto al vendedor del usuario logueado. **BREAKING** respecto de lo que hace hoy Jardines (cuando el `UPDATE` no falla, reasigna).
- `UPDATE DOMICILIOS` de esa rama: la dirección solo se actualiza si viene informada (`COALESCE(:DOMICILIO, D.DIRECCION)`).
- Sin cambio de firma ni de contrato de salida (`COD_PROSPECTACION_MOVIL`, `SALIDA`, `MENSAJE_SALIDA`).
- `abm/frame_editar_prospecto_crm`, `FORM_SCRIPTS`: el mensaje de la validación de fecha de agenda pasa de "Debe indicar el pilar de prospección del prospecto" (copiado por error) a "Debe indicar la fecha de agenda del evento". **Ya aplicado en DESARROLLO** (versión de evento 172984, compilado) antes de este change.
- Pase a Jardines Paraguay (manual, por el desarrollador): el SP nuevo, el frame `111741600` (2 títulos + `FORM_SCRIPTS`) y `abm/crm_agenda` `112335117` (previa comparación contra `jardines-paraguay-test`).

## Capabilities

### New Capabilities
- `crm_agenda/actualizacion-prospecto-al-guardar-evento`: qué datos del prospecto existente se actualizan (y cuáles no) al guardar un evento por `setProspeccionMovilB_2`, desde la agenda o desde el frame de edición de prospecto.
- `frame_editar_prospecto_crm/validacion-fecha-agenda`: obligatoriedad de la fecha de agenda en el modal del frame y su mensaje.

### Modified Capabilities
(ninguna: `frame_editar_prospecto_crm/obligatoriedad-apellido-materno-por-prj` no cambia)

## Impact

- **Código/formularios afectados**:
  - `JK3-ADA/Forms/111741600-frame_editar_prospecto_crm/eventos/111741600-FORM_SCRIPTS.js` (mensaje; ya editado).
  - `abm/crm_agenda` (112335117): sin cambios de código en DESARROLLO; solo se compara y se pasa a Jardines.
- **Tools MCP para cambio estructural**: ninguna en DESARROLLO (el mensaje se editó en el `.js` de un evento existente + `compilar_y_previsualizar`).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE MM_PROC_SET_PROSPECCION_MOVILB2` (misma firma) en `db-scripts/crm_agenda/pendientes/mm-proc-set-prospeccion-movilb2-update-coalesce.sql`, con respaldo previo en `db-scripts/crm_agenda/rollback/`. Sin cambios de esquema de tablas.
- **Consumidores del SP** (`JKMT_DONDE_SE_USA`, vía webservice `setProspeccionMovilB_2`). Tipo de cambio: lógica interna, misma firma, riesgo **MEDIO** para todos:
  - `abm/crm_agenda` (riesgo MEDIO): `CONTROL_FORM_112332205_CLICK` y `CONTROL_FORM_112332254_CLICK`; deja de borrar dirección y deja de reasignar vendedor; en Jardines deja de dar el error del ticket.
  - `abm/frame_editar_prospecto_crm` (riesgo MEDIO): `FORM_SCRIPTS`; vuelve a persistir las ediciones de un prospecto existente (en DESARROLLO hoy no las persiste).
  - `abm/crm_calendario_prospeccion`, `abm/crm_prospeccion_nuevo`, `abm/crm_prospectacion`, `abm/crm_clientes` (`AGE_bGuardar_CLICK`), `abm/crm_datos_cliente`, `abm/crm_inicio`, `abm/widget_cotizar_producto` (riesgo MEDIO): si mandan `COD_PROSPECTO` con datos, esos datos vuelven a guardarse en `PROSPECTOS`; si los mandan vacíos (NULL), ya no pisan lo existente.
- **Dependencias nuevas**: ninguna en `dependencias/dependencias.json`.
