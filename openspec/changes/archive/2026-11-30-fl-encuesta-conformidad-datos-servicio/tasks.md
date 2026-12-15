# Tasks

## 1. Base de datos (DESARROLLO)

- [x] 1.1 Respaldar el estado actual de la plantilla en
      `db-scripts/formulario_servicio_sepelios/rollback/01-tema-datos-servicio-confserv-rollback.sql`.
      Con un `SELECT` por `firebird-desarrollo` sobre `FORMULARIO_TEMAS_ITEMS_TEMAS` de la plantilla
      `MACRO = 'CONFSERV'`, dejar los `UPDATE`/`DELETE` que la devuelven a sus 10 filas con `ORDEN`
      1-10. Verificar que el archivo lista las 10 filas actuales (`COD_TEMA` 21-30, `COD_ITEM_TEMA`
      167-176 en DESARROLLO).
- [x] 1.2 Aplicar `db-scripts/formulario_servicio_sepelios/pendientes/01-tema-datos-servicio-confserv.sql`
      (flujo de `jkmate-apply`: confirmación explícita del programador, destino DESARROLLO). Verificar
      con la consulta del final del script: 15 filas, `ORDEN` 1-5 del tema "Datos del servicio" (el
      4 con `Parentesco` y `REQUERIDO = 1`, los demás con `COD_VARIABLE` de `SEPVEND`, `SOLICSERV`,
      `TELSOLIC` y `EXTAPENOM`), y `ORDEN` 6-15 con los 10 temas previos en el mismo orden relativo.
- [x] 1.3 Verificar la idempotencia: volver a ejecutar el bloque y confirmar que la consulta sigue
      dando 15 filas. Verificar también que `GEN_ID(GEN_TEMAS, 0)` y `GEN_ID(GEN_ITEMS_TEMAS, 0)`
      sean iguales o mayores al `MAX` de `TEMAS` e `ITEMS_TEMAS`.

## 2. Verificación funcional

- [x] 2.1 Verificar los datos precargados con `PROC_GET_VALORES_VARIABLE('CONFSERV', <NUM_SOLICITUD_FORMATO>)`
      sobre una solicitud generada por `DATOSF_SERVICIO_SEPELIO` para un servicio con vendedor,
      solicitante y extinto. Devuelve valor para los 4 ítems precargados del tema nuevo y coincide
      con `VENDEDOR.NOMBRE`, el `CLIENTES.NOMBRE` del solicitante y `EXTINTOS.APELLIDO_NOMBRE`.

## 3. Migración a FUTURO

- [x] 3.1 Agregar el bloque del script como "Bloque 3" en
      `docs/migraciones/fl-encuesta-conformidad-servicio-sepelio-migracion-cliente.sql`, después del
      bloque 2 que crea la plantilla, y anotar en el encabezado que requiere las variables `SEPVEND`,
      `SOLICSERV`, `TELSOLIC` y `EXTAPENOM` (de sistema, `COD_CAT_VARIABLE` 15). Verificar que el
      archivo no tenga caracteres por encima de U+00FF.

## Testing automatizado (Playwright)

- [x] 4.1 Correr el smoke genérico de los dos formularios y verificar que pasa:
      `npm test -- -g "encuestasConfSerFut"` y `npm test -- -g "formulario_servicio_sepelios"`.
      Ya están en `playwright/formularios.json` (1125813956 y 100385004), así que no hay spec nuevo:
      no hay cambios de estructura ni de JS.

## Testing con Claude in Chrome

- [x] 5.1 Desde `abm/encuestasConfSerFut`, abrir la encuesta de un servicio sin encuesta previa y
      verificar que el primer tema es "Datos del servicio", con el vendedor, el solicitante, el
      teléfono y el fallecido precargados y "Parentesco" vacío. Completar Parentesco y el resto,
      guardar, y verificar en `HIST_FORM_TEMAS_ITEMS_TEMAS` la fila de `Parentesco` con su
      `VALOR_CHAR`.
- [x] 5.2 ~~Intentar guardar con "Parentesco" vacío y verificar que el formulario lo marca como
      obligatorio y no guarda.~~ **Removida (2026-11-30): la obligatoriedad quedó fuera de alcance**
      (design, decisión 3). Registro de la prueba: guardó con Parentesco vacío (`VALOR_CHAR = ''`,
      servicio 01996, `COD_FORM_HIST_SERV_SEP` 120); ningún evento de `formulario_servicio_sepelios`
      lee `REQUERIDO` y los controles se generan sin `required`.
- [x] 5.3 Abrir una de las 7 encuestas `CONFSERV` ya respondidas y verificar que las respuestas
      anteriores siguen en sus preguntas, ahora desde el `ORDEN` 6.

## 6. Parentesco como combo (revisión 2026-11-30)

- [x] 6.1 Respaldar en
      `db-scripts/formulario_servicio_sepelios/rollback/02-parentesco-combo-confserv-rollback.sql`
      la fila `ORDEN` 4 de `CONFSERV` (hoy con `COD_ITEM_TEMA` 102) y la respuesta de prueba del 102
      (`HIST_FORM_TEMAS_ITEMS_TEMAS` y su enlace en `SERVICIOS_SEPELIOS_HIST_FORM`, encuesta 120). Después
      aplicar `db-scripts/formulario_servicio_sepelios/pendientes/02-parentesco-combo-confserv.sql`
      (flujo de `jkmate-apply`: confirmación explícita del programador, destino DESARROLLO). Verificar con
      la consulta del final del script: 15 filas, y el `ORDEN` 4 con "Parentesco con el fallecido"
      (`TIPO = 'Menu'`, `CAMPO_CLAVE_DATASET = 'COD_DOMINIO'`, `CAMPO_DESC_DATASET = 'CADENA'`,
      `REQUERIDO = 1`); ninguna fila de `CONFSERV` con el ítem 102; `PROC_GET_LIST_VAL_ITEM_TEMA(<ítem
      nuevo>)` devuelve las opciones de `PARENTESCO_FAM`. Volver a ejecutar el bloque y confirmar que no
      cambia nada.
- [x] 6.2 Actualizar el Bloque 3 de
      `docs/migraciones/fl-encuesta-conformidad-servicio-sepelio-migracion-cliente.sql` para que deje el
      estado final: crear el ítem `Menu` "Parentesco con el fallecido" y enlazarlo en el `ORDEN` 4 en
      lugar del 102. Anotar en el encabezado la precondición del dominio `PARENTESCO_FAM` (con la
      consulta `SELECT COUNT(*) FROM PROC_GET_DOMINIO('PARENTESCO_FAM')`) y que en FUTURO no se corre el
      script 02. Verificar que el archivo no tenga caracteres por encima de U+00FF.
- [x] 6.3 Con Claude in Chrome, desde `abm/encuestasConfSerFut` abrir la encuesta del servicio 01996:
      "Parentesco con el fallecido" es un combo sin opción elegida, con las opciones de
      `PARENTESCO_FAM`. Elegir una, guardar, verificar en `HIST_FORM_TEMAS_ITEMS_TEMAS` el `VALOR_CHAR`
      (texto) y el `VALOR_NUM` (`COD_DOMINIO`), y reabrir la encuesta para confirmar que el combo
      muestra el parentesco guardado.

## 7. Parentesco precargado desde la llamada (revisión 2026-11-30)

Reemplaza el combo de la sección 6 (que queda como historial): el parentesco es un dato que se
muestra (design, decisiones 2 y 6).

- [x] 7.1 Respaldar en
      `db-scripts/formulario_servicio_sepelios/rollback/03-parentesco-solicitante-llamada-a-servicio-rollback.sql`
      el DDL vigente de `PROC_LLAMADA_A_SERVICIO_SEP` (`extract_ddl`, versión con el 68938) y el
      estado del ítem 181 (`ITEMS_TEMAS`: `TIPO` 'Menu', `COD_VARIABLE` NULL, `DATASET` de
      `PARENTESCO_FAM`, `COD_DOMINIO`/`CADENA`; `REQUERIDO` 1 en `CONFSERV`). Verificar que el DDL del
      respaldo coincide con el de la base.
- [x] 7.2 Aplicar `db-scripts/formulario_servicio_sepelios/pendientes/03-parentesco-solicitante-llamada-a-servicio.sql`
      (flujo de `jkmate-apply`: confirmación explícita del programador, destino DESARROLLO). Verificar
      que el SP compila y que, después del backfill, `COUNT(SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE)`
      da 737 y todos coinciden con el `PARENTESCO_SOLICITANTE` de su llamada (consultas del final del
      script). Volver a ejecutar el backfill y confirmar que actualiza 0 filas.
- [x] 7.3 Aplicar `db-scripts/formulario_servicio_sepelios/pendientes/04-parentesco-precargado-confserv.sql`
      (mismo flujo). Verificar con la consulta del final del script: ítem 181 con `TIPO = 'Caracter'`,
      `COD_VARIABLE = 401` (`VINCSOLIC`) y sin `DATASET`; `ORDEN` 4 de `CONFSERV` con `REQUERIDO = 0`;
      siguen 15 filas.
- [x] 7.4 Convertir en servicio una llamada de prueba con el parentesco del solicitante elegido
      (desde `abm/llamada_dat_per` -> `Insertar_Llamada_a_Ser_Sep`) y verificar
      `SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE` y que `SERVICIO_SEPELIO.PARENTESCO` sigue tomando el
      de `parent_client`. Con `PROC_GET_VALORES_VARIABLE('CONFSERV', <NUM_SOLICITUD_FORMATO>)` sobre
      ese servicio, verificar que el ítem 181 trae el parentesco.
      Registro (2026-11-30): llamada 1610 (la 1031 no tiene cliente) convertida con
      `Insertar_Llamada_a_Ser_Sep` desde la página `abm/llamada_cob_paq`, con los mismos parámetros que
      arma su `FORM_SCRIPTS` (rama sin contratos) -> servicio 011024 (`COD_SERVICIO_SEPELIO` 60657),
      `PARENTESCO_SOLICITANTE` 'Amigo/a' y `PARENTESCO` 'Amigo/a' (el de `parent_client`). La precarga
      del ítem 181 (vía `cargarVariables` -> `PROC_GET_VALORES_VARIABLE`) se verificó en la 7.5.
- [x] 7.5 Con Claude in Chrome, desde `abm/encuestasConfSerFut`, abrir la encuesta del servicio de la
      7.4 y la de un servicio completado por el backfill: "Parentesco con el fallecido" aparece
      precargado con el parentesco del solicitante. Abrir también la del servicio 01996 (encuesta 120)
      y verificar que muestra la respuesta de prueba guardada.
      Registro (2026-11-30): la grilla de `encuestasConfSerFut` solo lista servicios cerrados
      (`FECHA_HORA_FIN_SERV`) y ni el 011024 ni los 737 del backfill lo están, así que la encuesta se
      abrió con el mismo camino que el botón (`PROC_GET_ENCUESTA_CONF_SERV_SEP` + claves de sesión +
      URL de `armarUrlEncuesta`). Resultados en `formulario_servicio_sepelios`: 011024 (encuesta 121)
      muestra "Amigo/a"; 01959 (backfill, encuesta 122) muestra "Hijo/a"; 01996 (encuesta 120) muestra
      la respuesta guardada "Hijo/a". Las encuestas 121 y 122 quedaron creadas vacías (datos de prueba).
- [ ] 7.6 Actualizar el Bloque 3 de
      `docs/migraciones/fl-encuesta-conformidad-servicio-sepelio-migracion-cliente.sql` para que cree
      el ítem "Parentesco con el fallecido" como `Caracter` con `VINCSOLIC` y `REQUERIDO = 0` (sin el
      combo), con la precondición de `VINCSOLIC` en vez del dominio `PARENTESCO_FAM`, y sumar un
      Bloque 5 con el backfill (se corre después de migrar el SP, con un conteo previo de servicios
      con inhumación por `TR_SERVICIO_SEPELIO_BI`). Anotar que el SP se migra por el repositorio
      central y comparar antes `PROC_LLAMADA_A_SERVICIO_SEP` de FUTURO (`firebird-clientes`) con el
      de DESARROLLO previo al cambio. Verificar que el archivo no tenga caracteres por encima de
      U+00FF.
      Avance (2026-11-30): archivo actualizado (Bloque 3 con el ítem precargado, Bloque 3b para un
      cliente que ya tenga el combo, Bloque 5 con el backfill y el conteo de inhumaciones, orden del pase
      en el encabezado); 0 caracteres > U+00FF, CRLF intacto. Pendiente: comparar el SP de FUTURO, porque
      `firebird-clientes` no tiene ninguna base registrada.
- [ ] 7.7 Correr el smoke de Playwright de los formularios que llaman al SP y del de la encuesta:
      `npm test -- -g "consulta_llamadas_cc"`, `-g "llamada_art"`, `-g "llamada_cob_paq"`,
      `-g "encuestasConfSerFut"` y `-g "formulario_servicio_sepelios"` (los que estén en
      `playwright/formularios.json`; anotar los que falten).
      Corrida (2026-11-30, PLENITEST): 7 pasan, 5 fallan, ninguna por este change (no toca JS ni
      estructura y esos tests no llegan a convertir la llamada): 3 de `llamada_cob_paq.spec.js` con
      `TypeError: loadConfig is not a function` (import del spec); `llamada_art.spec.js:101` espera
      "USD 0.00" y la pantalla muestra "$0" (dato/formato de moneda); smoke de `consulta_llamadas_cc`
      "la grilla #2 no renderizó ninguna columna".

## Workflow follow-up

- Archivar el change con `jkmate-archive` (comentario de cierre en la tarea #7010).
- Aplicar en FUTURO el bloque 3 de la migración en su pase (lo corre el desarrollador); el SP por el
  repositorio central de migraciones y después el Bloque 5 (backfill).
