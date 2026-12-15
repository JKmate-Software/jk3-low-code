# Design

## Context

La motivación está en proposal.md, en "Why"; los requisitos, en las dos specs de `LINKS_TPAGOS/` (`diferencias-monto-suscripcion` y `actualizacion-monto-suscripcion`).

El estado actual que condiciona el diseño:

- **No hay vínculo directo entre link y contrato.** `LINKS_TPAGOS.CONTRATO` está siempre en 0 en ODONTOS: solo se carga con el precompilador `PRJ_AMSA`, y `FORM_SCRIPTS` de `abm/LINKS_TPAGOS` oculta `txtCONTRATO` en los demás. El vínculo real es `LINKS_TPAGOS.NRO_DOCUMENTO = CLIENTES.NRO_DOCUMENTO`, el mismo que usa `TPAGO_EVENTO` para imputar el cobro (`TPAGO_EVENTO` busca `CONFIG_CUOTAS_PERIODICAS` con `F.IMPORTE = :AMOUNT` y `ESTADOS_DEUDAS.ACTIVA = 1`).
- **Links de suscripción en DESARROLLO.** Hay 1764 links con `PERIODICIDAD = 1`; 1150 están suscriptos (`FECHA_SUSCRIPCION` con valor) y vigentes (`FECHA_FIN >= hoy`), y de esos 948 tienen cobros. Los migrados (`MIGRADO = 1`) tienen `FECHA_FIN` 2070.
- **Los datos de DESARROLLO terminan en abril de 2026** (última cuota `TPAGO`: 2026-04-01). La consulta del desarrollador con 30 días devuelve vacío. Con 365 días, el cruce da 24 contratos con diferencia: 19 unívocos y 5 bloqueados (dos clientes con 2 contratos y 2 links, uno con 2 contratos y 1 link, uno sin contrato activo, entre otros).
- **La función externa `LINKS_TPAGOS`** (C#, `FUNCIONES_EXTERNAS`) ya despacha por `ParametroEntrada.ACCION`: vacía genera el link, `"REVERSAR"` reversa un pago (change `dencinaodo-links-tpagos-reversa-pagos`). Lee las credenciales y URLs de las macros `URLBTPAGO`, `USUAAPITP`, `PASSAPITP`, `TPAGCOMER` y `TPAGOSUCU`, y ya tiene `ObtenerMacroBooleana`, `FormatearMensajesTpago` y `Recortar`, que se reutilizan.
- **El servicio de Bancard** (doc. API TPago v3.14, págs. 40-45) es `PUT .../links/update-subscription-link`, con body `{subscription_link_alias, attrs: {amount, first_installment_amount, description, end_date, debit_day}}`, todos los `attrs` opcionales. Responde `{status: "success", subscription_link: {...amount...}}`, o `{status: "error", messages: [...]}`. No genera callback.

## Goals / Non-Goals

**Goals:**
- Que la comparación y la decisión de qué monto mandar vivan en la base de datos (BD-01). El JS y el C# no calculan montos.
- Que ningún monto que llegue de la pantalla se mande a Bancard: el servidor lo vuelve a calcular en cada ítem.
- Que haya traza de cada intento, aunque falle.
- Que la generación de links y la reversa no cambien.

**Non-Goals:**
- Modificar `debit_day`, `end_date`, `first_installment_amount` o la descripción del link.
- Resolver los casos ambiguos (varios links o contratos por cliente): se listan, pero se gestionan aparte.
- Cargar `LINKS_TPAGOS.CONTRATO` o cambiar cómo `TPAGO_EVENTO` elige el contrato.
- Corregir cobros ya imputados como pago parcial o saldo a favor por la diferencia.
- Actualizar desde este formulario links que no estén suscriptos o que estén vencidos.

## Decisions

### D1. Vínculo cliente↔link por `NRO_DOCUMENTO`, no por `CONTRATO` ni por `HIST_TPAGO`
- **Elegido:** `NRO_DOCUMENTO`, igual que `TPAGO_EVENTO`. Se toma el link de suscripción vigente más reciente del documento.
- **Alternativa `LINKS_TPAGOS.CONTRATO`:** descartada, porque está vacío en ODONTOS.
- **Alternativa `HIST_TPAGO.LINK_ALIAS` + `COD_CLIENTE`:** da el vínculo real del último cobro, pero deja afuera los links suscriptos que todavía no cobraron y depende del resultado de la imputación. Se descarta como base. Queda como posible mejora si `NRO_DOCUMENTO` diera falsos positivos.

### D2. Universo = la consulta del desarrollador, parametrizada en días
El SP parte de la consulta que ya usa el desarrollador: cuotas con `FECHA_CUOTA > CURRENT_DATE - P_DIAS`, imputadas con un comprobante de tipo `TPAGO` (`COD_TALONARIO_IMPUTACION` / `NRO_COMPROBANTE_IMPUTACION` → `COMPROBANTES` → `TIPOS_COMPROBANTES.CODIGO = 'TPAGO'`). `P_DIAS` sale de pantalla, con 30 por defecto. Así el listado coincide con lo que hoy se valida a mano y en DESARROLLO se puede probar con una ventana mayor.

### D3. Una fila por contrato; solo se puede actualizar el caso unívoco
Decisión del desarrollador: una fila por contrato. `PERMITE_ACTUALIZAR = 1` solo con exactamente un link vigente y exactamente un contrato activo del cliente (`FECHA_BAJA IS NULL` y `ESTADOS_DEUDAS.ACTIVA = 1`, el mismo criterio que `TPAGO_EVENTO`). Con más de un contrato, no se sabe si el link cobra uno, el otro o la suma. En DESARROLLO hay un caso con link de 167.000 y contratos de 95.000 y 150.000. Por eso no se elige automáticamente. `MOTIVO_BLOQUEO` explica cada caso. La regla se calcula en el SP de listado y se repite en `PROC_VAL_ACT_MONTO_TPAGO`. El código se comparte en un SP privado (D4).

### D4. SPs y objetos de BD

**Convenciones** (`convenciones-jkmate:firebird-conventions`):
- nombres de hasta 31 caracteres, prefijos por función y parámetros con `P_`;
- contrato `RESULTADO`/`MENSAJE_ERROR` en los SPs que la función externa llama directamente;
- montos en `DECIMAL(18,3)`;
- sin `WHEN ... DO` y sin transacciones autónomas.

| Objeto | Largo | Rol |
|---|---|---|
| `ACT_MONTOS_TPAGOS` | 17 | Tabla de auditoría: un registro por intento, no por link |
| `GEN_ACT_MONTOS_TPAGOS` / `TR_ACT_MONTOS_TPAGOS_BI` | 21 / 23 | PK y fecha por defecto, igual que `REVERSAS_TPAGOS` |
| `PRV_GET_CTX_MONTO_TPAGO` | 23 | Privado. Dado `P_COD_CONFIGURACION`, devuelve el cliente, el documento, el importe, el link vigente más reciente y sus conteos, `PERMITE_ACTUALIZAR` y `MOTIVO_BLOQUEO`. Es la única implementación de D1 y D3 |
| `PROC_LIST_DIF_MONTOS_TPAGO` | 26 | Público, dataset de la grilla (webservice con el mismo nombre). Arma el universo D2, llama a `PRV_GET_CTX_MONTO_TPAGO` por contrato, filtra las diferencias y agrega la última actualización desde `ACT_MONTOS_TPAGOS`. Sin contrato `RESULTADO` (es un listado) |
| `PROC_VAL_ACT_MONTO_TPAGO` | 24 | Público, contrato `RESULTADO`/`MENSAJE_ERROR`. Llama a `PRV_GET_CTX_MONTO_TPAGO` y verifica cuatro cosas: que el link recibido sea el vigente del contrato, que `PERMITE_ACTUALIZAR = 1`, que el importe sea mayor que 0 y que los montos difieran. Devuelve `LINK_ALIAS`, `COD_CLIENTE`, `MONTO_ANTERIOR` y `MONTO_NUEVO` |
| `PROC_INS_ACT_MONTO_TPAGO` | 24 | Público, contrato `RESULTADO`/`MENSAJE_ERROR`. Valida el usuario y el estado, e inserta en `ACT_MONTOS_TPAGOS`. Solo con `ACTUALIZADO`, hace `UPDATE LINKS_TPAGOS SET MONTO = :P_MONTO_NUEVO` (D6) |
| Macro `TPAGACTSIM` | — | Booleana. En 1 no se llama a Bancard (D7) |

**El `UPDATE` de `LINKS_TPAGOS` dentro de `PROC_INS_ACT_MONTO_TPAGO`:**
- Es el único efecto sobre datos existentes.
- Va en el mismo SP que la auditoría, para que el registro y el cambio local sean atómicos.
- No revalida la ambigüedad, porque Bancard ya aceptó el cambio y lo local tiene que reflejarlo. Solo verifica que el link exista.

Todo SQL va en `db-scripts/validar_montos_tpago/` (carpeta con el nombre original de la pantalla; ya aplicados, en `aplicados/`). Todos los objetos son nuevos: no hacen falta scripts de rollback, y el inverso va en el encabezado de cada script.

### D5. Acción `ACTUALIZAR_MONTO` en `LINKS_TPAGOS`, por lote

**Por qué en la misma función externa:**
- Se agrega una rama al despacho por `ACCION`, con el mismo patrón que `REVERSAR`.
- Una función nueva duplicaría la lectura de macros, la autenticación y los modelos.

**Entrada:**
- `ACCION = "ACTUALIZAR_MONTO"`;
- `ITEMS`, la lista `[{COD_LINK_TPAGO, COD_CONFIGURACION}]`;
- `COD_USUARIO`.

Va en una sola llamada por tanda, según la convención de no invocar en loop desde el JS. Si llegan más de 50 ítems, se rechaza el lote entero. El JS arma las tandas.

**Por ítem:**
1. `PROC_VAL_ACT_MONTO_TPAGO`. Con `RESULTADO = 0`, el ítem vuelve `NO_VALIDO` con el mensaje y no se registra (no hubo intento hacia Bancard).
2. Si `TPAGACTSIM = 1`, el estado es `SIMULADO`. Si no, el `PUT` con body `{subscription_link_alias, attrs: {amount}}`.
3. `PROC_INS_ACT_MONTO_TPAGO`, chequeando `RESULTADO`. Si falla el registro de un `ACTUALIZADO` (Bancard ya cambió el monto), el ítem vuelve con el estado `ACTUALIZADO_SIN_REGISTRO` y el error, y queda en el log de la función para corregirlo a mano.

**Interpretación de la respuesta:**

| Respuesta | Estado |
|---|---|
| `status = "success"` | `ACTUALIZADO` |
| `status = "error"` | `ERROR_API`, con los mensajes formateados con `FormatearMensajesTpago` |
| Excepción de comunicación o cuerpo no interpretable | `ERROR_COMUNICACION` |

- **Aislamiento:** cada ítem va en su propio `try/catch`, así que un error no corta el lote.
- **Salida:** `RESULTADOS`, con un objeto por ítem: `COD_LINK_TPAGO`, `COD_CONFIGURACION`, `ESTADO` y `MENSAJE`, en mayúsculas como el resto de `ParametroEntrada`. Newtonsoft los serializa con su camelCase raro (`coD_CONFIGURACION`), y el JS los lee con `campoRespuesta`, que no distingue mayúsculas, igual que en la reversa. También van los totales por estado.
- **Helper HTTP:** `ApiPutJson(url, body, user, pass, out httpStatus)`, nuevo, igual que `ApiReversaPago` pero con body JSON. Loguea la URL y el body antes del `PUT` y la respuesta después; la clave no se loguea.
- **Convenciones .NET:** se aplican las compatibles con el runtime de funciones externas de JK3 (comentarios con el porqué y la fecha; nada hardcodeado, todo por macros). El método `Ejecutar()` es síncrono, impuesto por `BaseFuncionesCSharp`. Por eso se mantiene el `.Result` que ya usan `ApiAutBearer` y `ApiReversaPago`: es una excepción del runtime, no un criterio nuevo.

### D6. `LINKS_TPAGOS.MONTO` se sincroniza solo con éxito real
Con `ACTUALIZADO`, el monto local pasa a ser el que acaba de aceptar Bancard, y el contrato sale del listado. Con `SIMULADO` no se toca: si se tocara, una prueba en DESARROLLO desincronizaría el dato local de Bancard y escondería la diferencia. Con los errores tampoco se toca.

### D7. Macro propia `TPAGACTSIM`, no reutilizar `TPAGREVSIM`
Las dos simulaciones se prenden y apagan en momentos distintos: la de reversa está en 1 en DESARROLLO por las pruebas pendientes del otro change. Una macro por acción evita que una prueba de reversa deje simulando las actualizaciones, o al revés. La macro se crea en 0. En DESARROLLO se pone en 1 solo para la prueba de punta a punta, y se vuelve a 0 al terminar.

### D8. Solapa "Diferencias de monto" en `abm/LINKS_TPAGOS`, con grilla y confirmación en línea

Decisión del desarrollador (2026-11-24): la pantalla va dentro del formulario de TPago que ya existe, en una solapa aparte, con grilla y sin modal. Antes se planeaba un formulario nuevo `validar_montos_tpago` con modal de confirmación.

**Solapas.** Hoy `abm/LINKS_TPAGOS` (1119813980) no tiene solapas: todo está en la raíz. Se crea con `crear_control`:
- `TAB_LINKS_TPAGOS`, un `TABCONTAINER` (12), en la raíz, con orden 1;
- `TAB_LINKS` ("Links"), un `TABPANEL` (13): con `mover_control` recibe los controles raíz visibles de hoy, `FECHADESDE`, `FECHAHASTA`, `NUMERODOCUMENTO`, `NOMBRECL`, `BTNBUSCAR`, `CONTROL_FORM_111982859` (Reintentar), `CONTROL_FORM_111982823` (Agregar), `GRILLALINK` y `CONTROL_FORM_111251133` (DIV con `BTN_EXPORTAR`), en su orden actual;
- `TAB_DIF_MONTOS` ("Diferencias de monto"), un `TABPANEL` (13): los controles nuevos.

Los modales (`MODALAGREGAR`, `MODAL_DETALLE`, `MODAL_REINTENTOS`, `MODAL_REVERSA`) y `CARGANDO` quedan en la raíz: son ventanas flotantes y no conviene que dependan de una solapa. Mover no cambia los `ID`, así que el JS existente (`$("#...")`, `FuncionesGrillas.*("GRILLALINK")`) y los eventos siguen apuntando a lo mismo. El riesgo está en el layout, y se cubre con la regresión manual de la solapa "Links".

**Contenido de `TAB_DIF_MONTOS`:**
- Filtro `TXT_DIAS` (INPUT INT, 30 por defecto, `col-md-2`), `BTN_BUSCAR_DIF` y `BTN_ACTUALIZAR_BANCARD`. El nombre `BTN_BUSCAR_DIF` es para no confundirlo con el `BTNBUSCAR` que ya existe.
- `GRILLA_DIF_MONTOS`, una SELGRID (GRID-01) llenada con `FuncionesGrillas.llenarGrilla` desde el webservice `PROC_LIST_DIF_MONTOS_TPAGO`, con `FuncionesGrillas.modoMultiseleccion(true, "GRILLA_DIF_MONTOS")`, como ya hace `GRILLA_REINTENTOS` en el mismo formulario.
- `PNL_CONFIRMAR_ACT`: un DIV (10) debajo de la grilla, oculto por defecto, con `LBL_RESUMEN_ACT` (STATIC), `BTN_CONFIRMAR_ACT` y `BTN_CANCELAR_ACT`.

La solapa no consulta sola al entrar: la consulta recorre las cuotas del período y no tiene sentido pagarla en cada apertura del formulario.

**Columnas:**
- Importes con `jk_Numero` (GRID-02, EVT-01).
- La fecha formateada en `ONPINTARCELDA` (EVT-03).
- `COD_LINK_TPAGO`, `COD_CLIENTE` y `PERMITE_ACTUALIZAR`, ocultas.

**Filas bloqueadas:** que una fila con `PERMITE_ACTUALIZAR = 0` no se pueda marcar se resuelve al aplicar, según lo que admita `FuncionesGrillas` y `skills/esquema-eventos.json` del formulario. La regla se cumple igual en tres capas:
- el JS descarta del lote las filas con `PERMITE_ACTUALIZAR = 0` y lo avisa;
- `PROC_VAL_ACT_MONTO_TPAGO` las rechaza;
- `ONPINTARCELDA` muestra el `MOTIVO_BLOQUEO` resaltado.

**Confirmación en línea, sin modal:** `BTN_ACTUALIZAR_BANCARD` valida la selección, arma `LBL_RESUMEN_ACT` (cantidad y suma de diferencias) y muestra `PNL_CONFIRMAR_ACT`. Mientras está visible, se deshabilita `BTN_ACTUALIZAR_BANCARD`. `BTN_CONFIRMAR_ACT` envía y `BTN_CANCELAR_ACT` oculta la barra. Si el usuario cambia la selección o vuelve a buscar, la barra se oculta, para que nunca se confirme un resumen viejo. Es el mismo resguardo que daba el modal, pero sin sacar al usuario de la grilla.

**Funciones nuevas en `FORM_SCRIPTS`** (se agregan al final del `.js` existente, que se escribe completo y se relee contra el original):
- `buscarDiferenciasMontos()`
- `mostrarConfirmacionActualizacion()`
- `ocultarConfirmacionActualizacion()`
- `actualizarMontosTpago()`: arma tandas de 50, llama a `WebserviceJKMT.FuncionExterna("LINKS_TPAGOS", {ACCION: "ACTUALIZAR_MONTO", ITEMS, COD_USUARIO}, ok, error)` de forma secuencial, acumula los resultados, muestra el resumen con `BSAlert` y recarga la grilla.

Cada llamada recibe su propio objeto de parámetros (EVT-02). Los eventos de los controles solo llaman a estas funciones.

### D9. La actualización corre en el servidor, desde una cola: el usuario no espera

Decisión del desarrollador (2026-11-25): el usuario no tiene que quedarse en el formulario mientras se actualiza. Las tandas recorridas por el navegador quedan descartadas, porque si el usuario se va se corta todo.

**Cola en `ACT_MONTOS_TPAGOS`.** La tabla de auditoría (D4) pasa a ser también la cola (script 08):
- `COD_LOTE`, que sale de `GEN_LOTES_ACT_MONTO_TPAGO`;
- `FECHA_HORA_PROCESO`;
- estados nuevos `PENDIENTE`, `EN_PROCESO` y `NO_VALIDO`.

Cada intento sigue siendo una fila; la fila nace `PENDIENTE` y termina en su estado final.

**Flujo:**
1. **Confirmar** (`BTN_CONFIRMAR_ACT`): una sola llamada al webservice `PROC_INS_LOTE_ACT_MONTO_TPAGO`, con `P_ITEMS` en formato `COD_LINK_TPAGO;COD_CONFIGURACION`, una línea por fila (BLOB, según la convención de no llamar en loop).
   - El SP valida cada ítem con `PROC_VAL_ACT_MONTO_TPAGO`, rechaza los que ya tienen una actualización en curso y encola el resto como `PENDIENTE` bajo un lote nuevo.
   - Es instantáneo: el usuario ve "N en cola, M rechazadas" y puede seguir trabajando o cerrar el formulario.
2. **Disparo del proceso**: en seguida el JS llama a `WebserviceJKMT.FuncionExterna("LINKS_TPAGOS", {ACCION: "PROCESAR_PENDIENTES", COD_LOTE, COD_USUARIO})` y no bloquea la pantalla. El servidor procesa la petición completa aunque el navegador se vaya. Si el usuario sigue en el formulario, al terminar se refresca la grilla en silencio.
3. **La función externa, por cada ítem** de `PROC_LIST_PEND_ACT_MONTO_TPAGO(COD_LOTE)`:
   1. `PROC_SET_ACT_MONTO_TPAGO_INI`: toma el ítem (`EN_PROCESO`, con un UPDATE condicionado al estado, así no lo procesan dos corridas a la vez) y lo revalida. Si ya no corresponde, lo cierra como `NO_VALIDO` sin llamar a Bancard.
   2. El PUT a Bancard, o `SIMULADO` con `TPAGACTSIM` en 1.
   3. `PROC_SET_ACT_MONTO_TPAGO_FIN`: cierra el ítem y, solo con `ACTUALIZADO`, sincroniza `LINKS_TPAGOS.MONTO`.
4. **Reprocesar pendientes** (`BTN_REPROCESAR_PEND`): llama a `PROCESAR_PENDIENTES` sin lote. Retoma los `PENDIENTE` y los `EN_PROCESO` de hace más de 10 minutos (corrida cortada por reinicio o timeout). Reenviar a Bancard el mismo `amount` es inocuo.

**Estado visible.** `PROC_LIST_DIF_MONTOS_TPAGO` (script 09) muestra el último estado del link. Con `PENDIENTE` o `EN_PROCESO`, la fila sale con `PERMITE_ACTUALIZAR = 0` y el motivo "Actualizacion en curso (lote N)".

**Alternativas descartadas:**
- Un hilo en segundo plano dentro de la función externa: el runtime de JK3 no garantiza el contexto (conexión, log) después de que `Ejecutar()` devuelve.
- Un proceso programado externo: no existe en esta instalación y agregaría infraestructura.

`PROC_INS_ACT_MONTO_TPAGO` (script 06) queda sin uso, reemplazado por `PROC_SET_ACT_MONTO_TPAGO_INI`/`_FIN`. No va al despliegue de producción.

### D10. La referencia es el monto real de Bancard, consultado automáticamente

Decisión del desarrollador (2026-12-02), a partir de la prueba en producción: `LINKS_TPAGOS.MONTO` no está bien actualizado, así que compararlo contra el contrato da diferencias falsas (o esconde las reales). Lo que manda es lo que Bancard debita.

**Fuente.** `GET .../subscribers_report/{link_alias}` (doc. API TPago v3.14, págs. 75-77). Devuelve `subscribers_report[].subscription_link.amount` (el monto vigente, como texto) y el último pago. Es el mismo monto para todos los suscriptores del link: alcanza con el primero. Si el link no tiene suscriptores, la lista viene vacía y el monto no se puede conocer por esta vía (`NO_ENCONTRADO`).

**Dónde se guarda.** Tabla nueva `BANCARD_MONTOS_TPAGOS`, una fila por link (PK `COD_LINK_TPAGO`): `MONTO_BANCARD`, `ESTADO_CONSULTA` (`OK`, `NO_ENCONTRADO`, `ERROR_API`, `ERROR_COMUNICACION`), `HTTP_STATUS`, `MENSAJE_ERROR` y `FECHA_HORA_CONSULTA` (script 15). No se agregan columnas a `LINKS_TPAGOS`: es una tabla del sistema que se usa en otros lados, y así el cambio es solo aditivo. Con un error de consulta se conserva el último monto bueno, pero no se usa como referencia: solo vale con `ESTADO_CONSULTA = 'OK'`.

**Cuándo se consulta: automáticamente al buscar, en segundo plano.**
1. `buscarDiferenciasMontos()` llena la grilla ya, con lo último guardado.
2. Después dispara `LINKS_TPAGOS` con `ACCION = "CONSULTAR_BANCARD"` y `DIAS`, sin bloquear la pantalla. Un `LBL_CONSULTA_BANCARD` muestra el avance.
3. La función externa lee los links candidatos (`PROC_LIST_CAND_BANCARD_TPAGO`, el mismo universo del listado), consulta uno por uno y guarda cada resultado apenas lo tiene (`PROC_SET_MONTO_BANCARD_TPAGO`).
4. Al terminar, la grilla se vuelve a leer en silencio. Las búsquedas silenciosas no vuelven a consultar, así no hay bucle.

Por qué no se consulta dentro del listado: sería una llamada HTTP por link en una consulta de base de datos, sin forma de guardar el avance ni de cortarla.

**Límites que protegen a Bancard y a la pantalla.**
- **Caché de 15 minutos:** un link consultado bien hace menos de 15 minutos no se vuelve a consultar. Buscar varias veces seguidas no repite llamadas.
- **Tope de 150 links por llamada:** el resto se retoma en la próxima búsqueda. Como cada resultado se guarda al instante, una petición cortada no pierde lo hecho.
- Las consultas que dieron error se reintentan siempre en la búsqueda siguiente.

**Efecto en el resto del diseño.**
- `PRV_GET_CTX_MONTO_TPAGO` (script 16) devuelve `MONTO_BANCARD`, `FECHA_CONSULTA_BANCARD` y `ESTADO_CONSULTA_BANCARD`. `PERMITE_ACTUALIZAR` exige además que Bancard esté consultado bien; si no, `MOTIVO_BLOQUEO` dice "Monto de Bancard sin consultar" o el error (el listado lo reemplaza por "Sin monto de Bancard (consulta: …)", ver script 22). `MONTO_LINK` queda solo informativo.
- `PROC_LIST_DIF_MONTOS_TPAGO` (script 18): `DIFERENCIA = IMPORTE_CONTRATO - MONTO_BANCARD` y se listan las filas con monto de Bancard distinto del contrato. Salen 3 columnas nuevas al final; las anteriores no se mueven. **El cruce es solo contra Bancard (script 22, 2026-12-08):** nunca se compara contra `LINKS_TPAGOS.MONTO`. Si el contrato no tiene monto de Bancard (sin consultar o consulta fallida), la fila se lista igual para no esconderla, pero con `MONTO_BANCARD` y `DIFERENCIA` vacíos, `PERMITE_ACTUALIZAR = 0` y `MOTIVO_BLOQUEO` "Sin monto de Bancard (consulta: <estado>)". Antes (script 18) se usaba el monto del sistema como respaldo y la diferencia salía contra él.
- `PROC_VAL_ACT_MONTO_TPAGO` (script 17): `MONTO_ANTERIOR` es el de Bancard y se rechaza si la consulta tiene más de 2 horas. Como `PROC_SET_ACT_MONTO_TPAGO_INI` revalida con él, un ítem encolado que se procesa mucho después (por ejemplo con "Reprocesar pendientes") puede cerrar `NO_VALIDO` con ese motivo: es lo seguro, hay que volver a buscar.
- `PROC_SET_ACT_MONTO_TPAGO_FIN` (script 19): con `ACTUALIZADO` deja también `BANCARD_MONTOS_TPAGOS` en el monto nuevo, y la fila desaparece de la grilla sin esperar otra consulta.

**La grilla muestra**, en este orden: cliente, documento, contrato, link, `IMPORTE_CONTRATO`, `MONTO_BANCARD` ("Monto Bancard real"), `DIFERENCIA` ("Diferencia (contrato - Bancard)"), `MONTO_LINK` ("Monto sistema", informativo), estado y fecha de la consulta a Bancard, observación y la última actualización con su estado ("Estado actualización"). Así la diferencia se lee de corrido: contrato, lo que debita Bancard y la resta.

**Alternativas descartadas:**
- Botón "Consultar Bancard" manual: el desarrollador pidió que sea automático, porque nadie debería decidir con datos del sistema que se sabe que están desactualizados.
- Corregir `LINKS_TPAGOS.MONTO` desde Bancard: tocaría datos del sistema fuera de este change. Queda como mejora posible; hoy el monto del sistema solo se sincroniza al actualizar.

**Incertidumbres que se resuelven al probar con un link real:** si el servidor de Bancard acepta `page` y `per_page` en la dirección (la documentación los muestra en el cuerpo de un GET), y si hay un límite de llamadas por minuto con la cuenta. Ambas se ven en el log (`[BANCARD MONTO]`).

## Risks / Trade-offs

- **Un documento con más de un cliente, o un link a nombre de otra persona, puede dar un falso positivo.** → El SP vincula por documento igual que `TPAGO_EVENTO`, así que el listado refleja cómo se imputa hoy. Además, el usuario ve nombre, documento y alias antes de confirmar, y la ambigüedad bloquea la actualización.
- **El monto de Bancard puede haberse cambiado por fuera** (desde el portal) y `LINKS_TPAGOS.MONTO` estar desactualizado. → Que Bancard reciba un `amount` igual al que ya tiene no es dañino. El riesgo es que el listado muestre una diferencia que no existe, o esconda una real. Mitigación posterior, no en este change: consultar el link en Bancard antes de listarlo.
- **Una actualización exitosa cambia lo que se cobra desde el próximo débito.** → Hay confirmación explícita en la barra `PNL_CONFIRMAR_ACT`, revalidación en el servidor, auditoría completa y, para las pruebas, modo simulación.
- **Un lote grande puede tardar más que el timeout de la petición** (una llamada HTTP a Bancard por ítem). → No bloquea a nadie (D9): los ítems que no se llegaron a procesar quedan `PENDIENTE` y se retoman con "Reprocesar pendientes".
- **Puede fallar el cierre después de que Bancard aceptó.** → El ítem queda `EN_PROCESO` y queda en el log de la función. A los 10 minutos "Reprocesar pendientes" lo retoma y reenvía el mismo monto, lo cual es inocuo, y con eso se cierra.
- **Mover los controles existentes a `TAB_LINKS` puede romper el layout o algún selector del formulario de TPago que se usa a diario.** → Los IDs no cambian. Se compila, se relee `form.json`/`form.html` en frío y se hace la regresión manual de la solapa "Links" (búsqueda, detalle, reversa, reintentos, agregar, exportar) antes de dar la tanda por hecha. Si algo se rompe, se vuelve con `mover_control` a la raíz.
- **Los datos de DESARROLLO terminan en abril de 2026.** → Las pruebas usan `P_DIAS` amplio (365). La prueba real con Bancard se hace en producción con una suscripción propia de prueba, como en el change de reversa.

- **Una consulta a Bancard por cada link puede tardar o toparse con un límite de llamadas.** → Caché de 15 minutos, tope de 150 por llamada y guardado de a uno (D10). Lo que no se consultó queda marcado "sin consultar" y bloqueado: nunca se actualiza con un dato desconocido.
- **El monto de Bancard puede cambiar entre la consulta y la actualización** (por ejemplo, si alguien lo cambia en el portal). → La actualización manda el monto del contrato como valor final, así que el resultado no depende del anterior; solo se rechaza si la consulta tiene más de 2 horas.

## Migration Plan

1. Aplicar en DESARROLLO los scripts de `db-scripts/validar_montos_tpago/`. Hecho el 2026-11-24 con `jkmate-apply`; están en `aplicados/`.
2. Publicar `codigo/LINKS_TPAGOS.cs` desde el IDE JK3. Lo hace el desarrollador.
3. Agregar las solapas a `abm/LINKS_TPAGOS`, compilar y hacer la regresión de la solapa "Links".
4. Prueba de punta a punta con `TPAGACTSIM = 1`, y después la macro vuelve a 0.
5. **Producción:** un script de despliegue con los mismos objetos y la macro en 0; publicar la función externa y migrar `abm/LINKS_TPAGOS`. Después, una prueba con una suscripción propia.

**Rollback:**
- La tabla, el generador, el trigger, los SPs y la macro son nuevos y se borran con el inverso de cada encabezado.
- La función externa vuelve a su `COD_MODIFICACION` anterior desde el IDE JK3.
- En el formulario: los controles de `TAB_LINKS` vuelven a la raíz con `mover_control`, y la solapa nueva se desactiva (`ACTIVO = 0` con `modificar_control`; los eventos no se pueden borrar).
- Los montos ya actualizados en Bancard no se revierten solos: con `ACT_MONTOS_TPAGOS` se puede reconstruir el monto anterior de cada link.

## Open Questions

- Si `FuncionesGrillas` permite deshabilitar la casilla de una fila puntual de una SELGRID multiselección. No cambia el comportamiento, que también está garantizado por el JS y el SP (D8); solo define cómo se ve.
- Si Bancard aplica el monto nuevo al débito del mes en curso cuando ya pasó el `debit_day`. La documentación no lo dice. Se confirma en la prueba de producción y no cambia el diseño.
