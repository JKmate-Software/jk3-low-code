## Context

`MM_PROC_SET_PROSPECCION_MOVILB2` (webservice `setProspeccionMovilB_2`) tiene dos ramas: prospecto nuevo (`COD_PROSPECTO` vacío: inserta domicilio y prospecto) y prospecto existente (actualiza domicilio y, en Jardines, hace `UPDATE PROSPECTOS` de todos los campos). Estado por base, verificado el 2026-11-20:

| | Jardines Paraguay (`jardines-paraguay-test`) | DESARROLLO |
|---|---|---|
| `UPDATE PROSPECTOS` (rama existente) | activo, pisa todo con lo recibido (incluye `COD_VENDEDOR`) | comentado (`/* ... */`), sin rastro de autor |
| `UPDATE DOMICILIOS SET DIRECCION = :DOMICILIO` | activo, sin protección de NULL | ídem |
| Resto del SP | igual (salvo espacios) | igual |

`PROSPECTOS.NOMBRE` es `NOT NULL`; el resto de las columnas del `UPDATE` admite NULL. La línea 264 del error del ticket coincide con el `UPDATE PROSPECTOS` (línea 220 del cuerpo + 44 de cabecera: 36 parámetros de entrada, 3 de salida, aperturas/cierres y `AS`).

## Goals / Non-Goals

**Goals:**
- Un único SP que funcione para los dos tipos de llamador: los que mandan datos completos (frame) y los que mandan solo el evento (`crm_agenda`).
- Misma firma y contrato de salida, para no tocar los 9 formularios consumidores.

**Non-Goals:**
- Cambiar el JS de `crm_agenda` para que mande nombre/apellido (resolvería el error, pero la protección debe estar en el SP para todos los llamadores).
- Migrar el SP al contrato `RESULTADO`/`MENSAJE_ERROR` ni renombrarlo: es legado y cambiar el contrato sería riesgo ALTO para los 9 consumidores.
- Tocar la rama de prospecto nuevo.

## Decisions

- **`COALESCE(:PARAM, P.CAMPO)` por campo en el `UPDATE PROSPECTOS`** en vez de dejarlo comentado: comentado arregla `crm_agenda` pero el frame pierde las ediciones de prospectos existentes. Alternativa descartada: rearmar el `UPDATE` con `IF` por campo (más largo, mismo efecto).
- **`FECHA_NACIMIENTO` con `CAST(:FECHA_NACIMIENTO AS DATE)`**: la columna es `DATE` (`T_FECHA`) y el parámetro `TIMESTAMP`; Firebird 3 rechaza `COALESCE(TIMESTAMP, DATE)` ("Datatypes are not comparable in expression COALESCE", primer intento de aplicación, 2026-11-20). El `CAST` equivale a la asignación implícita del `UPDATE` original (descarta la hora).
- **Cadena vacía no es NULL**: `COALESCE` solo protege NULL; el frame manda `""` cuando el usuario vacía un campo opcional y eso debe persistir. `crm_agenda` no manda esos parámetros (llegan NULL vía `undefined`), así que queda protegido.
- **`NOMBRE` = `<APELLIDO_SOLO> <APELLIDO_MATERNO>, <NOMBRE_SOLO>`** (pedido del desarrollador, 2026-11-20), recompuesto con los valores finales: `COALESCE(SUBSTRING(ap || COALESCE(' ' || NULLIF(TRIM(am), ''), '') || ', ' || nom FROM 1 FOR 100), P.NOMBRE)`. El `NULLIF(TRIM(...))` evita el espacio sobrante cuando el materno está vacío o NULL; el `SUBSTRING` a 100 evita el error de truncamiento (`PROSPECTOS.NOMBRE` es `VARCHAR(100)` y la composición puede llegar a 35+1+35+2+65 = 138; ya la fórmula anterior podía llegar a 102); el `COALESCE` externo cubre prospectos viejos con `NOMBRE_SOLO`/`APELLIDO_SOLO` en NULL. Expresión probada con `SELECT ... FROM RDB$DATABASE` en DESARROLLO. Solo aplica al `UPDATE`: los `INSERT` de prospecto nuevo siguen con `<APELLIDO_SOLO>, <NOMBRE_SOLO>` (fuera de alcance).
- **Se quita `COD_VENDEDOR` del `UPDATE`** (decisión del desarrollador, 2026-11-20): los llamadores mandan el vendedor del usuario logueado, así que guardar un evento reasignaba el prospecto.
- **`COD_DOMICILIO = :COD_DOMICILIO`** se mantiene: en esa rama la variable ya quedó resuelta (domicilio existente o recién creado), nunca NULL.
- **`DOMICILIOS.DIRECCION = COALESCE(:DOMICILIO, D.DIRECCION)`**: mismo criterio que los campos del prospecto.
- **Comentario de encabezado** (`Nombre`/`Descripción`/`Última modificación`) agregado al cuerpo, según convención; solo ASCII (el trigger `DDL_AUDITAR_DB` aborta el DDL con caracteres fuera de `ISO8859_1`).
- **Script en `db-scripts/crm_agenda/`**: el SP es compartido; se ubica en el formulario del ticket.

## Risks / Trade-offs

- [Un llamador que hoy manda NULL a propósito para "borrar" un dato deja de poder hacerlo] → Ninguno de los 9 consumidores relevados borra datos personales mandando NULL; el borrado explícito del frame usa `""`.
- [Algún llamador fuera de `JKMT_DONDE_SE_USA` (búsqueda por texto, solo última versión de eventos) o la app móvil depende de la reasignación de vendedor] → Se documenta como BREAKING en `proposal.md`; probar los consumidores principales antes del pase.
- [Jardines cambia dos comportamientos a la vez: deja de fallar y deja de reasignar vendedor] → Avisar al cliente en el ticket al publicar.
- [El SP de Jardines difiere del de DESARROLLO solo en espacios y el comentario; el `CREATE OR ALTER` lo reemplaza completo] → Rollback de Jardines: el desarrollador extrae su DDL antes del pase (task manual).

## Migration Plan

1. DESARROLLO: respaldo (`rollback/`) y aplicación del script con confirmación (`jkmate-apply`).
2. Prueba en DESARROLLO de `crm_agenda` y del frame.
3. Jardines Paraguay (manual, desarrollador): respaldar el SP vigente allá, aplicar el SP nuevo (por la migración del repositorio central al archivar, o a mano), pasar el frame y `crm_agenda` con su mecanismo habitual, y verificar el caso del ticket.
4. Rollback: re-ejecutar `rollback/mm-proc-set-prospeccion-movilb2-update-coalesce-rollback.sql` (DESARROLLO) o el respaldo propio de Jardines.
