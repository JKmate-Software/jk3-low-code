## Context

Ver proposal.md (Why). Estado actual relevante:

```
FRAME_PROSPECTO_GuardarCliente (JS)
  |  defaults PRJ_PY_JDPAZ: comercializadora 2001454, categoría 16, resultado 5
  |  fechas con moment().format("YYYY-MM-DD hh:mm:ss")  <- 12 horas
  v
setProspeccionMovilB_2 -> MM_PROC_SET_PROSPECCION_MOVILB2
  |  alta/actualización PROSPECTOS + DOMICILIOS
  |  defaults CRM_CAT / CRM_ASIP (recién acá, después de grabar el prospecto)
  |  INSERT PROSPECTACION_MOVIL (MENSAJE = observación)  <- de acá lee el detalle del CRM
  v
PROC_SET_MENSAJE_RECLAMO_MOVIL
  |  categoría NULL -> no graba nada, RESULTADO NULL
  |  EVENTOS (descripción = observación) si categoría y resultado lo piden
  |  MENSAJES_CLIENTES (MENSAJE = observación)          <- lo que pide sacar el ticket
  |  RECLAMOS + DET_RECLAMOS_CLIENTES (COD_MENSAJE_CLIENTE NOT NULL + FK)
```

Datos de `jardines-paraguay-test`: no existe ninguna macro `CRM_*`; la categoría 16 es "PROSPECTO"; desde junio hay 860 prospecciones entre la 1 y las 5 h y prácticamente ninguna entre las 13 y las 23 h (efecto del formato de 12 horas).

## Goals / Non-Goals

**Goals:**
- Que la observación no llegue a `MENSAJES_CLIENTES` sin romper reclamos, resultados de gestión, estadísticas ni el detalle del CRM.
- Que los valores por defecto salgan de la configuración de cada base y que su falta se informe en lugar de perder la gestión en silencio.

**Non-Goals:**
- Atomicidad completa del SP (deshacer todo si falla el registro del mensaje, por ejemplo usuario sin agenda): queda para otra tarea.
- Cambiar el comportamiento de `MM_PROC_SET_PROSPECCION_MOVIL` y `MOVILB` más allá del texto del mensaje.

## Decisions

### D1. Mantener la fila de MENSAJES_CLIENTES y cambiar solo su texto
`DET_RECLAMOS_CLIENTES.COD_MENSAJE_CLIENTE` es NOT NULL con FK, y `PROC_PROSPECTOS_X_VEND_CAMP` (webservice `buscarProspOrdenadoFechaRegistro`) saca el resultado de la gestión de ese detalle. Por eso la fila se sigue grabando y solo cambia `MENSAJE`.
- Alternativa descartada: no grabar fila ni reclamo. Pierde el resultado de las gestiones y obliga a revisar 6 SPs del CRM, para todos los clientes.
- Alternativa descartada: ocultar la fila en la pantalla de mensajes. Depende de identificar y tocar esa pantalla, y la observación seguiría grabada.
- Texto: `<CAT_MENSAJE.CATEGORIA> - <RESULTADOS_RECLAMOS.DESCRIPCION>`, el mismo formato que ya usa el SP para el título del evento. `MENSAJE` es NOT NULL, así que hay respaldo: solo la categoría y, si no, "Gestión CRM".

### D2. El cambio de texto va en PROC_SET_MENSAJE_RECLAMO_MOVIL, para todos los clientes
El desarrollador confirmó que aplica a todos. Ponerlo en el SP compartido cubre los tres llamadores (incluida la app móvil, si llama a `MOVIL`/`MOVILB`) sin agregar parámetros ni configuración.

### D3. Defaults antes de grabar y validación en MM_PROC_SET_PROSPECCION_MOVILB2
La lectura de `CRM_CAT`/`CRM_ASIP` se mueve antes del alta o actualización del prospecto, y se suma `CRM_COMERC`. Si falta la categoría o el resultado, el SP sale con `SALIDA` = -1 antes de escribir, con el mismo patrón que ya usa para el cliente de prospección inexistente. Así la nueva validación no deja datos a medias.
- Sin resultado, hoy el SP ya fallaba (excepción por el NOT NULL de `DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO`); ahora el mensaje es claro.
- Se mantiene el contrato legado `SALIDA`/`MENSAJE_SALIDA` y la firma (convención firebird-conventions: no cambiar el contrato de un SP existente).

### D4. Comercializadora por macro CRM_COMERC, no NULL
Si `PROSPECTACION_MOVIL.COD_COMERCIALIZADORA` queda NULL, `PROC_PROSPECTOS_X_VEND_CAMP` (INNER JOIN `ENTIDADES` sobre la última prospección del prospecto) no trae la fila y el `SELECT FIRST 1 ... INTO` deja las variables con los datos del prospecto anterior. Guardar solo datos del prospecto crea justamente esa última fila. La macro evita ese efecto en Jardín de la Paz; donde no se configure, queda NULL, como hoy en los clientes sin default en el JS.

### D5. JS: comentar, no borrar
Por la convención jk3-javascript-conventions, las tres líneas de `PRJ_PY_JDPAZ` se comentan con fecha y nombre del change (sin firmas personales). Las de `PRJ_ROVIEDO` no se tocan: el formulario es único para todos los clientes. `hh` pasa a `HH` en `fecha_hora` y `fecha_hora_agenda1`.

### D6. Scripts en db-scripts/crm_agenda
Los SPs son compartidos; los cambios anteriores de `MM_PROC_SET_PROSPECCION_MOVILB2` (`dm-ticket-75441-prospecto-update-coalesce`, `dm-prospecto-alta-unica-movilb2`) dejaron sus scripts y respaldos en `db-scripts/crm_agenda/`, y la capability del SP vive en `crm_agenda/`. Se sigue ahí para mantener la historia del objeto en un solo lugar.

## Risks / Trade-offs

- [Bases sin `CRM_CAT`/`CRM_ASIP` (por ejemplo, Jardín de la Paz hoy)] -> Si se pasa el JS sin cargar las macros, guardar solo datos del prospecto (con el bloque de evento oculto) devuelve error. Mitigación: cargar `CRM_CAT` = 16, `CRM_ASIP` = 5 y `CRM_COMERC` = 2001454 en esa base antes o junto con el pase (ver Migration Plan). El error es explícito, no una pérdida silenciosa.
- [Cambio visible para todos los clientes] -> Las gestiones nuevas del CRM dejan de mostrar la observación en mensajes del cliente en todas las bases. Es lo acordado; la observación sigue en el detalle del CRM y en el evento.
- [Otros lectores de `MENSAJES_CLIENTES.MENSAJE`] -> Algún reporte o pantalla fuera de JK3 que muestre la observación desde esa tabla pasa a ver "categoría - resultado". `PROC_GET_DETALLES_PROSP_MOVIL` lee de `PROSPECTACION_MOVIL`; `PROC_PROSPECTOS_X_VEND_CAMP` también.
- [Atomicidad] -> Usuario sin agenda: el prospecto y la prospección siguen quedando grabados con `SALIDA` = -1, igual que hoy. Fuera de alcance (grupo 2 de la tarea).
- [Horas ya grabadas] -> No se corrigen: no se puede distinguir 03:00 de 15:00.

## Migration Plan

1. DESARROLLO: respaldos en `rollback/`, luego aplicar `01`, `02` y `03` en ese orden (`jkmate-apply`, con confirmación).
2. Editar `FORM_SCRIPTS` del frame (formulario tomado), compilar y probar.
3. Pase a Jardín de la Paz (lo hace el desarrollador, fuera de `db-scripts/`): los SPs viajan por la migración al archivar; antes de actualizar el formulario, cargar en `CONFIGURACION_GENERAL` las macros `CRM_CAT` = 16, `CRM_ASIP` = 5 y `CRM_COMERC` = 2001454 (en `jardines-paraguay-test` no existe ninguna; hay que insertarlas, no actualizarlas).
4. Rollback: reaplicar los scripts de `rollback/` y descomentar las tres líneas de `PRJ_PY_JDPAZ`. La macro `CRM_COMERC` puede quedar (sin valor no tiene efecto).
