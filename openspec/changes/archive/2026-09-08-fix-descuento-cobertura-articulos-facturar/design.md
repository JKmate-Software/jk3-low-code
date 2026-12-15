## Context

Ver `proposal.md` - Why para la motivación. Estado técnico relevante confirmado en el código y la
BD de esta instancia:

- `COBERTURAS_ARTICULOS_FACTURAR` (`COD_COBERTURA`, `COD_ARTICULO`, `MONTO NUMERIC(18,2)`,
  `DESCUENTO NUMERIC(18,2)`, PK compuesta `COD_COBERTURA + COD_ARTICULO`) ya tiene la columna
  `DESCUENTO` cargada -- el bug es que dos procedures la ignoran al sumar `MONTO`.
- `SERVICIO_SEPELIO_ENTIDADES` (tabla de `funeraria_cob_paq`) ya tiene su propia columna
  `DESCUENTO` (dominio `T_MONEDA`, nullable), separada de `MONTO_CUBRE` -- hoy sin usar en el insert.
  `CALL_CENTER_COBERTURAS` (tabla de `llamada_cob_paq`) **no** tiene ninguna columna de descuento,
  solo `MONTO_CUBRE` (confirmado por DDL en vivo) -- a diferencia de `SERVICIO_SEPELIO_ENTIDADES`.
- El procedure `LIST_COBERTURA_ART_A_FACTURAR` (usado desde facturación de servicios de sepelio) ya
  lee `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE` y `.DESCUENTO` **por separado** y recién los neta
  (`SEPCOB.MONTO_CUBRE - COALESCE(SEPCOB.DESCUENTO,0)`) al momento de facturar -- confirma que el
  modelo correcto es guardar los dos valores independientes en el insert, no netear ahí (netear ya en
  el insert duplicaría la resta cuando se factura).
- `PROC_INSERT_COBERTURA_X_CODIGO` (`abm/funeraria_cob_paq`, webservice `Insertar_Cob_Sep`) calcula
  hoy `MONTO` con `(SELECT SUM(A.MONTO) FROM COBERTURAS_ARTICULOS_FACTURAR A WHERE A.COD_COBERTURA
  = C.COD_COBERTURA)` y lo inserta como `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE`, sin insertar nunca
  el campo `DESCUENTO` (queda `NULL`).
- `PROC_INS_COB_LLAMADA_COMPL` (`abm/llamada_cob_paq`) repite el mismo cálculo sin descuento
  (`SELECT SUM(A.MONTO) ...`) para la rama `COD_ENTIDAD IS NOT NULL`, e inserta el resultado como
  `CALL_CENTER_COBERTURAS.MONTO_CUBRE`. La rama `COD_ENTIDAD IS NULL` (cobertura sin entidad,
  proporcional a artículos) no usa `COBERTURAS_ARTICULOS_FACTURAR` y queda fuera de este change.
- La grilla de `abm/llamada_cob_paq` (`cargarGrid()` en `FORM_SCRIPTS.js`) hoy no muestra ningún
  campo de descuento en pantalla -- a diferencia de `abm/funeraria_cob_paq`, que ya tiene inputs
  `txtMon`/`txtDes` separados para monto y descuento en cada fila de la grilla.
- `PROC_LLAMADA_A_SERVICIO_SEP` (dispara al convertir una llamada en servicio de sepelio, invocado
  por el webservice `Insertar_Llamada_a_Ser_Sep`) copia las coberturas de `CALL_CENTER_COBERTURAS` a
  `SERVICIO_SEPELIO_ENTIDADES` con un `INSERT ... SELECT` que **ya incluye `DESCUENTO` en la lista de
  columnas destino**, pero el `SELECT` le pone el literal `0` en vez de `C.DESCUENTO` -- confirmado
  por DDL en vivo. Sin corregir esto, el descuento que `PROC_INS_COB_LLAMADA_COMPL` graba en
  `CALL_CENTER_COBERTURAS.DESCUENTO` se pierde en la conversión y nunca llega a
  `SERVICIO_SEPELIO_ENTIDADES`, de donde lee la facturación real (`LIST_COBERTURA_ART_A_FACTURAR`) --
  sin este tercer cambio, el fix de `llamada_cob_paq` no tendría ningún efecto observable en la
  factura. `PROC_LLAMADA_A_SERVICIO_SEP` también se invoca (vía el mismo webservice) desde
  `abm/llamada_art` y `abm/consulta_llamadas_cc` (confirmado con `JKMT_DONDE_SE_USA`).
- El evento `BTNAGREGAR_CLICK` (`abm/funeraria_cob_paq`) llama a `Insertar_Cob_Sep` (que ya inserta
  la fila), y **después** vuelve a pedir `Get_Cob_Sep` para detectar si la cobertura+entidad ya
  existía dos veces; si es así, llama a `Elim_Cob_Sep` para deshacer el insert que acaba de hacer.
  `abm/llamada_cob_paq` no tiene este problema: su evento equivalente
  (`CONTROL_FORM_10038943_CLICK`) ya delega validación + alta + cálculo en una única llamada
  atómica a `PROC_INS_COB_LLAMADA_COMPL` (comentario en el propio código: "Delegar toda la lógica a
  la BD: validaciones, inserción y cálculos").

## Goals / Non-Goals

**Goals:**
- Que el descuento configurado en `COBERTURAS_ARTICULOS_FACTURAR` quede registrado en el campo
  `DESCUENTO` al insertar una cobertura de entidad, **sin modificar** `MONTO_CUBRE` (que sigue siendo
  la suma de `MONTO`, sin descontar), en los dos procedures de alta
  (`PROC_INSERT_COBERTURA_X_CODIGO`, `PROC_INS_COB_LLAMADA_COMPL`).
- Que `BTNAGREGAR_CLICK` de `abm/funeraria_cob_paq` valide el duplicado cobertura+entidad antes de
  insertar, eliminando el ciclo insertar→detectar→revertir.
- Que `PROC_LLAMADA_A_SERVICIO_SEP` propague `DESCUENTO` desde `CALL_CENTER_COBERTURAS` a
  `SERVICIO_SEPELIO_ENTIDADES` al convertir una llamada en servicio de sepelio, en vez de insertar el
  literal `0` -- sin este paso, el fix de `llamada_cob_paq` no llega a la facturación real.
- Que la grilla de `abm/llamada_cob_paq` muestre el campo `DESCUENTO` (hoy invisible en pantalla
  aunque ya quede registrado en `CALL_CENTER_COBERTURAS` con este change) -- pedido explícito del
  desarrollador tras revisar el resto del alcance.

**Non-Goals:**
- No se toca la rama de `PROC_INS_COB_LLAMADA_COMPL` sin entidad (`COD_ENTIDAD IS NULL`) -- ese
  cálculo no depende de `COBERTURAS_ARTICULOS_FACTURAR` y no está afectado por el bug reportado.
- No se rediseña el modelo de datos de `SERVICIO_SEPELIO_ENTIDADES` -- su columna `DESCUENTO` ya
  existe, sin cambios de esquema ahí. En `CALL_CENTER_COBERTURAS` sí se agrega la columna `DESCUENTO`
  (dominio `T_MONEDA`, nullable, igual que en `SERVICIO_SEPELIO_ENTIDADES`) porque no existía -- es el
  único cambio de esquema de este change, decidido con el desarrollador.
- No se hace editable el campo `DESCUENTO` en la grilla de `abm/llamada_cob_paq` (a diferencia de
  `funeraria_cob_paq`, que sí permite editar `txtDes`) -- el desarrollador pidió mostrarlo, no
  editarlo; si más adelante se necesita editable, es un ajuste aparte.
- No se migran datos históricos ya insertados en `SERVICIO_SEPELIO_ENTIDADES` /
  `CALL_CENTER_COBERTURAS` con `DESCUENTO` sin registrar -- fuera de alcance de este bug fix, a menos
  que el desarrollador pida una corrección retroactiva aparte.
- No se valida ni corrige el comportamiento de `PROC_CREAR_FACT_DE_COBERTURA`/
  `LIST_COBERTURA_ART_A_FACTURAR` en sí -- ya leen `MONTO_CUBRE`/`DESCUENTO` correctamente por
  separado. El desarrollador prueba el resultado en facturación real por su cuenta antes de dar el
  fix por cerrado.

## Decisions

- **Dónde guardar el descuento**: en vez de netear el descuento dentro de `MONTO_CUBRE`
  (`SUM(MONTO - DESCUENTO)`), se guarda por separado -- `MONTO_CUBRE` sigue siendo `SUM(MONTO)` sin
  cambios, y se agrega una variable local `DESCUENTO = SUM(COBERTURAS_ARTICULOS_FACTURAR.DESCUENTO)`
  de los artículos de la cobertura, que se inserta en el campo del mismo nombre. Corrección sobre la
  decisión original de este change (que neteaba en el insert): mantiene los dos valores
  independientes, igual que ya hace `LIST_COBERTURA_ART_A_FACTURAR`/lectura de
  `SERVICIO_SEPELIO_ENTIDADES` al neteear recién en el momento de facturar -- netear ya en el insert
  hubiera duplicado la resta más adelante. La variable `DESCUENTO` es local al procedure (no se
  agrega al `RETURNS`), así que no cambia la firma del procedure.
- **Columna nueva en `CALL_CENTER_COBERTURAS`**: `SERVICIO_SEPELIO_ENTIDADES.DESCUENTO` ya existe,
  pero `CALL_CENTER_COBERTURAS` no tiene ninguna columna de descuento. Se agrega `DESCUENTO T_MONEDA`
  (mismo dominio, nullable) vía `ALTER TABLE` para que `llamada_cob_paq` quede simétrico con
  `funeraria_cob_paq` en el modelo de datos -- decisión confirmada con el desarrollador.
- **Dónde corregir el cálculo**: dentro de cada procedure (`PROC_INSERT_COBERTURA_X_CODIGO`,
  `PROC_INS_COB_LLAMADA_COMPL`), no en el JS del evento. Ambos ya calculan `MONTO_CUBRE`/`MONTO`
  internamente con una subconsulta a `COBERTURAS_ARTICULOS_FACTURAR` -- agregar el cálculo análogo de
  `DESCUENTO` junto a esa misma subconsulta, sin tocar el cálculo de `MONTO`/`MONTO_CUBRE`, es el
  cambio mínimo y mantiene la regla del repo de no ejecutar lógica de negocio/cálculo de montos en JS
  de eventos.
- **Orden de validación en `BTNAGREGAR_CLICK`**: mover la consulta a `Get_Cob_Sep` (que hoy corre
  después del insert) a **antes** de `Insertar_Cob_Sep`, y solo invocar `Insertar_Cob_Sep` si no se
  detecta duplicado. Se descarta modificar `PROC_INSERT_COBERTURA_X_CODIGO` para que valide el
  duplicado dentro del propio SP (como sí hace `PROC_INS_COB_LLAMADA_COMPL` con sus propias
  validaciones) porque ese cambio de contrato del procedure excede el alcance de este bug fix y
  no lo pidió la tarea; se resuelve al nivel del evento, que es donde hoy vive el problema.
- **Propagar `DESCUENTO` en la conversión**: en `PROC_LLAMADA_A_SERVICIO_SEP`, cambiar el literal `0`
  por `C.DESCUENTO` en el `INSERT INTO SERVICIO_SEPELIO_ENTIDADES ... SELECT ... FROM
  CALL_CENTER_COBERTURAS C`. Es un cambio de una sola expresión dentro de un procedure mucho más
  grande (alta de extinto, contratos, servicios sociales, etc.) -- no se toca ninguna otra parte de
  su lógica. Decidido con el desarrollador tras detectar que, sin esto, el fix de `llamada_cob_paq`
  no tiene efecto observable en la factura.
- **Mostrar `DESCUENTO` en `abm/llamada_cob_paq`**: `PROC_GET_COBS_CALL` (detrás del webservice
  `Get_Cob_Llamada`, que alimenta `cargarGrid()`) no devuelve `DESCUENTO` en absoluto -- se le agrega
  como campo de resultado nuevo (aditivo, no cambia los campos existentes). También lo usa
  `abm/llamada_art` (`JKMT_DONDE_SE_USA`), sin verse afectado por un campo agregado. Del lado JS, se
  agrega un texto de solo lectura (no un input editable como `txtDes` en `funeraria_cob_paq`) junto al
  monto existente en cada fila de `GRIDCOB`.

## Risks / Trade-offs

- [Riesgo] Datos ya insertados sin `DESCUENTO` registrado no se corrigen retroactivamente → esto
  es una decisión de alcance (ver Non-Goals), no un defecto de este change; si el desarrollador
  necesita el ajuste retroactivo, es un change aparte.
- [Riesgo] `ALTER TABLE CALL_CENTER_COBERTURAS ADD DESCUENTO` es DDL de cambio de esquema (no solo
  de un procedure) -- mismo tratamiento que los `CREATE OR ALTER PROCEDURE`: se escribe como script
  en `db-scripts/llamada_cob_paq/pendientes/`, esperando confirmación explícita antes de ejecutarse.
  Además debe aplicarse **antes** que el `CREATE OR ALTER PROCEDURE PROC_INS_COB_LLAMADA_COMPL` que
  la referencia -- no son independientes, hay un orden de aplicación obligatorio.
- [Riesgo] `CREATE OR ALTER PROCEDURE` sobre `PROC_INSERT_COBERTURA_X_CODIGO` y
  `PROC_INS_COB_LLAMADA_COMPL` es DDL -- no se ejecuta sin confirmación explícita del desarrollador
  (ver Impact en `proposal.md` y `db-scripts/README.md`) → mitigado: los scripts quedan escritos en
  `db-scripts/<formulario>/pendientes/` esperando esa confirmación, tal como exige el protocolo del
  repo.
- [Riesgo] Reordenar la validación de duplicado en `BTNAGREGAR_CLICK` cambia el flujo de red (ahora
  `Get_Cob_Sep` corre antes de insertar en vez de después) → mitigado: es el mismo webservice ya
  usado hoy, solo cambia el orden de las dos llamadas existentes, no se agrega ninguna dependencia
  nueva.
- [Riesgo] `PROC_LLAMADA_A_SERVICIO_SEP` es un procedure extenso y con lógica de negocio compleja
  (alta de extinto, contratos, servicios sociales, mensajes, acciones del servicio, etc.), compartido
  por 3 formularios (`llamada_cob_paq`, `llamada_art`, `consulta_llamadas_cc`) → riesgo MEDIO (mismo
  criterio que los otros dos procedures: solo cambia un literal por una columna existente en una
  subconsulta, sin tocar firma ni el resto de la lógica), pero por el tamaño del procedure conviene
  revisar con cuidado, tras aplicar el script, que no se rompió nada del resto de su lógica.
  Esta corrección también depende de que el `ALTER TABLE` de la tarea 1.1 ya esté aplicado (referencia
  `C.DESCUENTO`, columna que hoy no existe en `CALL_CENTER_COBERTURAS`).
- [Riesgo] El desarrollador prueba el resultado final en facturación real (`PROC_CREAR_FACT_DE_
  COBERTURA`/comprobante) por su cuenta antes de dar el fix por cerrado → si encuentra algo que
  corregir ahí, es continuación de este mismo change, no uno nuevo.

## Migration Plan

1. Redactar el script `ALTER TABLE CALL_CENTER_COBERTURAS ADD DESCUENTO` en
   `db-scripts/llamada_cob_paq/pendientes/`, los dos scripts `CREATE OR ALTER PROCEDURE` de alta
   (`PROC_INSERT_COBERTURA_X_CODIGO` en `db-scripts/funeraria_cob_paq/pendientes/`,
   `PROC_INS_COB_LLAMADA_COMPL` en `db-scripts/llamada_cob_paq/pendientes/`), y el script
   `CREATE OR ALTER PROCEDURE PROC_LLAMADA_A_SERVICIO_SEP` (propagar `DESCUENTO` en la conversión) en
   `db-scripts/llamada_cob_paq/pendientes/`.
2. Esperar confirmación explícita del desarrollador antes de ejecutarlos. Aplicar primero el
   `ALTER TABLE`; recién después el `CREATE OR ALTER PROCEDURE` de `PROC_INS_COB_LLAMADA_COMPL` y el
   de `PROC_LLAMADA_A_SERVICIO_SEP` (ambos referencian la columna nueva).
3. Una vez aplicados, editar directo `100384963-10038198-BTNAGREGAR_CLICK.js` para reordenar la
   validación (no requiere `compilar_y_previsualizar` para un `.js` de evento ya existente, pero sí
   conviene volver a compilar y probar el flujo de alta manualmente en la vista previa).
4. El desarrollador prueba el flujo completo hasta facturación (alta de cobertura → conversión de
   llamada a servicio, si aplica → comprobante) por su cuenta y reporta cualquier ajuste necesario.
5. No hay rollback de datos -- si se revierte algún `CREATE OR ALTER PROCEDURE`, basta con restaurar
   la versión anterior del procedure (todos los scripts quedan en `aplicados/` con fecha, disponibles
   como referencia). Si se revierte el `ALTER TABLE ADD DESCUENTO`, la columna puede eliminarse con
   un script aparte una vez confirmado que ningún procedure/reporte quedó dependiendo de ella.
