**Tarea JKmate:** #7010 -- Encuesta de conformidad FUTURO: agregar tema inicial con datos del servicio, solicitante y fallecido

## Why

La encuesta de conformidad (plantilla `CONFSERV`), que FUTURO carga desde `abm/encuestasConfSerFut`,
arranca directo en "Primer contacto": quien la completa no ve a qué servicio, solicitante y fallecido
corresponde, y la encuesta guardada no deja registro de esos datos ni del parentesco de quien
responde.

## What Changes

- Nuevo tema "Datos del servicio" como **primer** tema de la plantilla `CONFSERV`, con 5 ítems en
  este orden:
  1. Personal que cargó la llamada/servicio: precargado con la variable "Representante Venta"
     (`SEPVEND`, 510). Es el vendedor del servicio (`SERVICIO_SEPELIO.COD_VENDEDOR`), el mismo que
     queda en la llamada de call center (`CALL_CENTER_LLAMADAS.COD_VENDEDOR`).
  2. Nombre completo del solicitante del servicio: precargado con `SOLICSERV` (444).
  3. Teléfono del solicitante del servicio: precargado con `TELSOLIC` (390).
  4. Parentesco con el fallecido: precargado con `VINCSOLIC` (401,
     `SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE`). Es el parentesco del solicitante que elige el
     operador del call center en el select `parent_solic` de `abm/llamada_dat_per` (queda en
     `CALL_CENTER_LLAMADAS.PARENTESCO_SOLICITANTE`). El cliente aclaró que es un dato que se muestra,
     no que completa quien hace la encuesta. Se reusa el ítem 181 "Parentesco con el fallecido" (lo
     creó el script 02 como combo y solo lo usa `CONFSERV`), que pasa a `Caracter` con la variable.
     No se reusa el ítem `Parentesco` (102): lo comparten otras 3 plantillas.
  5. Nombre completo del fallecido: precargado con `EXTAPENOM` (10142).
- Los 10 temas actuales se corren 5 posiciones (`FORMULARIO_TEMAS_ITEMS_TEMAS.ORDEN` 1-10 -> 6-15),
  sin cambiar su contenido.
- Script idempotente que busca la plantilla por macro y calcula los IDs, así sirve igual para
  DESARROLLO y para la base de FUTURO.
- `PROC_LLAMADA_A_SERVICIO_SEP` copia `CALL_CENTER_LLAMADAS.PARENTESCO_SOLICITANTE` a
  `SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE` al convertir la llamada en servicio. Hoy no lo copia:
  el campo del servicio está vacío en los 72.306 servicios y `VINCSOLIC` nunca trae valor.
- Backfill: los servicios ya convertidos desde una llamada (737 en DESARROLLO) toman el parentesco
  del solicitante de su llamada.

Sin cambios de JS. El motor de formularios ya precarga los ítems que tienen
`ITEMS_TEMAS.COD_VARIABLE` (`PROC_GET_VALORES_VARIABLE`) y `DATOSF_SERVICIO_SEPELIO` ya completa
las cinco variables (`VINCSOLIC` incluida). El único procedure que cambia es
`PROC_LLAMADA_A_SERVICIO_SEP`.

### Fuera de alcance

- Servicios cargados sin llamada de call center: no tienen de dónde tomar el parentesco del
  solicitante y el ítem muestra "N/A" (el operador lo puede corregir a mano).
- `CALL_CENTER_LLAMADAS.PARENTESCO` (select `parent_client`, que pasa a `SERVICIO_SEPELIO.PARENTESCO`
  / `PARENEX`): es el parentesco del fallecido con el titular, otro dato. No se toca.

- Obligatoriedad de los ítems: `abm/formulario_servicio_sepelios` no valida
  `FORMULARIO_TEMAS_ITEMS_TEMAS.REQUERIDO` en ningún ítem de la encuesta (probado el 2026-11-30: guarda
  con el parentesco vacío). El dato `REQUERIDO` se carga igual, pero hacerlo cumplir queda para otro
  change.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `formulario_servicio_sepelios/encuesta-conformidad-servicio`: el servicio de sepelio guarda el
  parentesco del solicitante que viene de la llamada, y la plantilla suma un primer tema
  "Datos del servicio" (11 temas en total) con ítems precargados desde el servicio de sepelio.

## Impact

- **Procedure compartido**: `PROC_LLAMADA_A_SERVICIO_SEP` (webservice `Insertar_Llamada_a_Ser_Sep`,
  según `JKMT_DONDE_SE_USA`: `abm/consulta_llamadas_cc`, `abm/llamada_art` y `abm/llamada_cob_paq`).
  Riesgo bajo: solo agrega un campo al `UPDATE` que ya hace sobre el servicio recién creado, y copia
  el valor solo si está en `PROC_GET_PARENTEZCOS_FAM` (la lista del select), así nunca viola el CHECK
  de `T_PARENTESCO_FAM` ni frena la conversión. Se parte de la versión vigente, que ya trae el cambio
  del 68938.
- **Código/formulario afectado**: ninguno se edita. El comportamiento nuevo se ve en
  `abm/formulario_servicio_sepelios` (100385004, no está en checkout y no hace falta tomarlo),
  abierto desde `JK3-ADA/Forms/1125813956-encuestasConfSerFut/`.
- **Tools MCP**: ninguna de estructura (no hay controles, columnas ni eventos nuevos), así que no
  hace falta `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de tablas. Un script de datos de catálogo en
  `db-scripts/formulario_servicio_sepelios/pendientes/01-tema-datos-servicio-confserv.sql`: `INSERT`
  en `TEMAS` e `ITEMS_TEMAS`, `UPDATE` del `ORDEN` de la plantilla e `INSERT` en
  `FORMULARIO_TEMAS_ITEMS_TEMAS`. Los scripts 01, 02 y 04 no tocan SPs, webservices, browsers ni
  reportes; el 03 modifica `PROC_LLAMADA_A_SERVICIO_SEP` (impacto arriba). Un segundo script,
  `db-scripts/formulario_servicio_sepelios/pendientes/02-parentesco-combo-confserv.sql`, crea el ítem
  `Menu` "Parentesco con el fallecido" y lo pone en lugar del ítem `Parentesco` (102) en la plantilla
  (el 01 ya está aplicado en DESARROLLO con el 102). El ítem 102 no se modifica: lo siguen usando
  otras 3 plantillas. Ambos ya están aplicados.
  Revisión 2026-11-30 (parentesco precargado), dos scripts más:
  `pendientes/03-parentesco-solicitante-llamada-a-servicio.sql` (`CREATE OR ALTER PROCEDURE
  PROC_LLAMADA_A_SERVICIO_SEP` + `UPDATE` de backfill de `SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE`) y
  `pendientes/04-parentesco-precargado-confserv.sql` (el ítem 181 pasa a `Caracter` con `VINCSOLIC` y
  `REQUERIDO = 0`).
- **Dependencias nuevas**: ninguna. `VINCSOLIC` y `SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE` ya existen.
- **FUTURO**: el Bloque 3 del archivo de migración
  `docs/migraciones/fl-encuesta-conformidad-servicio-sepelio-migracion-cliente.sql` deja directamente
  el estado final (ítem precargado con `VINCSOLIC`), así que allá no se corren los scripts 02 ni 04.
  El SP va por el repositorio central de migraciones (`jkmate-archive`) y el backfill como bloque
  aparte del mismo archivo. Antes de migrar el SP, compararlo con la versión de FUTURO.
