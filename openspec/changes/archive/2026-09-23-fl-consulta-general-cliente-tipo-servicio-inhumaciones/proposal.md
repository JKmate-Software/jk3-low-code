**Tarea JKmate:** #6097 -- Ajustes Consulta General de Cliente: tipo servicio otorgado, inhumaciones completas y grilla Serv. sepelio
**Ticket JKmate:** #74729 (nota: `detalle_ticket(74729)` devolvió todos los campos en null en la instancia de tickets conectada -- no se pudo traer el detalle/historial original; la trazabilidad queda solo con el número)

## Why

En el formulario `1002011519-consultageneralcliente` (Consulta General de Cliente), tres pestañas
muestran datos incompletos o directamente vacíos sobre el tipo de servicio otorgado y las
inhumaciones/exhumaciones del cliente: la pestaña Servicios Contratos no tiene ninguna columna de
tipo de servicio, la pestaña Serv. Sepelio ya tiene la columna pero siempre vacía porque el
webservice no trae el dato, y la pestaña Inhumaciones no muestra la totalidad de inhumaciones y
exhumaciones reales del cliente (caso reportado: propuesta 39746 con más movimientos reales que los
que aparecen en pantalla). Esto le da al usuario de soporte/cliente una visión incompleta del
historial del cliente.

## What Changes

- Pestaña **Servicios Contratos** (grilla `GrillaServiciosContratos`): agregar una columna nueva con
  el Tipo de Servicio Otorgado de cada propuesta/contrato, obtenido de
  `SERVICIO_SEPELIO.COD_TIPO_SERVICIO` -> `TIPO_SERVICIO.DESCRIPCION`.
- Pestaña **Inhumaciones** (grilla `GrillaInhumados1`): corregir el procedure para que devuelva la
  totalidad de inhumaciones/exhumaciones del cliente, incluyendo casos como el de la propuesta 39746
  donde la cadena actual `CONTRATOS_CLIENTES -> CONTRATOS -> PROPUESTA -> INHUMACION` no encuentra la
  fila porque el cliente no está vinculado a esa propuesta por ese camino. Las columnas Exhumo, Fecha
  Exhuma. y Nro Exhuma. ya existen en el grid -- este punto es una corrección de cobertura de datos,
  no de columnas nuevas.
- Pestaña **Serv. sepelio** (grilla `GRILLA_SERV_SEPELIO`): completar el SQL del webservice para que
  la columna `TIPO_SERVICIO` (ya definida en el grid, hoy siempre vacía) muestre el tipo de servicio
  otorgado, vía join a `TIPO_SERVICIO` por `SERVICIO_SEPELIO.COD_TIPO_SERVICIO`.
- **Pregunta abierta, no bloqueante para esta propuesta**: si la columna `CODIGO` que ya se muestra en
  `GRILLA_SERV_SEPELIO` (título "Codigo") ya cubre lo que el cliente llama "Numero de Servicio de
  Sepelio", o si además hace falta destapar la columna interna `COD_SERVICIO_SEPELIO` (hoy
  `OCULTA=1` en esa misma grilla). Confirmado con el desarrollador durante esta propuesta que queda
  como pregunta abierta a resolver con el cliente/soporte antes de implementar ese punto puntual; no
  afecta el resto del alcance.

## Capabilities

### New Capabilities
- `consultageneralcliente/tipo-servicio-otorgado-servicios-contratos`: la grilla Servicios Contratos
  muestra el tipo de servicio otorgado de cada fila.
- `consultageneralcliente/inhumaciones-completas`: la grilla Inhumaciones muestra la totalidad de
  inhumaciones y exhumaciones del cliente, sin duplicados, incluyendo el caso de propuestas vinculadas
  al cliente por un camino distinto al de `CONTRATOS_CLIENTES` directo.
- `consultageneralcliente/tipo-servicio-otorgado-serv-sepelio`: la grilla Serv. sepelio muestra el
  tipo de servicio otorgado de cada fila (columna ya existente, hoy vacía por falta de dato en el
  webservice).

### Modified Capabilities
(ninguna -- no hay spec previo en `openspec/specs/consultageneralcliente/` que cubra el
comportamiento de estas tres pestañas; `estado-titular-fallecido` y `ver-parcela` son capabilities
distintas y no se ven afectadas.)

## Impact

**Código/formulario afectado:**
- `JK3-ADA/Forms/1002011519-consultageneralcliente/` (Consulta General de Cliente):
  - Control `CONTROL_FORM_10020268`, grilla `GrillaServiciosContratos` (ID grid `10020303`): agregar
    columna nueva de tipo de servicio otorgado.
  - Control `CONTROL_FORM_10020282`, grilla `GrillaInhumados1` (ID grid `100841815`): sin cambio de
    columnas, el dato ya llega con la corrección del procedure.
  - Control `CONTROL_FORM_11250502`, grilla `GRILLA_SERV_SEPELIO` (ID grid `11250503`): sin cambio de
    columnas (columna `TIPO_SERVICIO` ya existe), se completa el dato que trae el webservice; columna
    `COD_SERVICIO_SEPELIO` (`OCULTA=1`) queda pendiente de la pregunta abierta.
  - Evento `cargarServiciosSepelios` en `eventos/1002011519-FORM_SCRIPTS.js` (llama a
    `ObtenerSerSepXCliente`) no necesita cambios de JS -- el dato nuevo llega directo por la columna ya
    mapeada en el grid.

**Tools MCP para el cambio estructural:** `agregar_columna_grilla` (Servicios Contratos),
`modificar_webservice` (SSQL de `ObtenerSerSepXCliente`, es `DATASET_SQL` con SQL embebido, no
stored procedure -- este cambio NO pasa por `db-scripts/`), y eventualmente `modificar_columna_grilla`
sobre `COD_SERVICIO_SEPELIO` si la pregunta abierta se resuelve a favor de destaparla.

**Cambios de BD (van como script en `db-scripts/consultageneralcliente/pendientes/`, a la espera de
confirmación del desarrollador):**
- `LIST_SERVSEP_CONTRATO_X_CLI`: agregar retorno de `COD_TIPO_SERVICIO`/descripción del tipo de
  servicio, vía `SERVICIOS_SEPELIOS_CONTRATOS` -> `SERVICIO_SEPELIO` -> `TIPO_SERVICIO` (ya joineable,
  la cadena hasta `SERVICIO_SEPELIO` ya existe en el procedure actual).
- `PROC_INHUMADOS_X_CLI`: **no era un problema de join.** El join `CONTRATOS_CLIENTES -> CONTRATOS ->
  PROPUESTA -> INHUMACION` ya cubría la propuesta 39746; la versión del procedure desplegada en la
  base del cliente tenía un `SELECT FIRST 1 DISTINCT` de más en el cursor principal de la rama `ELSE`,
  capando el resultado a 1 fila total. Se sincronizó a la versión sin ese `FIRST 1` (idéntica a la ya
  vigente en PLENITEST) -- ver
  `db-scripts/consultageneralcliente/aplicados/20260923-sincronizar-proc-inhumados-x-cli.sql`.

**Consumidores existentes de los procedures modificados** (relevado con `JKMT_DONDE_SE_USA`, texto
sobre el código guardado -- evidencia fuerte para dimensionar impacto, no dependencia estructural
garantizada):
- `LIST_SERVSEP_CONTRATO_X_CLI` es usado por DOS webservices: `listServSep_ContratoXCli2` (en scope,
  usado en `abm/consultageneralcliente`) y también `listServSep_ContratoXCli` (sin el "2"), este
  último usado tanto en `abm/consultageneralcliente` como en **`abm/consultageneralxcliente`** (otro
  formulario, fuera del alcance original de esta tarea). Riesgo **BAJO**: el cambio solo agrega un
  campo de resultado nuevo al procedure (misma firma de entrada, no se quita ni renombra nada
  existente), así que `listServSep_ContratoXCli` en `abm/consultageneralxcliente` sigue funcionando
  igual aunque no consuma la columna nueva.
- `PROC_INHUMADOS_X_CLI` es usado por `InhumadosXCli` e `InhumadosXCli2`, ambos usados en
  `abm/consultageneralcliente` y además `InhumadosXCli` también en **`abm/consultageneralxcliente`**.
  Riesgo **MEDIO**: el cambio es solo de lógica interna (el join), misma firma de parámetros y mismas
  columnas de salida -- pero al corregir la cobertura de filas, `abm/consultageneralxcliente` también
  empezaría a ver las filas adicionales que hoy le faltan a `abm/consultageneralcliente`, lo cual es
  point positivo pero debe validarse ahí también antes de cerrar el cambio.
- `ObtenerSerSepXCliente` (webservice `DATASET_SQL`, no stored procedure) solo se usa en
  `abm/consultageneralcliente` -- sin impacto cruzado.

**Dependencias:** las tres tools (`listServSep_ContratoXCli2`, `InhumadosXCli`,
`ObtenerSerSepXCliente`) ya están linkeadas en `dependencias/dependencias.json` de este formulario
(funcionalidad existente); no se agregan dependencias nuevas.
