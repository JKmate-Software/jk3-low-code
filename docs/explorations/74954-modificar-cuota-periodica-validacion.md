# Validación de ticket #74954 — MODIFICAR CUOTA PERIODICA EN JK3

**Veredicto:** Necesidad confirmada por el cliente el 2026-12-09 (msj 27083) → pasar a
`jkmate-explore`. Quedan dos definiciones de diseño (desde qué cuota y precio de categoría, ver
"Respuesta del cliente"). Prioridad subida a CRITICA el 2026-12-11.
(Veredicto anterior, 2026-11-25: Confirmar necesidad, con un bug real ya confirmado en la búsqueda,
que no se arregla "actualizando".)

Cliente: OASIS NORTE SA · Contacto: Jorge Umar · Formulario: Modificar Cuotas Periódicas
(`abm/ModificarCuota`, 1111210252) · Base analizada: `oasis-test` · Fecha: 2026-11-25

## Pedido literal
> SE NECESITA CORREGIR EL MONTO DE LAS CUOTAS PERIODICAS DE LOS CLIENTES, PERO AL MOMENTO DE
> SELECCIONAR LAS DISTINTAS MANERA DE BÚSQUEDA NO TRAE NINGÚN REGISTRO

Nota interna de soporte (16/10): "ese form se arregló hace poco, habría que actualizar".

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que la búsqueda de Modificar Cuotas Periódicas traiga registros. |
| **Solución implícita** | Ninguna explícita; soporte asume "actualizar el formulario". |
| **Objetivo / necesidad** | "Corregir el monto de las cuotas periódicas de los clientes" (plural). No dice si es un cliente mal cargado, un grupo o un aumento general. |
| **Contexto y motivo** | Sin datos: no dice cuántos clientes, por qué el monto está mal, ni qué cuotas (futuras, vencidas, impagas). |
| **Reglas o restricciones citadas** | Ninguna. |
| **Apertura** | No. |

## Señales de alerta

- **Reporta un error, pero puede ser otra interpretación**: se verificó y el error es real (ver
  abajo). Pero la causa no es una versión vieja del formulario, así que "actualizar" no lo arregla.
- **El cliente atribuye el problema a otra cosa / se copia otra solución**: la nota de soporte
  vincula el caso con un arreglo reciente (reescritura de `CONSULTA_CO_TITULAR_FILTRO` del
  13/10 en DESARROLLO). Ese arreglo apunta a otro problema (excluir protegidos) y no cubre el caso de
  Oasis.
- **Toca datos de cobranza**: corregir montos de cuotas ya generadas afecta saldos y cobranza.
- **Necesidad en plural, sin alcance**: "las cuotas de los clientes". Si es un cambio de precio
  general, este formulario (de a un contrato) no es la herramienta adecuada.
- **El formulario puede no hacer lo que buscan**: no tiene una acción "cambiar el monto de la cuota".
  Solo permite anular, eliminar, partir, sobrecuota, generar cuotas, vencimientos, y descuentos o
  gastos fijos (que recalculan con `PROC_APLIC_DESC_RECAR_CUO_PER`).

## Verificación en el sistema

**Constatado (oasis-test vs DESARROLLO):**
- La búsqueda está en el frame 1111210199 (`BuscNombre`, `BuscNroDocu`, `BuscCarnet`,
  `BuscNombreConfig`), que abre el browser `CONSULTA_CO_TITULAR_FILTRO` con
  `... WHERE ORDEN NOT IN (0)`. El JS del frame y del formulario es igual en ambas bases.
- En Oasis, `CONFIG_CUOTA_PER_CLIENTES` tiene **0 filas** (no maneja grupo familiar/adherentes);
  hay 5.760 afiliaciones activas en `CONFIG_CUOTAS_PERIODICAS`. En DESARROLLO hay 306.087.
- El SP `CONSULTA_CO_TITULAR_FILTRO` de Oasis (versión vieja) arma las búsquedas por nombre, documento
  y responsable sobre `CONFIG_CUOTA_PER_CLIENTES`, así que devuelven vacío. Probado: nombre
  'GALLEGO' y documento 7626066 → 0 filas.
- La búsqueda por carnet (42174) sí devuelve al titular, pero con `ORDEN = 0` (sale de
  `CONFIG_CUOTAS_PERIODICAS`), y el browser descarta `ORDEN 0`. Resultado: vacío en las 4 búsquedas.
- En DESARROLLO el SP ya delega en `CONSULTA_CO_TITULAR_FILTRO_JK3` (cambio del 13/10, para excluir
  protegidos). Aun así, un contrato sin adherentes devuelve al titular con `ORDEN 0` (probado con
  el último contrato activo), que el browser sigue descartando. La `_JK3` de Oasis es más vieja (no
  tiene `ES_PROTEGIDO`) y por nombre también devuelve vacío.
- Conclusión: llevar a Oasis la versión de DESARROLLO **no** alcanza. Falta que la búsqueda
  contemple contratos sin grupo familiar (titular solo en `CONFIG_CUOTAS_PERIODICAS`) y revisar el
  filtro `ORDEN NOT IN (0)` del browser, que es compartido.

**Sin verificar:**
- Dónde más se usa el browser `CONSULTA_CO_TITULAR_FILTRO` y el SP (cambiar el filtro de `ORDEN 0`
  afecta a todos los que lo usan; correr `JKMT_DONDE_SE_USA` antes de proponer).
- Si Oasis tiene un proceso de actualización masiva de precios/planes que resuelva la necesidad sin
  este formulario.
- No se revisaron capturas (el ticket no trae adjuntos).

## Alternativas

| Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|
| Actualizar el formulario/SP de Oasis con la versión de DESARROLLO (lo que sugiere soporte) | Nada: la búsqueda seguiría vacía | Falsa solución; se cierra el ticket sin resolverlo | Oasis |
| **Corregir la búsqueda para contratos sin grupo familiar** (incluir al titular de `CONFIG_CUOTAS_PERIODICAS` y no descartarlo por `ORDEN 0`, idealmente en un browser/SP propio del frame) **(recomendada como base)** | Que el formulario funcione en Oasis | Tocar browser/SP compartidos cambia otras pantallas: medir impacto | Todos los clientes que usan el frame o el browser |
| Sin desarrollo, mientras tanto: soporte corrige los montos puntuales | Casos aislados | Corrección manual sobre datos de cobranza | Solo los contratos indicados |
| Si es un cambio de precio general: actualización masiva por plan/servicio | Ajuste de muchos contratos a la vez | Requiere definir qué cuotas se tocan (futuras, impagas) | Oasis |

## Mensaje al cliente

> Hola Jorge, ¿cómo estás?
>
> Confirmamos el problema: en Modificar Cuotas Periódicas, la búsqueda no encuentra a los clientes de
> Oasis por ninguna de sus opciones. Ya ubicamos la causa y no se arregla solo con una actualización,
> así que vamos a corregir la búsqueda.
>
> Antes de avanzar, queremos asegurarnos de que esta pantalla sea la herramienta correcta para lo que
> necesitan. Entendemos que necesitan cambiar el monto que pagan los clientes por sus cuotas. Esta
> pantalla trabaja de a un contrato y no tiene una opción para cambiar el monto directamente: lo
> ajusta con descuentos o recargos fijos, o partiendo o agregando cuotas. Si el cambio es para muchos
> clientes, conviene otro camino. Para orientarnos:
>
> 1. ¿Es un cambio para algunos clientes puntuales o para todos (por ejemplo, un aumento de precio)?
> 2. Si son puntuales, ¿cuántos son aproximadamente y por qué quedó mal el monto?
> 3. ¿El nuevo monto aplica solo a las cuotas que vienen, o también a las ya generadas que no están
>    pagas?
> 4. ¿Nos pasan uno o dos clientes de ejemplo con el monto actual y el correcto?
>
> Saludos.

## Impacto (JKMT_DONDE_SE_USA, DESARROLLO, 2026-11-27)

- **Browser `CONSULTA_CO_TITULAR_FILTRO`**: lo usan 17 procesos (AsignarFechaAmnistia,
  BajaIndividual, ConsultaMostradorServiciosSociales, DlgBuscarContrado, EmisiondeComprobantes,
  ImpresionCertificadosCarnet, IngresoStock, ModificarCuota, OtorgamientoTurnos, SolicitudBaja,
  config_listado_impresion_certificado, emisioncomprobantev2, ficha_visaciones, gestorprevisaciones,
  imputyfacturacion, pagoreembolsovisacion, portal_prestadores).
- **SP `CONSULTA_CO_TITULAR_FILTRO`**: además de ese browser, lo usan los browsers
  `CONSULTA_CO_TITULARES`, `CONSULTA_CO_TITULAR_FILTRO_JK3` y `browserConsultaCoTitularFiltroWeb`,
  el webservice homónimo (≈20 procesos, entre ellos autorizacionreembolsos,
  generar_prorroga_afiliacion y otorgamiento_de_servicios) y el SP `PROC_BUSCAR_CONTRATO_SSAG`.
- **Conclusión**: no tocar el filtro `ORDEN NOT IN (0)` del browser ni el resultado del SP
  compartido. Opción preferida: browser (y si hace falta SP) propio para la búsqueda de
  ModificarCuota que incluya al titular de contratos sin grupo familiar.

## Respuesta del cliente (2026-12-09, msj 27083)

> LO que se necesita es similar a la ficha (cuotas periodicas sin restricción) de desktop, lo que nos
> habilita a corregir el monto de las cuotas por cliente. Además: se necesita actualizar el monto de
> las cuotas periódicas que aún no se ha cancelado, osea, deuda de cuotas periodicas.

(Repite las preguntas 1 y 3 sin contestarlas una por una; las respuestas se infieren del texto.)

- **Alcance**: por cliente (de a un contrato), no aumento general. Descarta la actualización masiva.
- **Cuotas alcanzadas**: las generadas e impagas ("deuda"), además del importe de las que vienen.
- **Referencia**: la ficha de desktop "cuotas periódicas sin restricción" (permite editar el
  importe). No se revisó cómo actualiza las cuotas ya generadas.

**Alternativa confirmada**: corregir la búsqueda del formulario **y** agregar una acción "cambiar
importe" por contrato que actualice el importe del contrato y las cuotas impagas modificables.

## Verificación adicional (oasis-test, 2026-12-11)

- **Lógica reutilizable**: `PROC_ACT_IMPORTE_CUOTA_PER` / `JKMT_ACT_IMPORTE_CUOTA_PER` (masivos,
  ad hoc para Necochea) ya definen qué cuota se puede modificar: `FECHA_PAGO`, `FECHA_RENDICION`,
  comprobantes de emisión/facturación/imputación, `COD_MOVIMIENTO_FONDO` y `COD_PREIMPRESION`
  nulos, `ANULADO = 0`, `PAGO = 1`. Actualizan `CONFIG_CUOTAS_PERIODICAS.IMPORTE`,
  `CUOTAS_PERIODICAS_SERVICIOS.IMPORTE` y `CUOTAS_PERIODICAS.MONTO`. `JKMT_` además pisa
  `CAT_CUOTAS_SERVICIOS` (precio de la categoría, afecta a todos): **no copiar esa parte**.
- **Precio de categoría (señal nueva)**: 5.902 de 5.906 contratos tienen
  `USAR_PRECIOS_CATEGORIA = 1`. `PROC_VALOR_CUOTA_PERIODICA` toma entonces el precio de
  `CAT_CUOTAS_SERVICIOS` e ignora `CONFIG_CUOTAS_PERIODICAS.IMPORTE`: cambiar solo el importe del
  contrato no se sostiene en las cuotas que se generen después. Para un importe individual hay que
  poner `USAR_PRECIOS_CATEGORIA = 0` y registrar el importe en `CONFIG_CUOTAS_PER_FECHAIMPORTE`
  (140 filas hoy), y el contrato deja de seguir los aumentos de su plan.
- **Volumen de deuda (señal nueva)**: en contratos activos hay 223.495 cuotas impagas (223.220
  vencidas, 275 futuras) en 4.338 contratos, ~51 por contrato, y ninguna tiene comprobante ni
  preimpresión: todas son "modificables" con el criterio de arriba. Sin un límite, cambiar el
  importe repreciaría años de deuda vieja. Pagos de los últimos 90 días: 2.891.
- 58 cuotas impagas tienen `PAGO > 1` (cuotas partidas): el criterio `PAGO = 1` las deja afuera.

## Ficha Delphi "Cuotas periódicas sin restricción" (2026-12-11)

Fuente: `C:\Delphi\moduloventas\FichaCuotasPeriodicasCompleto.pas` (hereda de
`FichaCuotasPeriodicas.pas`, dataset `TablaCuotasPeriodicas.pas`).

- Es la ficha completa del contrato (`CONFIG_CUOTAS_PERIODICAS`) en modo edición libre: campo
  `IMPORTE`, check `USAR_PRECIOS_CATEGORIA`, solapa "Fecha importe" (`CONFIG_CUOTAS_PER_FECHAIMPORTE`)
  y grilla de cuotas editable.
- **Cambio de monto = edición celda por celda** de `MONTO` (también gastos, descuento, punitorio) en
  la grilla de cuotas. Se graba con un UPDATE directo sobre `CUOTAS_PERIODICAS` (sin SP, sin
  recalcular nada más). Única restricción (`DbCuotasPeriodicasCanEditCell`): no deja cambiar importes
  si la cuota tiene comprobante de emisión, facturación o imputación. **No** controla `FECHA_PAGO`,
  `FECHA_RENDICION`, `COD_MOVIMIENTO_FONDO` ni preimpresión: es más laxa que el criterio de
  `PROC_ACT_IMPORTE_CUOTA_PER`.
- Botones extra: eliminar cuota (solo sin uso), "agregar pago" (parte una cuota en dos montos) y
  eliminar todas las cuotas no usadas salvo la mínima. JK3 ya cubre eliminar y partir.
- Al guardar deja un contacto "Modificó datos en cuotas sin restricciones" (`InsertarMensaje`).
- Para las cuotas futuras, el usuario de desktop destilda `USAR_PRECIOS_CATEGORIA` y carga
  importe/fecha-importe a mano. En Oasis 137 contratos ya tienen `CONFIG_CUOTAS_PER_FECHAIMPORTE`:
  ese camino se usa.
- `CUOTAS_PERIODICAS_SERVICIOS` es por contrato (`COD_CONFIGURACION`, `COD_SERVICIO`, `IMPORTE`),
  no por cuota. El trigger `TR_CUOTAS_PERIODICAS_UPD` solo historiza cambios de comprobantes: un
  cambio de `MONTO` no deja rastro en la base.

**Interferencia con otro change**: `dm-modificarcuota-contacto-mod-cambio-cuota` (tarea #6656, ticket
#74809, Plenitud) ya está implementado sin archivar y reescribió el `FORM_SCRIPTS` de ModificarCuota
(helper `registrarContactoModCuota`). Este change debe partir de esa versión y sumar su acción al
helper. Para pasar el formulario a Oasis hacen falta también `PROC_INS_CONTACTO_MOD_CUOTA`, su
webservice y la macro `CATM_MODCU` (hoy no existen en oasis-test). Sin ellos, cada acción mostraría
el aviso de falla de registro.

## Cómo encararlo (propuesta)

Un change sobre ModificarCuota (formulario en estado SOLICITUD APROBADA: se puede tomar), en dos
partes que se pueden entregar juntas:

1. **Búsqueda** (bloqueante: sin esto no se puede ni abrir un contrato en Oasis): browser + SP propios
   del frame de búsqueda que incluyan al titular de contratos sin grupo familiar. No se tocan
   `CONSULTA_CO_TITULAR_FILTRO` ni su browser (17 procesos).
2. **Cambiar monto de cuotas**: en la grilla de cuotas, con las filas seleccionadas (igual que
   anular), botón "Cambiar monto" que pide el nuevo monto y llama a un SP nuevo
   (`PROC_SET_MONTO_CUOTAS_PER` o similar) que:
   - actualiza `CUOTAS_PERIODICAS.MONTO` solo de cuotas modificables (criterio de
     `PROC_ACT_IMPORTE_CUOTA_PER`, sin la condición `PAGO = 1`) y devuelve cuáles salteó y por qué;
   - no toca `CAT_CUOTAS_SERVICIOS`;
   - deja contacto con monto anterior → nuevo por cuota (vía el helper del change de dm).
   Equivale a la edición celda por celda de desktop, pero con el control de "cuota usada" completo y
   permitiendo aplicar a muchas cuotas de una vez (resuelve "la deuda" sin repreciar todo por defecto).
3. **Importe de las cuotas que se generen después** (opcional, según respuesta del cliente): acción
   "Fijar importe del contrato" que pone `USAR_PRECIOS_CATEGORIA = 0` y agrega la fila en
   `CONFIG_CUOTAS_PER_FECHAIMPORTE` desde un período, con advertencia de que el contrato deja de
   seguir los aumentos del plan. Es lo mismo que hace desktop a mano.

Lo que **no** conviene copiar de desktop: edición libre sin SP (sin control de pagos/rendiciones ni
rastro) y la edición de gastos/descuento/punitorio por cuota (JK3 ya los maneja como descuentos y
gastos fijos).

## Pendiente

- 2026-12-11: mensaje con el enfoque y preguntas 2 y 3 publicado al cliente (msj 27800).
- 2026-12-11: el punto 1 se resuelve con selección de cuotas en la grilla (como desktop). Queda
  confirmar el 2 (parte 3 de "Cómo encararlo") y el 3.
- Definir con el cliente (puede ir en el mensaje de inicio del change o en una pregunta corta):
  1. **Desde qué cuota** se aplica el nuevo importe sobre la deuda (todas las impagas, o desde un
     mes que elige el usuario). Propuesta por defecto: desde un período que elige el usuario.
  2. Que el contrato con importe corregido **deja de seguir el precio de su plan** (próximos
     aumentos por categoría no lo alcanzan).
  3. Quién puede hacerlo (permiso) y si debe quedar un motivo/observación.
- Soporte avisado con nota interna el 2026-11-27 (msj 24889). Preguntas originales publicadas el
  2026-11-27 (msj 24885).
