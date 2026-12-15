# Design

## Context

- Motivación: `proposal.md`. Estado actual del formulario (mapa de controles, eventos y flujo) en
  `auditoria-conciliacion-bancaria.md` §5 y §7.5; SPs sincronizados de FUTURO64 en §9.
- Flujo actual de datos que se conserva: "Traer" genera dos fotos con `FILTRO`:
  `PROC_GEN_SEMI_CONCILIACION_BANC` (pendientes del sistema, `SEMI_CONCILIACIONES_BANCARIAS`, con
  `IMPORTE` neto del paso y `TIPO_SALDO` 'Debe'/'Haber' en óptica empresa) y
  `PROC_GEN_MOVIMIEN_CARTOL` (líneas del banco sin vínculo, `SEMI_CONC_CARTOLAS_BANCOS`, `DEBE` =
  abono, `HABER` = cargo, `TIPO_SALDO` en óptica banco). El manual usa `PROC_SET_SEMI_CONCILI_*` +
  `PROC_GRABAR_REL_CARTOLA` (graba con `SEL_TEMPORAL = 0`). Conciliados: `PROC_CONCILIACION_CARTOLAS_CONC`
  (sistema) y `PROC_GET_MOVIMIENTOS_CARTOL_TMP` (banco, con `CODIGO_INTERNO`); desconciliar:
  `PROC_ELIMINA_DET_CONCILIA_XCOD`.
- Convención confirmada con datos reales de FUTURO testing: sistema 'Debe' (ingreso) ↔ banco `DEBE`
  (abono); 'Haber' (egreso) ↔ `HABER` (cargo).
- DESARROLLO no tiene movimientos del sistema posteriores a 2021 en las cuentas con cartola: la
  prueba usa un período armado sobre Sudameris oct–nov 2021 (`datos-prueba/`).
- `DET_CONCILIACIONES_BANCARIAS`: PK (`COD_CONCILIACION_BANCARIA`, `ORDEN`), `SEL_TEMPORAL` NULL
  (histórico) / 1 (preconciliado sin guardar) / 0 (guardado). 68.602 filas históricas no se tocan.

## Goals / Non-Goals

**Goals:**
- Que el automático concilie lo inequívoco (más que hoy) y nunca duplique una línea del banco.
- Que el usuario vea qué pasó y resuelva lo pendiente sin trucos de pantalla.

**Non-Goals:**
- Cerrar el período y reporte de conciliación (change C).
- Limpieza de las tablas SEMI e índices (PC-08), concurrencia de dos usuarios en el mismo período
  (PC-22: `ORDEN = MAX + 1` dentro de la transacción del SP, igual que hoy).
- Desconciliar filas históricas sin vínculo con cartola (PC-09) y auditoría de borrados (PC-10).
- Tolerancia de importe; conciliación N:M; moneda extranjera (PC: compara contra moneda local).
- Retirar `PROC_CONCILIACION_CARTOLAS_JK3`, `PROC_SET_SEMI_*`, `PROC_GRABAR_REL_CARTOLA` o los
  reportes; cambiar `PROC_GEN_SEMI_CONCILIACION_BANC` y su cadena (§9: pendiente de revisión).
- Precompiladores `PRJ_SANTA_ROSA`/`PRJ_AREVALO` en el manual: se conservan sus excepciones
  (no formatear, saltear validaciones) tal como están.

## Decisions

**D1 — Motor nuevo al lado del viejo.** `PROC_CONCILIAR_AUTOMATICO` reemplaza en la pantalla a
`PROC_CONCILIACION_CARTOLAS_JK3` (que queda sin uso) en vez de modificarlo: su firma (una fila por
movimiento, `SUSPEND` intermedios) no sirve para devolver un resumen y sus 9 ramas por banco
desaparecen. Trabaja sobre las mismas fotos `FILTRO`. Dos pasadas (referencia; importe+fecha con
candidato único mutuo), cada una sobre lo que siga pendiente. *Alternativa*: corregir JK3 en su
lugar → más riesgo (es el SP sincronizado de FUTURO64) y no da resumen.

**D2 — Un privado para todas las altas.** `PRV_CONCILIAR_PAR` inserta `DET_CONCILIACIONES_BANCARIAS`
+ `CARTOLAS_BANCOS_DET_CONCILIA` con `SEL_TEMPORAL = 0` y marca las dos filas SEMI; lo usan el
automático y las sugerencias. Conserva el control de duplicado del automático anterior (mismo
movimiento ya conciliado → no inserta). El manual 1:N/N:1 sigue con `PROC_GRABAR_REL_CARTOLA`, que ya
graba guardado. *Alternativa*: reusar `PROC_GRABAR_REL_CARTOLA` para cada par → agrupa todo lo
seleccionado en un solo vínculo N:M.

**D3 — Referencias normalizadas, sin `FORMATO_IMPORTACION`.** Se compara `COD_MOVIMIENTO_BANCO` sin
ceros a la izquierda contra: `MOVIMIENTOS_FONDOS.SERIE` (vía `COD_MOVIMIENTO_FONDO`, sin parsear el
texto del comprobante), `NRO_CHEQUE` y `RIGHT(cupón, 6)` si es numérico. Importes comparados como
`NUMERIC(18,2)` (las SEMI de banco guardan `DOUBLE`).

**D4 — Tolerancia por cuenta en `CUENTAS_FONDOS`.** Columna `DIAS_TOLERANCIA_CONCILIACION SMALLINT
DEFAULT 3`, nullable; los SP leen `COALESCE(..., 3)` (el `DEFAULT` no se aplica a filas existentes).
Se edita desde Pre Conciliación (decisión del desarrollador) con `PROC_SET_TOLERANCIA_CUENTA`
(0–15). Default 3 por los datos de FUTURO testing (79 % de lo pendiente recuperable contra 55 % con
2). *Alternativa*: guardarla por período → habría que cargarla en cada período.

**D5 — Sugerencias de solo lectura + confirmación en bloque.** `PROC_LIST_SUGERENCIAS_CONCILIA`
devuelve, por movimiento pendiente, la línea del banco más cercana del mismo lado e importe dentro
de `MAXVALUE(tolerancia, 7)` días, con `DIAS` y `CANDIDATOS`. Puede proponer la misma línea del
banco a dos movimientos: `PROC_CONCILIAR_PARES` revalida cada par (pendiente, lado, importe) y omite
el segundo. Una sola llamada con un BLOB `codSistema;codBanco\n...` (convención: nada de llamadas en
loop).

**D6 — Sin paso "Guardar".** Todo lo nuevo se graba con `SEL_TEMPORAL = 0`. `PROC_GET_RESUMEN_CONCILIACION`
cuenta `SIN_GUARDAR` (`SEL_TEMPORAL = 1` del período, herencia del automático anterior) y la pantalla
ofrece "Confirmarlas" con `PROC_GRABAR_PRECONCILIACION` (existente) solo si hay. El reporte ya no se
imprime solo al guardar: queda el botón "Imprimir".

**D7 — Pantalla.** Mismo formulario, reestructurado con `crear_control`/`modificar_control`/
`eliminar_control` y `ORDEN` (no `mover_control`):
1. **Cuenta y período**: `ddlCuentasDeFondos`, `ddlConciliaciones` (rótulos "Cuenta bancaria",
   "Período"), HTMLBOX de estado (`#estadoPeriodo`: abierto/cerrado, extracto, pendientes, líneas
   del banco), tolerancia (INPUT INT + botón "Cambiar") y aviso de "sin confirmar".
2. **Conciliar**: botón "Traer pendientes y conciliar" + HTMLBOX `resumenConciliacion`.
3. **Pendientes**: dos SELGRID existentes (`GRILLAMOVIMIENTOSSISTEMAMANUAL`,
   `GRILLAMOVIMIENTOSCARTOLAMANUAL`) con columnas en lenguaje del banco (Fecha, Descripción, Débito
   (cargo), Crédito (abono), Nº operación/comprobante, Sugerencia), barra de totales de la selección
   (sistema, banco, diferencia) y botones "Conciliar selección" y "Conciliar sugerencias marcadas".
   La sugerencia se muestra como columna (★ + días) y "Marcar sugeridas" tilda los pares.
4. **Conciliados**: las grillas del modal (`GRILLAMOVIMIENTOSCARTOLA`, `GRILLAMOVIMIENTOSSISTEMA`)
   pasan a la pantalla, con "Desconciliar" por grupo; "Imprimir" (`ConciliacionBancaria`, con el
   check "Incluir conciliados", lógica unificada).
Se eliminan `MODAL_CONCIL`, `TABCONTAINER` 111121451 y sus botones, el DIV de fechas del extracto
(se muestran en el estado), el HTMLBOX 111121462 (CDN + documento HTML) y los eventos duplicados
(se deja un `ONPINTARCELDA`/`SELECCIONFILA` por grilla). Guía `ayudaPreConciliacion` con el estilo
de los pasos 1–3. Textos con acento como entidades HTML. Totales y columnas numéricas con
`jk_Numero` (EVT-01: sin formateo por código, salvo `PRJ_SANTA_ROSA` que ya lo excluye).

**D8 — JS.** `FORM_SCRIPTS` reescrito alrededor de funciones nuevas (`cargarPeriodo`,
`traerYConciliar`, `cargarPendientes`, `cargarSugerencias`, `conciliarSeleccion`,
`conciliarSugerencias`, `cargarConciliados`, `desconciliar`, `cambiarTolerancia`,
`confirmarSinGuardar`, `imprimir`) con `WebserviceJKMT.Ejecutar` asíncrono y `BSAlert`/`BSConfirm`;
el código anterior que se reemplaza queda comentado con fecha (convención), y el código muerto
listado en la auditoría (PC-19, visor de imágenes) se comenta en bloque. Sin `alert`, `fetch`,
`setTimeout` con texto. `CallWebServiceLocal` se reemplaza por `WebserviceJKMT.Ejecutar`.

**D9 — N-1 en origen.** `PROC_IMPORT_CARTOLA` graba `COALESCE(DEBE/HABER, 0)` y
`PROC_GEN_MOVIMIEN_CARTOL` etiqueta con `CASE COALESCE(CB.DEBE, 0)`: los dos, porque hay cartolas ya
importadas con NULL.

## Risks / Trade-offs

- [Dos movimientos del sistema iguales el mismo día con una sola línea del banco] → la regla de
  candidato único mutuo no concilia ninguno; quedan como sugerencia para que elija el usuario.
- [Referencia que coincide por casualidad (números cortos)] → exige además mismo lado e importe
  exacto.
- [Quitar "Guardar" cambia el hábito de los usuarios] → la guía lo explica; "Desconciliar" corrige.
- [`PROC_CONCILIACION_CARTOLAS_JK3` sigue en la base] → sin consumidores tras el change; se retira
  en un change aparte con su `JKMT_DONDE_SE_USA`.
- [Reestructurar un formulario grande con tools MCP] → foto previa de controles y eventos (tasks),
  compilación por tandas y verificación en frío; el formulario está tomado por el desarrollador.
- [Las 118 conciliaciones sin guardar en clientes] → el aviso "sin confirmar" las hace visibles.

## Migration Plan

1. Respaldos en `rollback/`; scripts 01–08 y el de `ImportarCartola` con confirmación (`jkmate-apply`).
2. Webservices y vínculos al formulario; datos de prueba y verificación del motor por SQL.
3. Estructura del formulario por tandas, eventos, compilación y verificación.
4. Prueba en pantalla con el período de prueba; luego script de despliegue para FUTURO testing.
Rollback: scripts de `rollback/`, `DROP` de los SP nuevos (en orden inverso) y de la columna, versión
anterior de los eventos (`COD_MODIFICACION`) y foto de controles.
