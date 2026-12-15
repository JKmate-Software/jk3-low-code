## Context

Estado de `MM_PROC_SET_PROSPECCION_MOVILB2` en DESARROLLO (versión del 2026-11-20, ticket 75441):

1. **Bloque 1** (`COALESCE(COD_CLIENTE_FIREBIRD, 0) = 0`): resuelve el cliente de prospección. Si además `COD_PROSPECTO` es 0, inserta `DOMICILIOS` y `PROSPECTOS` (con `APELLIDO_MATERNO` y `NOMBRE = APELLIDO_SOLO || ', ' || NOMBRE_SOLO`) y asigna `COD_PROSPECTO`.
2. `INSERT` en `PROSPECTACION_MOVIL` con el `COD_PROSPECTO` que haya en ese momento.
3. **Bloque 2**: si `COD_PROSPECTO` es 0, da otra vez de alta, esta vez sin `APELLIDO_MATERNO`. Si no, actualiza en parte con `COALESCE` y recompone `NOMBRE` con el materno, recortado a 100.

Restricciones verificadas en DESARROLLO:
- `FK_PROSPECTACION_MOVIL9`: `PROSPECTACION_MOVIL.COD_PROSPECTO` → `PROSPECTOS`, `RESTRICT`. No existe `PROSPECTOS` con código 0, así que la prospección solo se puede grabar con un `COD_PROSPECTO` existente o NULL.
- `PROSPECTOS.NOMBRE` es `NOT NULL`. `TR_PROSPECTOS_BI` solo asigna el código si llega NULL. No hay más triggers en `PROSPECTOS` ni en `PROSPECTACION_MOVIL`.

Consecuencias de ese estado:
- **Cliente de prospección**: el alta del bloque 1 corre antes del paso 2, la prospección se graba bien y el bloque 2 actualiza la fila recién creada. El `UPDATE` es redundante, pero deja `NOMBRE` con el materno.
- **Cliente existente y `COD_PROSPECTO` NULL**: la prospección se graba con NULL, el bloque 2 da de alta sin materno y la `UPDATE PROSPECTACION_MOVIL` del final completa el código.
- **Cliente existente y `COD_PROSPECTO` = 0**: el paso 2 graba 0 y **viola `FK_PROSPECTACION_MOVIL9`**, así que la llamada entera falla.

## Goals / Non-Goals

**Goals:**
- Una sola copia del alta de `DOMICILIOS`/`PROSPECTOS`, igual para cualquier cliente y para `COD_PROSPECTO` 0 o NULL.
- La misma fórmula de `NOMBRE` en el alta y en la actualización.

**Non-Goals:**
- Cambiar el contrato de salida (`SALIDA`/`MENSAJE_SALIDA`) o migrarlo a `RESULTADO`/`MENSAJE_ERROR`: sería riesgo ALTO para 9 consumidores.
- Evitar prospectos repetidos por llamadas dobles de la app (por ejemplo, buscar por documento antes de dar de alta).
- Cambiar el comportamiento cuando `APELLIDO_SOLO` o `NOMBRE_SOLO` llegan NULL. `NOMBRE` queda NULL y el `INSERT` falla por `NOT NULL`, igual que hoy: no se crea un prospecto sin nombre.

## Decisions

- **Un único `IF` alta/actualización, ubicado antes del `INSERT` en `PROSPECTACION_MOVIL`.** El bloque 1 queda solo para resolver el cliente. Inmediatamente después va el `IF (COALESCE(:COD_PROSPECTO, 0) = 0)`: el alta nueva en el `THEN` y, en el `ELSE`, la rama de actualización actual sin ningún cambio. El resto del SP queda igual: `PROSPECTACION_MOVIL`, `PROC_SET_MENSAJE_RECLAMO_MOVIL`, `GRUPOS_PROSPECTOS_CLIENTES` y la `UPDATE PROSPECTACION_MOVIL` final. Así, la prospección siempre se graba con un `COD_PROSPECTO` válido.
  - Alternativa descartada: sacar el alta del bloque 1 y dejar el bloque 2 donde está (después de `PROSPECTACION_MOVIL`). La prospección se grabaría con `COD_PROSPECTO` = 0 cuando el llamador manda 0, como hace hoy el frame de alta, y violaría `FK_PROSPECTACION_MOVIL9`. Sería romper el alta que hoy funciona.
  - Alternativa descartada: grabar la prospección con `NULLIF(:COD_PROSPECTO, 0)` y dejar el alta al final. Funciona, pero deja dos pasos donde alcanza uno.
  - Mover la actualización antes de la prospección no cambia nada: no lee `PROSPECTACION_MOVIL` ni `CONFIGURACION_GENERAL`.
- **Cliente existente con `COD_PROSPECTO` = 0 pasa a funcionar.** Antes fallaba por la FK. Ahora da de alta el prospecto igual que con NULL. Es un efecto buscado de unificar el alta y queda en la spec.
- **Cliente de prospección inexistente: `SALIDA` = -1 + `MENSAJE_SALIDA`, `SUSPEND` y `EXIT`.** Se valida en el bloque de cliente, antes de tocar cualquier tabla, así que no queda nada grabado a medias. Hoy `PROSPECTOS.COD_CLIENTE` admite NULL y el prospecto se crea sin cliente, sin aviso.
  - Alternativa descartada: una excepción `EX_*`. La convención la reserva para SPs privados, y los consumidores que ya leen `SALIDA` (el frame) mostrarían el error genérico del webservice en lugar del motivo.
  - **El `SELECT FIRST 1` queda sin `ORDER BY`, como está hoy.** En DESARROLLO hay 6 clientes con `COD_CAT_CLIENTE` = 2000000 (470093, 470101, 470103, 470121, 470444 y 2000000), y los 269 prospectos existentes están en el 2000000. Con `ORDER BY COD_CLIENTE` se pasaría a elegir el 470093, lo que cambiaría el cliente de los prospectos nuevos. No hay campo que marque cuál es "el" cliente de prospección. Fijar el criterio, por ejemplo `COD_CLIENTE = 2000000`, queda como pregunta abierta y no se resuelve en este change.
- **`NOMBRE` en el alta:** `SUBSTRING(:APELLIDO_SOLO || COALESCE(' ' || NULLIF(TRIM(:APELLIDO_MATERNO), ''), '') || ', ' || :NOMBRE_SOLO FROM 1 FOR 100)`. Es la expresión del `UPDATE`, pero tomando solo los parámetros porque no hay valor actual.
- **`FECHA_NACIMIENTO`:** en el `INSERT` se usa `CAST(:FECHA_NACIMIENTO AS DATE)`, igual que en el `UPDATE` (la columna es `T_FECHA`).
- **Convenciones:** se mantiene el contrato legado del SP, sin `WHEN ANY`, y se actualiza el encabezado (`Ultima modificacion`). Es un `CREATE OR ALTER` sobre la versión vigente.

## Risks / Trade-offs

- [Algún llamador dependía de que el prospecto de un cliente existente quedara sin apellido materno o con `NOMBRE` en el formato viejo] → El SP no devuelve `NOMBRE` (su salida es `COD_PROSPECTACION_MOVIL`/`SALIDA`/`MENSAJE_SALIDA`) y los listados lo leen de `PROSPECTOS`, donde ya conviven ambos formatos. Se prueba el alta con cliente existente.
- [Un llamador que hoy recibe el error de FK con cliente existente y `COD_PROSPECTO` = 0 pasa a crear prospectos] → Es lo esperado: el error no era un comportamiento buscado. No se confirmó que algún formulario llame así; queda cubierto por la prueba 3.3.
- [Un consumidor que no lee `SALIDA` muestra éxito aunque el SP no haya grabado nada] → El frame `111741600` (evento 172984) y el `1002011630` (evento 169037) leen `SALIDA` = -1 y muestran `MENSAJE_SALIDA`. El `100841106` (evento 137221) no la lee y siempre dice "Evento creado exitosamente". Solo pasa si falta el cliente de prospección, que hoy ya deja datos inconsistentes. Corregir ese consumidor queda fuera de este change.
- [Con varios clientes de prospección, `FIRST 1` sin orden no garantiza cuál elige] → Es el comportamiento actual y no cambia. En DESARROLLO siempre resultó el 2000000.
- [La versión vigente del SP cambió desde la última extracción] → La task de respaldo vuelve a extraer el DDL y lo compara con la base del script antes de aplicarlo.
- [Alta con cliente de prospección: antes un `NOMBRE` de más de 100 caracteres fallaba y ahora se recorta] → Es la mejora buscada y coincide con la regla de la actualización.

## Migration Plan

1. Respaldo con `extract_ddl` en `rollback/`.
2. `CREATE OR ALTER` en DESARROLLO (`jkmate-apply`, con confirmación).
3. Pruebas en DESARROLLO.
4. Pase a clientes: al archivar, por el repositorio central de migraciones. Fuera de este change.

## Open Questions

- ¿Cuál es el cliente de prospección cuando hay varios con `COD_CAT_CLIENTE` = 2000000? ¿Siempre el `COD_CLIENTE` = 2000000? Se puede resolver después sin cambiar este change.

Rollback: aplicar `db-scripts/crm_agenda/rollback/mm-proc-set-prospeccion-movilb2-alta-unica-rollback.sql`.
