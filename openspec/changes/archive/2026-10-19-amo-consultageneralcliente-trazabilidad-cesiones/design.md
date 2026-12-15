## Context

Ver proposal.md - Why. Cada trámite de cambio de titular vive en `CAMBIOS_TITULARES` (`CODIGO` = nro. de
trámite) y sus movimientos en `HIST_CONTRATOS_CLIENTES` (`COD_CONTRATO`, `COD_CLIENTE`, `ORDEN`, `TIPO_CAMBIO`,
`FECHA_MODIFICACION`, `COD_MOTIVO_CAMBIO_TITULAR`); las filas Eliminación/Modificación guardan el valor
anterior. `MOTIVOS_CAMBIOS_TITULARES` tiene `MOTIVO`, `ES_TRANFERENCIA_CONTRATO` y `ES_FALLECIMIENTO`.
`PROC_LIST_CESION_DERECHOS_TEPIC` y `PROC_CONSULTA_CAMBIO_TITULAR` leen estas tablas, pero ninguno sirve tal
cual: el primero devuelve un solo trámite y el segundo filtra por fecha y sucursal, no por cliente.

Verificado en Tepic (2026-10-19):
- Motivos: 1 CESION VOLUNTARIA (transferencia 1, fallecimiento 0), 2 SOLICITUD DE CLIENTE (0, 0),
  3 JUICIO INTESTAMENTARIO (1, 1).
- El motivo está cargado en todas las filas del trámite, no solo en la del cedente.
- Trámites por `ES_CAMBIO_TITULAR` / motivo de transferencia: 1/sí 91, 1/no 12, 0/sí 3, 0/no 232.
- `TIPO_CAMBIO` solo tiene Eliminación (261), Inserción (787) y Modificación (40).
- Trámites de referencia (`HIST_CONTRATOS_CLIENTES`):

| Trámite | Contrato | Cliente | ORDEN | TIPO_CAMBIO | Motivo |
|---|---|---|---|---|---|
| 190 | 44614 | 25798 | 1 | Eliminación | JUICIO INTESTAMENTARIO |
| 190 | 44614 | 43372 | 2 | Inserción | JUICIO INTESTAMENTARIO |
| 190 | 44614 | 123698 | 3 | Modificación | JUICIO INTESTAMENTARIO |
| 191 | 44613 | 25798 | 1 | Eliminación | JUICIO INTESTAMENTARIO |
| 191 | 44613 | 43372 | 2 | Modificación | JUICIO INTESTAMENTARIO |
| 191 | 44613 | 123698 | 3 | Modificación | JUICIO INTESTAMENTARIO |
| 293 | 7499 | 1254 | 1 | Eliminación | JUICIO INTESTAMENTARIO |
| 293 | 7499 | 59325 | 255 | Eliminación | JUICIO INTESTAMENTARIO |
| 293 | 7499 | 250315 | 1 | Inserción | JUICIO INTESTAMENTARIO |
| 294 | 7499 | 250315 | 1 | Eliminación | CESION VOLUNTARIA |
| 294 | 7499 | 250318 | 1 | Inserción | CESION VOLUNTARIA |
| 294 | 7499 | 250321 / 250322 / 250323 | 2 / 3 / 4 | Inserción | CESION VOLUNTARIA |

  Hoy, en `CONTRATOS_CLIENTES` de 44613 y 44614, 43372 está en `ORDEN` 1 y 123698 en `ORDEN` 2.

DESARROLLO (base `ISO8859_1`) no tiene datos de cesiones: `MOTIVOS_CAMBIOS_TITULARES` está vacía.
`HIST_CONTRATOS_CLIENTES` tiene índices por `COD_CLIENTE`, `COD_CONTRATO` y `COD_CAMBIO_TITULAR`.

Formulario (`1002011519`): `GRILLAHOJA2` (`10020269`) está en el panel `10020273` "Propuesta, Parcelas" junto
con `obsProp` y los botones "Ver Parcela" y "Contrato", dentro de la solapa `10020262` "Datos Generales".
`MostrarTablas()` llama a `limpiarGrillas()` y después a cada `cargar*()`, entre ellas `cargarContratosClientes()`.

## Goals / Non-Goals

**Goals:**
- SP nuevos y aislados, sin riesgo para los consumidores de `PROC_CONTRATOS_CLIENTES_PAR`.
- Toda la lógica de la cadena (qué es cesión, cedente, receptor, rol) en la base; el JS solo llena la grilla
  (BD-01).

**Non-Goals:**
- Cesiones migradas del sistema anterior (no están en `HIST_CONTRATOS_CLIENTES`).
- Filtrar por propuesta: la grilla depende solo del cliente consultado.

## Decisions

**Cesión = trámite con motivo `ES_TRANFERENCIA_CONTRATO = 1`.** Criterio definido por el equipo de
desarrollo. Reemplaza al de `ES_CAMBIO_TITULAR = 1` con filas en `ORDEN` 1 que usa
`PROC_LIST_CESION_DERECHOS_TEPIC`: ese criterio dejaba afuera 3 trámites con motivo de transferencia y metía 12
con motivo SOLICITUD DE CLIENTE. JUICIO INTESTAMENTARIO (también `ES_FALLECIMIENTO = 1`) entra como cesión,
confirmado por el desarrollador.

**Cedente: fila `ORDEN` = 1 con Eliminación o Modificación.** Sin cambios respecto de los SP de referencia;
la fila guarda el valor anterior, que es el titular que cede. `FIRST 1` por `COD_HISTORIAL`.

**Receptor: fila Inserción o Modificación de menor `ORDEN`, sin contar al cedente.** La regla "Inserción en
`ORDEN` 1" de los SP de referencia no encuentra al receptor cuando entra en otro orden y el sistema reacomoda
después (trámite 190: Inserción en `ORDEN` 2) ni cuando ya era cotitular y pasa a titular (trámite 191:
Modificación en `ORDEN` 2). Las Eliminaciones fuera de `ORDEN` 1 (trámite 293, `ORDEN` 255) no participan.
`RECEPTOR_INFERIDO` = 1 marca los casos que no son una Inserción en `ORDEN` 1. Alternativas descartadas:
"Inserción de menor `ORDEN`" (falla en 191) y "titular actual del contrato" (depende del estado de hoy, no del
trámite, y falla en contratos cedidos más de una vez).

**Contratos del cliente desde `HIST_CONTRATOS_CLIENTES`, en cualquier `ORDEN`.** El cedente ya no figura en
`CONTRATOS_CLIENTES` del contrato que cedió, y el receptor puede tener su fila fuera de `ORDEN` 1 (43372). Se
toman como candidatos los contratos donde el cliente tiene alguna fila en un trámite de cesión, y se muestran
solo si es cedente o receptor de al menos una cesión: 123698, solo modificado en `ORDEN` 3, no ve los
contratos 44613/44614.

**Un privado que arma la cadena y un público que filtra.** `PRV_GET_CESIONES_X_CONTRATO(COD_CONTRATO)` arma la
cadena de un contrato; `PROC_GET_CESIONES_X_CLIENTE(COD_CLIENTE)` lo usa dos veces por contrato candidato
(para decidir si el cliente participa y para devolver la cadena con `ROL`). Así la regla de cedente/receptor
vive en un solo lugar. Alternativa descartada: un único SP con la lógica duplicada en el filtro. El privado
lleva encabezado con Precondiciones/Postcondiciones (`firebird-conventions`); como es de solo lectura, no
lanza excepciones.

**Comparar `TIPO_CAMBIO` con `STARTING WITH 'Inserci'`/`'Eliminaci'`/`'Modificaci'`.** La base es
`ISO8859_1` y los literales acentuados dejan de coincidir si el script se guarda o ejecuta en UTF-8 (ver
`db-scripts/README.md` - Rollback). En Tepic solo existen esos tres valores, así que el prefijo no genera
falsos positivos.

**Contrato del SP público: parámetro `COD_CLIENTE` sin `P_`, sin `RESULTADO`/`MENSAJE_ERROR`.** Igual que
`PROC_GET_SERV_ADQ_DISP_X_CLI`/`PROC_GET_SERV_UTIL_X_CLI_PROP` del mismo formulario: consulta de solo lectura
que alimenta una SELGRID. Nombres de 27 caracteres (límite 31). El webservice se llama igual que el SP público
(`jk3-javascript-conventions`). Salida: `COD_CONTRATO`, `COD_CAMBIO_TITULAR`, `NRO_TRAMITE`, `FECHA_CESION`
(DATE), `MOTIVO`, `COD_CLIENTE_CEDENTE`, `CEDENTE` ("código - nombre"), `COD_CLIENTE_RECEPTOR`, `RECEPTOR`,
`RECEPTOR_INFERIDO` (0/1), `ROL`.

**Panel propio entre `10020273` y `10020274`.** Poner la grilla dentro de `10020273` la separaría de `obsProp`
y de los botones que operan sobre `GRILLAHOJA2`. Panel `1117412402` "Cesiones de derechos" (ORDEN 2) con
`GRILLA_CESIONES` (`1117412403`), y el panel `10020274` en ORDEN 3. Columnas: Contrato y Trámite como INPUT
INT (códigos, CTRL-03); Fecha, Cedente, Receptor, Rol y Motivo como texto. `COD_CAMBIO_TITULAR`, los códigos
de cliente y `RECEPTOR_INFERIDO` no se muestran.

**JS: `cargarCesionesCliente(CodCliente)`.** En `eventos/1002011519-FORM_SCRIPTS.js`, con el patrón de
`cargarServiciosUtilizados()`: `WebserviceJKMT.Ejecutar('PROC_GET_CESIONES_X_CLIENTE', { COD_CLIENTE }, ...)`,
`formatearFecha()` sobre `FECHA_CESION` y `FuncionesGrillas.llenarGrilla('GRILLA_CESIONES', resultados)`.
Se llama desde `MostrarTablas()` después de `cargarContratosClientes()`, y `GRILLA_CESIONES` se agrega a
`limpiarGrillas()`. El callback de error usa `BSAlert`, no `alert` (el resto del archivo usa `alert`; no se
corrige en este change).

## Risks / Trade-offs

- [La regla del receptor sale de 4 trámites (190, 191, 293, 294) y el equipo todavía no la confirmó] → La
  columna `RECEPTOR_INFERIDO` identifica los casos fuera de la regla simple y la task 6.1 los verifica contra
  Tepic; si el equipo define otra regla, solo cambia `PRV_GET_CESIONES_X_CONTRATO`.
- [Un trámite de cesión que solo inserte filas en `ORDEN` 255 o similares tomaría a esa persona como
  receptor] → No hay casos así en los datos revisados; `RECEPTOR_INFERIDO` = 1 los dejaría marcados.
- [DESARROLLO no tiene datos de cesiones] → Los SP compilan y devuelven vacío acá; la validación funcional se
  hace contra Tepic o con datos de prueba (`db-scripts/consultageneralcliente/datos-prueba/`, si el
  desarrollador decide armarlos).
- [Rendimiento: el público llama dos veces al privado por contrato candidato] → El volumen por cliente es chico
  (pocos contratos y trámites) y los filtros van por índices de `COD_CLIENTE`, `COD_CONTRATO` y
  `COD_CAMBIO_TITULAR`.

## Problemas existentes detectados (fuera de alcance)

Encontrados durante la prueba en Tepic (2026-10-19); no los causa este change y quedan para un ticket aparte:

- **Guardar de "Contactos de Cobranza"** (`BTN_GUARDAR_CC_CLICK`, visible tras el botón "+"): al guardar con
  Agenda, Hasta y Hora vacías, `PROC_GRABAR_MENSAJE_EVENTO` responde "The input string '' was not in a correct
  format" (un parámetro `Integer` llega como `''`; candidatos: `COD_CLIENTE` si la global `CodCliente` quedó en
  `""`, o `COD_CATEGORIA_MENSAJE`). No lo causa este change: el botón toma el cliente de `CodCliente` (declarada
  con `var`, nunca `undefined`), no de `#COD_CLIENTE`. Diagnóstico pendiente con F12 → Network.
- **Desplegable "Agenda"** (`AGENDA_CC`, filtrado desde `CATEGORIA_CC_ONSELECTITEM`): en Tepic testing no mostró
  opciones; falta confirmar si no hay agendas configuradas para esa categoría o usuario.
- **Mensaje "Ningún dato disponible"** de las grillas: se ve con el carácter roto ("Ning�n") en todas las grillas
  del formulario (codificación del texto del componente de tablas).
