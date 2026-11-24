# Design

## Context

La motivación está en proposal.md, en "Why"; los requisitos, en las dos specs de `validar_montos_tpago/`.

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

Todo SQL va en `db-scripts/validar_montos_tpago/pendientes/`. Todos los objetos son nuevos: no hacen falta scripts de rollback, y el inverso va en el encabezado de cada script.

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
- **Salida:** `RESULTADOS` (un objeto por ítem: `codLinkTpago`, `codConfiguracion`, `estado`, `mensaje`) y totales por estado.
- **Helper HTTP:** `ApiPutJson(url, body, user, pass, out httpStatus)`, nuevo, igual que `ApiReversaPago` pero con body JSON. Loguea la URL y el body antes del `PUT` y la respuesta después; la clave no se loguea.
- **Convenciones .NET:** se aplican las compatibles con el runtime de funciones externas de JK3 (comentarios con el porqué y la fecha; nada hardcodeado, todo por macros). El método `Ejecutar()` es síncrono, impuesto por `BaseFuncionesCSharp`. Por eso se mantiene el `.Result` que ya usan `ApiAutBearer` y `ApiReversaPago`: es una excepción del runtime, no un criterio nuevo.

### D6. `LINKS_TPAGOS.MONTO` se sincroniza solo con éxito real
Con `ACTUALIZADO`, el monto local pasa a ser el que acaba de aceptar Bancard, y el contrato sale del listado. Con `SIMULADO` no se toca: si se tocara, una prueba en DESARROLLO desincronizaría el dato local de Bancard y escondería la diferencia. Con los errores tampoco se toca.

### D7. Macro propia `TPAGACTSIM`, no reutilizar `TPAGREVSIM`
Las dos simulaciones se prenden y apagan en momentos distintos: la de reversa está en 1 en DESARROLLO por las pruebas pendientes del otro change. Una macro por acción evita que una prueba de reversa deje simulando las actualizaciones, o al revés. La macro se crea en 0. En DESARROLLO se pone en 1 solo para la prueba de punta a punta, y se vuelve a 0 al terminar.

### D8. Formulario: SELGRID con multiselección y modal de confirmación

**Estructura:**
- Formulario sin tabla (no ABM).
- Filtro `TXT_DIAS` (INPUT INT, 30 por defecto) y `BTN_BUSCAR`.
- `GRILLA_DIF_MONTOS`, una SELGRID (GRID-01) llenada con `FuncionesGrillas.llenarGrilla` desde el webservice `PROC_LIST_DIF_MONTOS_TPAGO`, con `FuncionesGrillas.modoMultiseleccion(true, "GRILLA_DIF_MONTOS")`, como `GRILLA_REINTENTOS` en `abm/LINKS_TPAGOS`.

**Columnas:**
- Importes con `jk_Numero` (GRID-02, EVT-01).
- La fecha formateada en `ONPINTARCELDA` (EVT-03).
- `COD_LINK_TPAGO` y `PERMITE_ACTUALIZAR`, ocultas.

**Filas bloqueadas:** que una fila con `PERMITE_ACTUALIZAR = 0` no se pueda marcar se resuelve al aplicar, según lo que admita `FuncionesGrillas` y `skills/esquema-eventos.json` del formulario. La regla se cumple igual en tres capas:
- el JS descarta del lote las filas con `PERMITE_ACTUALIZAR = 0` y lo avisa;
- `PROC_VAL_ACT_MONTO_TPAGO` las rechaza;
- `ONPINTARCELDA` muestra el `MOTIVO_BLOQUEO` resaltado.

**Confirmación:** `BTN_ACTUALIZAR_BANCARD` abre `MODAL_CONFIRMAR_ACT`, con cantidad y suma de diferencias, y los botones `BTN_CONFIRMAR_ACT` / `BTN_CANCELAR_ACT`. Se usa un modal porque no hay `BSConfirm`; es el mismo criterio que `MODAL_REVERSA`.

**Funciones en `FORM_SCRIPTS`:**
- `buscarDiferenciasMontos()`
- `abrirConfirmacionActualizacion()`
- `actualizarMontosTpago()`: arma tandas de 50, llama a `WebserviceJKMT.FuncionExterna("LINKS_TPAGOS", {ACCION: "ACTUALIZAR_MONTO", ITEMS, COD_USUARIO}, ok, error)` de forma secuencial, acumula los resultados, muestra el resumen con `BSAlert` y recarga la grilla.

Cada llamada recibe su propio objeto de parámetros (EVT-02). Los eventos de los controles solo llaman a estas funciones.

## Risks / Trade-offs

- **Un documento con más de un cliente, o un link a nombre de otra persona, puede dar un falso positivo.** → El SP vincula por documento igual que `TPAGO_EVENTO`, así que el listado refleja cómo se imputa hoy. Además, el usuario ve nombre, documento y alias antes de confirmar, y la ambigüedad bloquea la actualización.
- **El monto de Bancard puede haberse cambiado por fuera** (desde el portal) y `LINKS_TPAGOS.MONTO` estar desactualizado. → Que Bancard reciba un `amount` igual al que ya tiene no es dañino. El riesgo es que el listado muestre una diferencia que no existe, o esconda una real. Mitigación posterior, no en este change: consultar el link en Bancard antes de listarlo.
- **Una actualización exitosa cambia lo que se cobra desde el próximo débito.** → Hay confirmación explícita en el modal, revalidación en el servidor, auditoría completa y, para las pruebas, modo simulación.
- **Las tandas secuenciales pueden tardar** (una llamada HTTP por ítem). → El tope de 50 por llamada mantiene cada invocación corta. `#CARGANDO` queda visible mientras se procesa.
- **Puede fallar el registro después de que Bancard aceptó** (`ACTUALIZADO_SIN_REGISTRO`). → Es poco probable, porque `PROC_INS_ACT_MONTO_TPAGO` solo inserta y actualiza por PK. Se informa al usuario y queda en `LogTPago`. Al buscar de nuevo, la fila sigue apareciendo con el monto viejo local: hay que conciliarla a mano.
- **Los datos de DESARROLLO terminan en abril de 2026.** → Las pruebas usan `P_DIAS` amplio (365). La prueba real con Bancard se hace en producción con una suscripción propia de prueba, como en el change de reversa.

## Migration Plan

1. Aplicar en DESARROLLO los scripts de `db-scripts/validar_montos_tpago/pendientes/`, en orden y con `jkmate-apply` (confirmación del desarrollador).
2. Publicar `codigo/LINKS_TPAGOS.cs` desde el IDE JK3. Lo hace el desarrollador.
3. Crear el formulario y compilarlo.
4. Prueba de punta a punta con `TPAGACTSIM = 1`, y después la macro vuelve a 0.
5. **Producción:** un script de despliegue con los mismos objetos y la macro en 0; publicar la función externa y migrar el formulario. Después, una prueba con una suscripción propia.

**Rollback:**
- La tabla, el generador, el trigger, los SPs y la macro son nuevos y se borran con el inverso de cada encabezado.
- La función externa vuelve a su `COD_MODIFICACION` anterior desde el IDE JK3.
- Los montos ya actualizados en Bancard no se revierten solos: con `ACT_MONTOS_TPAGOS` se puede reconstruir el monto anterior de cada link.

## Open Questions

- Si `FuncionesGrillas` permite deshabilitar la casilla de una fila puntual de una SELGRID multiselección. No cambia el comportamiento, que también está garantizado por el JS y el SP (D8); solo define cómo se ve.
- Si Bancard aplica el monto nuevo al débito del mes en curso cuando ya pasó el `debit_day`. La documentación no lo dice. Se confirma en la prueba de producción y no cambia el diseño.
