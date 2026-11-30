# Design

## Context

- La plantilla `CONFSERV` (`COD_FORMULARIO` 26 en DESARROLLO) tiene 10 filas en
  `FORMULARIO_TEMAS_ITEMS_TEMAS` (`ORDEN` 1-10, temas 21-30, ítems 167-176). PK `(COD_FORMULARIO,
  ORDEN)`. `TEMAS.TEMA` e `ITEMS_TEMAS.ITEM` son `UNIQUE`.
- `abm/formulario_servicio_sepelios` arma la encuesta con `PROC_GET_ITEMS_X_FORMULARIO(MACRO)`
  (ordena por `ORDEN`) y precarga con `cargarVariables(NUM_SOLICITUD_FORMATO)` ->
  `PROC_GET_VALORES_VARIABLE`. Ese SP devuelve, para cada ítem con `ITEMS_TEMAS.COD_VARIABLE`, el
  valor de `VARIABLES_FORMATOS` de la solicitud. La solicitud la llena `DATOSF_SERVICIO_SEPELIO`, ya
  usada por la encuesta desde la tarea #7002.
- Las respuestas (`HIST_FORM_TEMAS_ITEMS_TEMAS`) se guardan por `COD_FORMULARIO`, `COD_TEMA` y
  `COD_ITEM_TEMA`, sin `ORDEN`. En DESARROLLO hay 7 instancias de `CONFSERV`.
- Valores verificados en DESARROLLO: en las solicitudes de formato de servicios, `SEPVEND`,
  `SOLICSERV`, `TELSOLIC` y `EXTAPENOM` vienen siempre con valor. `SEPVRECEP` ("Recepcionista") no lo
  setea ningún SP y siempre queda "N/A", y `SERVICIO_SEPELIO.COD_RECEPCIONISTA` está vacío en los
  72.304 servicios.
- El vendedor de la llamada pasa al servicio: en las 1.523 `CALL_CENTER_LLAMADAS` con servicio,
  `COD_VENDEDOR` coincide con el de `SERVICIO_SEPELIO`.

## Goals / Non-Goals

**Goals:**
- Resolver la encuesta con datos de catálogo del motor de formularios, sin tocar JS. El único SP
  que se toca es `PROC_LLAMADA_A_SERVICIO_SEP`, para que el parentesco del solicitante llegue al
  servicio (decisión 6).
- Un solo script que sirva para DESARROLLO y para FUTURO.

**Non-Goals:**
- Cambiar el formato del teléfono que arma `DATOSF_SERVICIO_SEPELIO` para `TELSOLIC`.
- Completar la variable `SEPVRECEP`.
- Hacer cumplir la obligatoriedad (`REQUERIDO`) en la encuesta: ver decisión 3.

## Decisions

### 1. "Personal que cargó la llamada/servicio" = vendedor (`SEPVEND`)
Lo confirmó el desarrollador: el dato es el vendedor o representante. Está en `SERVICIO_SEPELIO.COD_VENDEDOR`
(se copia de la llamada) y `DATOSF_SERVICIO_SEPELIO` ya lo publica como `SEPVEND`
(`VENDEDOR.NOMBRE`).
- Descartado `SEPVRECEP` / `COD_RECEPCIONISTA`: nadie lo completa.
- Descartado `COD_USUARIO_REG_SERV`: es el usuario del sistema, no el representante, y además
  obligaría a modificar `DATOSF_SERVICIO_SEPELIO`, que comparten todos los formatos del servicio.

### 2. Parentesco precargado con `VINCSOLIC` (revisada 2026-11-30, segunda vez)
El cliente aclaró que el parentesco es un dato que se muestra, no que completa quien hace la
encuesta. El dato existe: en la llamada, el operador del call center lo elige en el select
`parent_solic` de `abm/llamada_dat_per` (opciones de `PROC_GET_PARENTEZCOS_FAM`, guarda el texto) y
`Insertar_Call_Llamadas` -> `PROC_AM_CALL_CENTER_LLAMADAS` lo guarda en
`CALL_CENTER_LLAMADAS.PARENTESCO_SOLICITANTE`. `DATOSF_SERVICIO_SEPELIO` ya publica
`SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE` como `VINCSOLIC` (401), pero ese campo nunca se llena
(decisión 6).

El ítem 181 "Parentesco con el fallecido" (creado como combo por el script 02, solo lo usa
`CONFSERV`) se modifica en el lugar: `TIPO = 'Caracter'`, `COD_VARIABLE = 401`, `DATASET`,
`CAMPO_CLAVE_DATASET` y `CAMPO_DESC_DATASET` en NULL. En la plantilla pasa a `REQUERIDO = 0`, como
los otros 4 precargados. Su única respuesta (la de prueba de la task 6.3) guarda el texto en
`VALOR_CHAR`, así que se sigue mostrando.
- Descartado `CALL_CENTER_LLAMADAS.PARENTESCO` (select `parent_client`, que sí llega a
  `SERVICIO_SEPELIO.PARENTESCO` / `PARENEX`): es el parentesco del fallecido con el titular. En las
  llamadas convertidas donde los dos campos difieren, `PARENTESCO` dice "Titular" y el del
  solicitante otra cosa (82 "Hijo/a", 36 "Otros", 29 "Hermano/a"...).
- Descartado seguir con el combo: el dato ya se cargó en la llamada y volver a pedirlo lo duplica.

Historial: la primera revisión (combo) quedó así:
El desarrollador pidió que el parentesco sea un combo y no texto libre. Se crea un ítem nuevo
"Parentesco con el fallecido" de tipo `Menu`, con `DATASET = SELECT * FROM
PROC_GET_DOMINIO('PARENTESCO_FAM')`, `CAMPO_CLAVE_DATASET = COD_DOMINIO` y `CAMPO_DESC_DATASET =
CADENA`. El motor lo envuelve como `SELECT A.COD_DOMINIO, A.CADENA FROM (<DATASET>) A`
(`PROC_GET_LIST_VAL_ITEM_TEMA` / `PROC_GET_SQL_DATASET_ITEMTEMA`); verificado en DESARROLLO (31
opciones). Es la misma lista que valida el dominio `T_PARENTESCO_FAM` de los campos de parentesco de
`SERVICIO_SEPELIO`.
- Descartado reusar "Parentesco" (102): es `Caracter` (texto libre) y lo usan otras 3 plantillas, así
  que no se le puede cambiar el tipo. Como `ITEMS_TEMAS.ITEM` es `UNIQUE`, el nuevo no puede llamarse
  "Parentesco".
- Descartadas una escala nueva en `ESCALAS_RESPUESTA_CERRADA_OPC` y la tabla `PARENTEZCOS` (6 valores
  genéricos): el desarrollador eligió el dominio.
- La lista se toma tal cual el dominio, con sus duplicados ("Amigo"/"Amigo/a", "Yerno/Nuera") y valores
  como "Titular" o "Mascota". Depurarla es tocar el dominio, fuera de este change.
- Los otros 4 ítems son nuevos: no hay ítems con esas variables, salvo `GP_NOMBRE_FALLECIDO` (143,
  `EXTAPENOM`), cuyo texto es un nombre técnico que vería el operador.

### 3. Obligatoriedad: se carga el dato, no se hace cumplir (revisada 2026-11-30)
Los 5 ítems de "Datos del servicio" van con `REQUERIDO = 0` porque son precargados (el parentesco
tuvo `REQUERIDO = 1` mientras era combo). Pero `abm/formulario_servicio_sepelios` no lee `REQUERIDO` en ningún evento ni genera
los controles con `required`: hoy no valida ningún ítem obligatorio (probado el 2026-11-30, task 5.2).
Hacerlo cumplir implica cambiar el JS de un formulario que usan todas las plantillas, y queda para otro
change. El dato se deja cargado para cuando exista esa validación.

### 4. Reordenamiento por rango auxiliar
`UPDATE ... ORDEN = ORDEN + 5` choca con la PK fila contra fila. Se pasa por `+1000` y después
`-995`. Es seguro porque las respuestas no guardan `ORDEN`.

### 5. Script portable e idempotente
Busca la plantilla por `MACRO = 'CONFSERV'` y las variables por `MACRO`, reusa tema e ítems por texto,
calcula los IDs con `MAX + 1` (mismo criterio que la migración original de la plantilla) y sale sin
hacer nada si el tema ya está enlazado. Los generadores se adelantan con `GEN_ID(gen, delta)` solo si
quedaron atrás, sin DDL dentro del bloque.

### 6. El parentesco del solicitante se copia en `PROC_LLAMADA_A_SERVICIO_SEP`
`PROC_LLAMADA_A_SERVICIO_SEP` lee `CCL.PARENTESCO` y lo pasa a `PROC_GRABAR_ORDEN_SERVICIO`, pero no
lee `CCL.PARENTESCO_SOLICITANTE`. Por eso `SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE` está vacío en los
72.306 servicios de DESARROLLO, mientras 737 llamadas convertidas tienen el dato. Se agrega el campo
al `UPDATE SERVICIO_SEPELIO` que el SP ya hace después de `PROC_CONFIRM_SERVICIO_SEPELIO` (no suma
un update ni dispara triggers de más). Cambios marcados con `-- conformidad`.
- El valor se copia solo si está en `PROC_GET_PARENTEZCOS_FAM`, la lista del select `parent_solic`.
  Así nunca viola el CHECK de `T_PARENTESCO_FAM` (verificado: todas sus opciones lo pasan) y un valor
  raro no frena la conversión: el servicio queda sin parentesco. Los 19 valores en uso hoy están en la
  lista. Mismo largo (25) en la llamada y en el dominio.
- Descartado leer la llamada desde `DATOSF_SERVICIO_SEPELIO`: lo comparten todos los formatos del
  servicio, y el campo y la variable del servicio ya existen sin usarse.
- Descartado tocar `PROC_GRABAR_ORDEN_SERVICIO`: tiene más llamadores y habría que cambiarle la firma.
- Backfill: `UPDATE SERVICIO_SEPELIO` de los servicios con `PARENTESCO_SOLICITANTE` NULL que tienen
  una llamada (`CALL_CENTER_LLAMADAS.COD_SERVICIO_SEPELIO`) con un parentesco válido. Cada servicio
  tiene una sola llamada (verificado), igual se toma la última por `COD_LLAMADA`. Idempotente: solo
  toca los NULL.

## Risks / Trade-offs

- [Formato del teléfono: `DATOSF_SERVICIO_SEPELIO` arma `TELSOLIC` como
  `caract-tel-caractMovil-movil` y puede quedar con guiones sueltos (ej. `-1233--45644`)] -> Se
  acepta: es la variable estándar que ya usan los formatos impresos. Si FUTURO lo objeta, se trata
  aparte.
- [Una variable vacía se muestra como "N/A" (`PROC_BLANQUEAR_VARIABLES_NA`)] -> El operador puede
  corregirlos a mano. Igual no traban el guardado: el formulario no valida obligatorios (decisión 3).
- [Encuestas ya respondidas] -> Muestran el tema nuevo sin respuesta. El precargado se completa al
  abrir, según la rama de `cargarDataAnt()`; se verifica con una instancia respondida (task 2.3).
- [Base de FUTURO con IDs distintos] -> El script no usa IDs fijos. Se verifica con la consulta del
  final del script.
- [Variable `VINCSOLIC` o `PROC_GET_PARENTEZCOS_FAM` ausentes en FUTURO] -> El ítem no precargaría o
  el SP no compilaría. El Bloque 3 y el pase del SP lo anotan como precondición, con una consulta para
  verificarlo. (Reemplaza la precondición del dominio `PARENTESCO_FAM`, que era del combo.)
- [`PROC_LLAMADA_A_SERVICIO_SEP` distinto en FUTURO] -> El `CREATE OR ALTER` de DESARROLLO pisaría
  lo que tenga el cliente. Antes de migrar, comparar con `firebird-clientes` y, si difiere, aplicar
  allá solo las líneas `-- conformidad` sobre su versión.
- [Backfill y `TR_SERVICIO_SEPELIO_BI`] -> Ese trigger after update reescribe los datos del
  autorizante en `INHUMACION` en cada update del servicio. En DESARROLLO ninguno de los 737 servicios
  tiene inhumación; en FUTURO contarlos antes del backfill y avisar si hay.
- [Servicios sin llamada] -> `VINCSOLIC` vacío, el ítem muestra "N/A". Aceptado (fuera de alcance).
- [Respuesta de prueba sobre el ítem 102] -> La prueba del 2026-11-30 dejó `HIJO` en el ítem 102 de la
  encuesta 120 (servicio 01996), que deja de mostrarse al desenlazar el 102. El script 02 borra las
  respuestas del 102 en `CONFSERV`; en DESARROLLO es solo esa, y en FUTURO no hay ninguna.

## Migration Plan

1. DESARROLLO: respaldo (`rollback/`), aplicar
   `db-scripts/formulario_servicio_sepelios/pendientes/01-tema-datos-servicio-confserv.sql` con el ok
   del programador, y verificar. (Hecho el 2026-11-27.)
2. DESARROLLO: respaldo de la fila `ORDEN` 4 y de la respuesta de prueba en
   `rollback/02-parentesco-combo-confserv-rollback.sql`, aplicar
   `pendientes/02-parentesco-combo-confserv.sql` con el ok del programador, y verificar.
3. DESARROLLO: respaldo del SP y del ítem 181 en
   `rollback/03-parentesco-solicitante-llamada-a-servicio-rollback.sql`, aplicar
   `pendientes/03-parentesco-solicitante-llamada-a-servicio.sql` (SP + backfill) con el ok del
   programador, y verificar.
4. DESARROLLO: aplicar `pendientes/04-parentesco-precargado-confserv.sql` (ítem 181 precargado) con
   el ok del programador, y verificar.
5. FUTURO: el Bloque 3 de
   `docs/migraciones/fl-encuesta-conformidad-servicio-sepelio-migracion-cliente.sql` deja el estado
   final (ítem 181 precargado con `VINCSOLIC` en el `ORDEN` 4), y lo corre el desarrollador en el
   pase, después de los bloques que crean la plantilla. Allá no se corren el 02 ni el 04. El SP va
   por el repositorio central de migraciones (`jkmate-archive`), comparado antes con el de FUTURO, y
   el backfill es un Bloque 5 del mismo archivo, que se corre después del SP.

Rollback: el encabezado de cada script trae las sentencias inversas; los respaldos de `rollback/`
permiten contrastar el estado original.
