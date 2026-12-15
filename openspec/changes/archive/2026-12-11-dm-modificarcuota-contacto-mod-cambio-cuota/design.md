## Context

- `abm/ModificarCuota` (1111210252) concentra su lógica en el `FORM_SCRIPTS` (evento de formulario 1030). La afiliación activa sale del frame de búsqueda (1111210199) en `#TXTCOD_CONFIG`, y el usuario logueado está en la global `_cod_usuario` (ya la usa `btnGuardarFechaSus`). Las acciones llaman a sus SPs con `CallWebService` (sincrónico) y muestran el resultado con `BSAlert`.
- `MENSAJES_CLIENTES` tiene PK por trigger (`CRE_MENSAJES_CLIENTES`, `GEN_MENSAJES_CLIENTES`), `FECHA_HORA_CREO` por trigger (`TR_MENSAJES_CLIENTES_INS`), `MENSAJE` BLOB de texto y `COD_CONFIGURACION` opcional.
- Precedente de la categoría: `PROC_BAJA_CONTRATOS_JK3` en plenitud-test lee `CONFIGURACION_GENERAL.VALOR_ENTERO` de la macro `CATM_BAJAC` (referencia a `CAT_MENSAJE`) y, si es NULL, no graba el contacto. En DESARROLLO esa versión del SP y la macro no existen.
- `CONFIGURACION_GENERAL.MACRO` es `VARCHAR(10)`, `ETIQUETA` `VARCHAR(50)` NOT NULL, `MODULO` `VARCHAR(10)`, `TIPO_DATO` `VARCHAR(8)` NOT NULL, `VALOR_BOOLEANO` NOT NULL; la PK `COD_CONFIGURACION` la asigna el trigger `CRE_CONFIGURACION_GENERAL`.

## Goals / Non-Goals

**Goals:**
- Que el contacto lo arme y lo inserte un único SP nuevo, sin tocar los SPs de cada acción.
- Que el contacto se active por configuración (macro), sin precompilador.

**Non-Goals:**
- Corregir defectos existentes que se ven en el código y no cambian con este change:
  - `AgregarCuotas` valida la cantidad con `!= "" || != 0`, que siempre da verdadero;
  - `Btn_ActVencimiento` muestra "La sobre cuota fue generada";
  - `AgregarCuotas` no revisa el resultado de `generarCuotasPeriodicas`;
  - `PROC_ELIMINAR_CP` no devuelve resultado.
- Hacer atómica la acción con su contacto.

## Decisions

**D1. SP nuevo llamado desde el JS, no un INSERT dentro de cada SP de acción.**
`PROC_INS_CONTACTO_MOD_CUOTA` se invoca después del éxito de cada acción.
- Alternativa descartada: agregar el `INSERT` en los ~12 SPs de acción. Daría atomicidad, pero toca objetos compartidos con otros formularios (habría que correr `JKMT_DONDE_SE_USA`, armar rollbacks y asumir riesgo de regresión), y varios SPs no reciben el usuario.
- Costo: la acción y el contacto quedan en transacciones separadas (ver Riesgos).

**D2. Categoría desde la macro `CATM_MODCU` (`CONFIGURACION_GENERAL`), con NULL = no registrar.**
Sigue el patrón `CATM_BAJAC`, con `TABLA_REFERENCIA = CAT_MENSAJE` para que la configuración general ofrezca la lista de categorías.
- El nombre `CATM_MODCUO` no entra en `MACRO VARCHAR(10)`; queda `CATM_MODCU` (10 caracteres, como `CATM_BAJAC`).
- Alternativas descartadas: buscar la categoría por nombre ("MOD CAMBIO CUOTA"), que es frágil ante un renombre; hardcodear 2057, porque los códigos cambian entre bases; usar `PRJ_PLENITUD`, porque otro cliente no podría activarlo sin cambiar código.
- El script deja la macro con NULL. En Plenitud se carga 2057 desde la configuración general.

**D3. La lectura de la macro la hace el SP, no el JS.**
El JS llama siempre al webservice y el SP decide si inserta.
- Alternativa descartada: declarar la macro como requisito (`REQUISITS`) y no llamar al webservice cuando es NULL. Evitaría una llamada por acción en los clientes sin la macro, pero reparte la regla entre JS y SP. Una llamada extra después de una acción manual es despreciable.

**D4. Contrato del SP.**
- Firma: `PROC_INS_CONTACTO_MOD_CUOTA(P_COD_CONFIGURACION INTEGER, P_COD_USUARIO INTEGER, P_DETALLE BLOB SUB_TYPE 1) RETURNS (RESULTADO SMALLINT, MENSAJE_ERROR VARCHAR(500))`. Lo invoca directamente la app, así que usa el contrato `RESULTADO`/`MENSAJE_ERROR`.
- Orden de validación:
  1. Si la macro es NULL, devuelve `RESULTADO = 1` sin insertar y sin validar nada más.
  2. Valida que la categoría exista en `CAT_MENSAJE`, que la afiliación exista y que el usuario exista.
  3. Inserta.
- `P_DETALLE` es BLOB porque el detalle de una anulación masiva no tiene largo acotado; el webservice lo registra como tipo `Text`.
- El prefijo `CUOTA MODIFICADA DESDE MODIFICAR CUOTAS PERIODICAS - ` lo pone el SP, para que el texto fijo viva en un solo lugar.

**D5. Un helper en `FORM_SCRIPTS`: `registrarContactoModCuota(codConfiguracion, accion, detalle)`.**
- Llama sincrónicamente (`WebserviceJKMT.Ejecutar(..., false)`) a `PROC_INS_CONTACTO_MOD_CUOTA` con `P_DETALLE = accion + " - " + detalle` y `P_COD_USUARIO = _cod_usuario`.
- Devuelve `""` si salió bien, o el texto del aviso ("La operación se realizó pero no se pudo registrar el contacto: <motivo>").
- Cada acción concatena el aviso a su `BSAlert` de éxito existente, para no abrir dos modales seguidos. Donde hoy no hay mensaje de éxito (borrar descuento o gasto), muestra `BSAlert` solo si hay aviso.
- Es sincrónico porque el resto del formulario ya trabaja en forma sincrónica y el mensaje final necesita el resultado.
- Se usa `WebserviceJKMT.Ejecutar` y no `CallWebService` para cumplir la convención de red, sin migrar las llamadas existentes.

**D6. Detalle por acción**, con valores sin formato numérico por código (EVT-01):
- **Anular Cuota:** `CUOTA <c> PAGO <p>` por cada anulada, separadas por `, `. En la rama masiva (`row.length > 1`) se arma con `arrayAnulados` después del loop, y solo si `cantAnulados > 0`.
- **Partir Cuota:** `CUOTA <c> PAGO <p> - MONTO CUOTA <monto> - MONTO A DIVIDIR <montoPartir>`.
- **Sobre Cuota:** `CUOTA <c> PAGO <p> - MONTO SOBRE CUOTA <monto>`.
- **Generar cuotas:** `CANTIDAD <n> - HASTA <FECHA_HASTA_EMISION DD/MM/YYYY>`.
- **Actualizar datos de vencimiento:** los campos enviados en `getDtsFV()`, en formato `CAMPO=valor`.
- **Responsable de pago:** `CLIENTE <COD_CLIENTE> <nombre>`.
- **Suspendido hasta:** la fecha `DD/MM/YYYY`, o `SIN FECHA` si se vació.
- **Alta de descuento:** `<COD_CAT_DESCUENTO> <CONCEPTO> - <DESCUENTO> (<TIPO_DESCUENTO>) - DESDE <d> HASTA <h>`.
- **Baja de descuento:** `ORDEN <orden>`.
- **Alta de gasto:** `<COD_GASTO> - IMPORTE <importe> - DESDE <d> HASTA <h>`.
- **Baja de gasto:** `GASTO <codGasto>`.
- **Eliminar cuotas:** sin detalle adicional.

**D7. Edición de eventos sobre el VFS.**
- `FORM_SCRIPTS` y `btnGuardarFechaSus` (click, evento de control) ya existen: se reescriben con el código completo, editando el `.js` en `eventos/` si el formulario está montado, o con `crear_evento_formulario`/`crear_evento_control` con el código entero.
- Después se relee en frío contra el original, porque la compilación sale OK aunque falte código.
- En este checkout `JK3-ADA/Forms/1111210252-ModificarCuota/` no está montado; hay que tomarlo antes de implementar.

## Risks / Trade-offs

- [La acción y el contacto no son atómicos] -> Si falla el contacto, la acción queda hecha y el usuario ve el aviso con el motivo (spec "Aviso si falla el registro del contacto").
- [`PROC_ELIMINAR_CP` no informa si eliminó algo] -> El contacto se registra si la llamada no da error, aunque no hubiera cuotas sin imputar. Queda documentado en el spec.
- [El `FORM_SCRIPTS` de plenitud-test puede diferir del de DESARROLLO] -> Antes del pase, comparar el evento 1030 de ambas bases. Si difieren, resolver con el desarrollador antes de pisar Plenitud.
- [En clientes sin la macro hay una llamada de más por acción] -> Aceptado (D3).
- [Suspendido hasta deja dos contactos] -> `wsSetSuspendidoHasta` ya graba su propio contacto (categoría 0, sin `COD_CONFIGURACION`, "El Usuario X Modificó la fecha de Suspendido hasta a ..."). Se decidió con el desarrollador (2026-11-04, prueba en plenitud-test) mantener los dos: el nuevo es el único con categoría MOD CAMBIO CUOTA, y el existente no se toca.
- [Un `VALOR_ENTERO` que apunta a una categoría borrada] -> El SP devuelve error con mensaje claro en lugar de fallar por FK.

## Migration Plan

1. En DESARROLLO, con ok del desarrollador: aplicar los scripts de `db-scripts/ModificarCuota/pendientes/`, crear y linkear el webservice, y modificar los eventos.
2. Pase a plenitud-test por el procedimiento habitual: SP, fila de configuración, webservice y formulario. Configurar `CATM_MODCU = 2057` y probar ahí.
3. Rollback: volver a la versión anterior de los eventos (`COD_MODIFICACION` previo) o poner la macro en NULL, que desactiva el registro sin tocar código. El SP y la macro nuevos pueden quedar sin uso.
