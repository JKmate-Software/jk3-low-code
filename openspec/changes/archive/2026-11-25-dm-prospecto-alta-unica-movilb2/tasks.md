## 1. Respaldo previo (objeto existente)

- [x] 1.1 Extraer el `MM_PROC_SET_PROSPECCION_MOVILB2` vigente con `extract_ddl` (`jk3-DESARROLLO`, type `procedure`) y guardarlo en `db-scripts/crm_agenda/rollback/mm-proc-set-prospeccion-movilb2-alta-unica-rollback.sql`, con `SET TERM` y un encabezado que indique change y fecha. Compararlo contra `db-scripts/crm_agenda/aplicados/20261120-mm-proc-set-prospeccion-movilb2-update-coalesce.sql`, que es la base del script nuevo. Verificación: el cuerpo es igual salvo encabezado. Si difiere, rehacer `pendientes/mm-proc-set-prospeccion-movilb2-alta-unica.sql` sobre la versión vigente antes de seguir.

## 2. SP `MM_PROC_SET_PROSPECCION_MOVILB2` en DESARROLLO

- [x] 2.1 Aplicar `db-scripts/crm_agenda/pendientes/mm-proc-set-prospeccion-movilb2-alta-unica.sql` (`CREATE OR ALTER`, misma firma). El bloque de cliente solo resuelve el cliente de prospección. Hay un único `IF` alta/actualización antes del `INSERT` en `PROSPECTACION_MOVIL`, y el alta carga `APELLIDO_MATERNO` y `NOMBRE` compuesto recortado a 100. Verificación:
  - `RDB$PROCEDURE_SOURCE` contiene `NULLIF(TRIM(:APELLIDO_MATERNO), '')` y una sola vez `INSERT INTO PROSPECTOS`.
  - `POSITION('INSERT INTO PROSPECTOS' IN src) < POSITION('INSERT INTO PROSPECTACION_MOVIL' IN src)`.
  - `RDB$PROCEDURE_SOURCE` contiene `No existe el cliente de prospección` y no contiene `ORDER BY COD_CLIENTE`.
  - `RDB$PROCEDURE_PARAMETERS` sigue con 36 de entrada y 3 de salida.

## 3. Prueba en DESARROLLO

Antes de cada alta, anotar `GEN_ID(GEN_PROSPECTOS_COD, 0)` y `GEN_ID(GEN_DOMICILIOS, 0)`. Después, verificar que cada uno avanzó exactamente 1 y que `PROSPECTACION_MOVIL` del evento nuevo apunta al prospecto creado. Spec: `crm_agenda/actualizacion-prospecto-al-guardar-evento`.

- [x] 3.1 Alta con cliente de prospección desde `abm/frame_editar_prospecto_crm` (prospecto nuevo, con apellido materno). Verificación: un solo `PROSPECTOS` nuevo, con `COD_CLIENTE` del cliente de prospección (`COD_CAT_CLIENTE` = 2000000), `APELLIDO_MATERNO` cargado y `NOMBRE` = `<APELLIDO_SOLO> <APELLIDO_MATERNO>, <NOMBRE_SOLO>`. La respuesta trae `SALIDA` = 0.
  - Resultado (2026-11-25): el desarrollador cargó el prospecto "prueba jakemate argentina" desde el frame.
    - Se creó el prospecto 350 con `COD_CLIENTE` 2000000, `APELLIDO_MATERNO` = "argentina" y `NOMBRE` = "jakemate argentina, prueba", y el domicilio 1073817093.
    - Tiene una sola prospección, la 569, con `COD_CLIENTE_FIREBIRD` 2000000.
    - Los generadores avanzaron exactamente 1 cada uno: de 349 a 350, de 1073817092 a 1073817093 y de 568 a 569.
- [x] 3.2 Alta con cliente existente y `COD_PROSPECTO` NULL: llamada directa al SP por `firebird-desarrollo` con un `COD_CLIENTE_FIREBIRD` real, `APELLIDO_MATERNO` = "GOMEZ" y datos de prueba. Verificación: `PROSPECTOS` nuevo con ese `COD_CLIENTE`, `APELLIDO_MATERNO` = "GOMEZ" y `NOMBRE` con el materno. La llamada genera datos en DESARROLLO: el desarrollador confirma antes de ejecutarla y se anotan los códigos creados.
- [x] 3.3 Igual que 3.2 pero con `COD_PROSPECTO` = 0. Verificación: sin error de `FK_PROSPECTACION_MOVIL9`, un solo prospecto y un solo domicilio nuevos, y `SALIDA` = 0.
  - Resultado de 3.2 y 3.3 (2026-11-25, llamadas directas autorizadas por el desarrollador; cliente 16201; usuario y vendedor 1000000; grupo 1):
    - **3.2** (`COD_PROSPECTO` NULL, materno "GOMEZ"): `SALIDA` = 0 y `COD_PROSPECTACION_MOVIL` 567. Se creó el prospecto 348 con `NOMBRE` = "PRUEBADM GOMEZ, ALTA TRES DOS" y `APELLIDO_MATERNO` = "GOMEZ", y el domicilio 1073817091.
    - **3.3** (`COD_PROSPECTO` = 0, materno ''): `SALIDA` = 0 y `COD_PROSPECTACION_MOVIL` 568. Se creó el prospecto 349 con `NOMBRE` = "PRUEBADM, ALTA TRES TRES", sin espacio sobrante, y el domicilio 1073817092. Antes del cambio, este caso fallaba por la FK.
    - Generadores: cada llamada avanzó exactamente 1 en `GEN_PROSPECTOS_COD`, `GEN_DOMICILIOS` y `GEN_PROSPECTACION_MOVIL`. Cada prospecto tiene una sola prospección (con `COD_CLIENTE_FIREBIRD` 16201) y una fila en `GRUPOS_PROSPECTOS_CLIENTES`.
    - Un intento previo con `TIPO_DOCUMENTO` = 'DNI' falló por el dominio, por el dato de prueba y no por el cambio. Se revirtió sin dejar filas; solo avanzaron los generadores, a 347 y 1073817090.
    - Datos de prueba que quedan en DESARROLLO (identificables por `APELLIDO_SOLO` = 'PRUEBADM'): prospectos 348 y 349, domicilios 1073817091 y 1073817092, prospecciones 567 y 568, sus 2 filas de `GRUPOS_PROSPECTOS_CLIENTES` y lo que haya creado `PROC_SET_MENSAJE_RECLAMO_MOVIL`.
- [x] 3.4 Alta sin apellido materno (vacío) desde el frame. Verificación: `NOMBRE` = `<APELLIDO_SOLO>, <NOMBRE_SOLO>`, sin espacio sobrante.
  - Resultado (2026-11-25): el desarrollador cargó el prospecto "jorge lopez" desde el frame.
    - Se creó el prospecto 351 con `COD_CLIENTE` 2000000, `APELLIDO_MATERNO` = '' y `NOMBRE` = "lopez, jorge", sin espacio sobrante.
    - Tiene un solo domicilio, el 1073817094, y una sola prospección, la 570.
    - Los generadores avanzaron exactamente 1 cada uno.
- [x] 3.5 Prospecto existente: en `abm/crm_agenda`, "GUARDAR CAMBIOS" (`CONTROL_FORM_112332205`) sobre un evento con datos cargados. Verificación: guarda sin error y `NOMBRE`, apellidos, teléfonos, email, `COD_VENDEDOR` y `DOMICILIOS.DIRECCION` quedan iguales que antes. Es regresión de la spec vigente.
  - Resultado (2026-11-25): el desarrollador guardó cambios en `crm_agenda` sobre el prospecto 346 ("lopez perez, jorgesssss").
    - Se creó la prospección 571, con `COD_PROSPECTO` 346 y cliente 2000000. No se crearon prospectos ni domicilios: los generadores quedaron en 351 y 1073817094.
    - `NOMBRE`, `APELLIDO_MATERNO`, cliente y domicilio (1073817089) quedaron iguales que antes, según la consulta previa.
    - Celular, email, teléfono, documento, dirección y vendedor (1000000) no tenían foto previa. El desarrollador confirmó que no cambiaron.
- [x] 3.6 Alta desde `abm/crm_clientes` (`AGE_bGuardar`), si ese flujo permite agendar un evento para un cliente sin prospecto. Verificación: el prospecto creado tiene `APELLIDO_MATERNO`, si el formulario lo manda, y `NOMBRE` con el formato nuevo. Si el flujo no da de alta prospectos, anotarlo y dar la task por cumplida con esa observación.
  - Resultado (2026-11-25): el desarrollador dio de alta desde `crm_clientes` el prospecto nuevo "roberto gomez lopez".
    - Se creó el prospecto 352 con `APELLIDO_MATERNO` = "lopez" y `NOMBRE` = "gomez lopez, roberto". Tiene un solo domicilio, el 1073817095, y una sola prospección, la 573. Los generadores avanzaron exactamente 1 cada uno.
    - El prospecto quedó en el cliente **2000000**: `crm_clientes` da el alta sin cliente y usa el cliente de prospección, no un cliente existente. El caso de cliente existente quedó cubierto solo por las llamadas directas 3.2 y 3.3.
    - Antes de esto, el desarrollador había agendado desde `crm_clientes` sobre el prospecto 350 (prospección 572). No creó prospectos y el 350 quedó sin cambios.

- [x] 3.7 Cliente de prospección: en 3.1, verificar que `PROSPECTOS.COD_CLIENTE` = 2000000, igual que los prospectos anteriores. El caso sin cliente de prospección no se reproduce en DESARROLLO, porque habría que borrar o recategorizar clientes. Se verifica leyendo la rama en `RDB$PROCEDURE_SOURCE`: `SALIDA = -1`, `SUSPEND` y `EXIT` antes de cualquier `INSERT`. El desarrollador confirma esa lectura.
  - Resultado (2026-11-25): los prospectos 350 (3.1), 351 (3.4) y 352 (3.6) quedaron en el cliente 2000000, igual que los prospectos anteriores. El desarrollador confirmó la lectura de la rama de validación en el SP compilado.

## Testing automatizado (Playwright)

- `crm_agenda` y `frame_editar_prospecto_crm` ya están en `playwright/formularios.json`. Los cubre el smoke genérico (abre y responde), no el circuito de guardado: no hay spec nuevo que escribir. Comandos: `npm test -- -g "crm_agenda"` y `npm test -- -g "frame_editar_prospecto_crm"`.

## Verificación manual

- Las pruebas 3.1 a 3.6 requieren guardar eventos con datos reales y consultar la BD (el smoke no guarda). Cada una se confirma con la consulta indicada o con una captura del desarrollador.
