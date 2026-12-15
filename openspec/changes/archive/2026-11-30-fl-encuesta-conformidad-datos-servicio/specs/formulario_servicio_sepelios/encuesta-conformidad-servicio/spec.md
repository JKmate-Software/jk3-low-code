# Spec Delta

## MODIFIED Requirements

### Requirement: Cobertura completa de categorías de conformidad del servicio
La plantilla `CONFSERV` SHALL incluir, en este orden, el tema "Datos del servicio" seguido de los 10
temas/preguntas relevados con el cliente: Primer contacto, Información y cobertura, Trato y respeto,
Choferes, Personal de sala, Limpieza y Mantenimiento, Acompañamiento, Inconvenientes, Mejora y
Destacado — los primeros 6 de tipo `Menu` contra el catálogo de escalas, "Inconvenientes" de tipo
`Lógico`, y "Mejora"/"Destacado" de tipo `Memo` (texto libre).

#### Scenario: Se guarda una respuesta libre de texto largo
- **WHEN** el usuario completa el ítem `Memo` de "Mejora" o "Destacado" con un comentario extenso
- **THEN** `PROC_GET_RESP_FORM_HIST_SERVSEP` devuelve ese texto completo para ese
  `COD_FORM_HIST_SERV_SEP` sin truncar (`HIST_FORM_TEMAS_ITEMS_TEMAS.VALOR_CHAR` es `BLOB SUB_TYPE
  TEXT`)

#### Scenario: El tema de datos del servicio va primero
- **WHEN** se consulta `PROC_GET_ITEMS_X_FORMULARIO('CONFSERV')`
- **THEN** devuelve 15 filas ordenadas por `ORDEN`: las 5 primeras (`ORDEN` 1 a 5) del tema "Datos
  del servicio" y, a partir de `ORDEN` 6, los 10 temas anteriores en el mismo orden relativo

#### Scenario: Las encuestas ya respondidas conservan sus respuestas
- **WHEN** se abre una instancia de `CONFSERV` respondida antes de este cambio
- **THEN** cada respuesta de `HIST_FORM_TEMAS_ITEMS_TEMAS` se sigue mostrando en su pregunta (se
  vincula por `COD_TEMA`/`COD_ITEM_TEMA`, no por `ORDEN`), y los ítems del tema nuevo aparecen sin
  respuesta guardada

## ADDED Requirements

### Requirement: Datos del servicio precargados en la encuesta
El tema "Datos del servicio" de `CONFSERV` SHALL tener, en este orden: personal que cargó la
llamada/servicio (variable `SEPVEND`), nombre completo del solicitante (`SOLICSERV`), teléfono del
solicitante (`TELSOLIC`), parentesco con el fallecido (`VINCSOLIC`) y nombre completo del fallecido
(`EXTAPENOM`). Los 5 ítems se precargan con los datos del servicio de sepelio. El parentesco es el
del solicitante con el fallecido (`SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE`), que viene de la llamada
de call center.

#### Scenario: Se abre la encuesta de un servicio desde encuestasConfSerFut
- **WHEN** el operador abre la encuesta de un `SERVICIO_SEPELIO` con vendedor, solicitante y
  fallecido cargados (botón de `abm/encuestasConfSerFut` -> `abm/formulario_servicio_sepelios`,
  `cargarVariables` -> `PROC_GET_VALORES_VARIABLE`)
- **THEN** el tema "Datos del servicio" muestra precargados el nombre del vendedor
  (`VENDEDOR.NOMBRE` de `SERVICIO_SEPELIO.COD_VENDEDOR`), el nombre y el teléfono del cliente de
  `SERVICIO_SEPELIO.COD_SOLICITANTE` y el apellido y nombre del extinto del servicio

#### Scenario: El parentesco se precarga desde la llamada
- **WHEN** se abre la encuesta de un servicio convertido desde una llamada de call center en la que
  el operador eligió el parentesco del solicitante (`parent_solic` de `abm/llamada_dat_per`)
- **THEN** el ítem "Parentesco con el fallecido" muestra precargado ese parentesco, sin que haya que
  elegirlo

#### Scenario: Servicios convertidos antes del cambio
- **WHEN** se abre la encuesta de un servicio convertido desde una llamada antes de este cambio, cuya
  llamada tiene el parentesco del solicitante cargado
- **THEN** el ítem "Parentesco con el fallecido" muestra ese parentesco (completado por el backfill)

#### Scenario: Un dato del servicio no está cargado
- **WHEN** el servicio no tiene alguno de los datos precargables (ej. sin vendedor)
- **THEN** el ítem muestra el valor que deja `DATOSF_SERVICIO_SEPELIO` para una variable vacía y no
  impide guardar la encuesta

### Requirement: El servicio de sepelio guarda el parentesco del solicitante de la llamada
`PROC_LLAMADA_A_SERVICIO_SEP` SHALL copiar `CALL_CENTER_LLAMADAS.PARENTESCO_SOLICITANTE` a
`SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE` al convertir una llamada en servicio, cuando el valor está
en la lista de parentescos de `PROC_GET_PARENTEZCOS_FAM`.

#### Scenario: Llamada con parentesco del solicitante
- **WHEN** se convierte en servicio una llamada con `PARENTESCO_SOLICITANTE` = "Hijo/a"
- **THEN** el `SERVICIO_SEPELIO` creado tiene `PARENTESCO_SOLICITANTE` = "Hijo/a" y
  `DATOSF_SERVICIO_SEPELIO` publica ese valor en la variable `VINCSOLIC`

#### Scenario: Llamada sin parentesco del solicitante
- **WHEN** se convierte en servicio una llamada sin `PARENTESCO_SOLICITANTE`, o con un valor que no
  está en `PROC_GET_PARENTEZCOS_FAM`
- **THEN** la conversión termina igual que antes y el servicio queda con `PARENTESCO_SOLICITANTE`
  NULL

#### Scenario: El parentesco con el titular no cambia
- **WHEN** se convierte en servicio una llamada con `PARENTESCO` (select `parent_client`)
- **THEN** `SERVICIO_SEPELIO.PARENTESCO` se sigue completando como antes, con el valor de
  `CALL_CENTER_LLAMADAS.PARENTESCO`
