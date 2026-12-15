## Context

- En el CRM de servicios sociales, la cotización crea integrantes con clientes plantilla
  ("Cliente Nacido en 1985") en `CONFIG_CUOTA_PER_CLI_TEMP`. Cuando el vendedor carga a la persona
  real, `PRE_CONFIG_CLIENTE.COD_CLIENTE` pasa a ser el cliente real, pero `CONFIG_CUOTA_PER_CLI_TEMP`
  queda con la plantilla a propósito: el reemplazo lo hace auditoría con
  `PROC_CONFIR_VENTA_PRE_CONFIG` → `PROC_ACT_CLIENTES_PRE_CONFIG`, que actualiza
  `CONFIG_CUOTA_PER_CLI_TEMP` y `CONFIG_CLIENTE_SERV_ADIC_TEMP` **por `ORDEN`**.
- `PROC_CONFIR_VENTA_PRE_CONFIG` corre `JKMT_EVAL_CONFIG` **antes** de `PROC_ACT_CLIENTES_PRE_CONFIG`,
  así que un adicional huérfano también entra con importe 0 al contrato definitivo.
- La cotización (`PRV_LLENAR_TEMPV_COT_PLENITUD`) y el total (`TOTAL_IMPORTE_CONFIG_TEMP`) unen
  `CONFIG_CLIENTE_SERV_ADIC_TEMP` con `CONFIG_CUOTA_PER_CLI_TEMP` por `COD_CLIENTE` + `ORDEN`.
- `selBeneficiario` (SELECTDATASET de `btnGuardarPlanBenef`) usa `PROC_GET_CLIENTES_PLT_X_CONFIG`,
  que en Plenitud (prod y test) devuelve `PRE_CONFIG_CLIENTE.COD_CLIENTE` (la búsqueda de plantilla
  está comentada). En DESARROLLO todavía busca la plantilla por edad: versión desfasada.
- `PROC_INSERT_ADIC` difiere entre bases. DESARROLLO: 6 parámetros obligatorios con
  `COD_VENDEDOR`, `ORDEN_DET_CFG = MAX` por (config, cliente), del que dependen
  `PROC_DELETE_ADIC_IND` (fix `20260827-fix-proc-delete-adic-ind`) y la spec
  `crm_cotizacion_adicionales/planes-individuales-cotizacion`. Plenitud: 5 parámetros, vendedor
  leído de `CONFIG_CUOTAS_PER_TEMP`, `MAX` por config. **Revisión 2026-12-07**: la base del change
  pasa a ser la versión de Plenitud prod (ver decisiones 2, 7 y 9); la primera implementación
  partió de DESARROLLO y perdía la lógica de beneficiarios de prod.
- `PROC_DELETE_ADIC_IND` también difiere: el de Plenitud prod, además de borrar el adicional, borra
  sus beneficiarios en `CONFIG_CUOTA_PER_BENEF_TEMP` (`ORDEN_CONFCLISERVADIC = PORDEN`) y arrastra la
  renumeración a `ORDEN_CONFCLISERVADIC`, usando `ORDEN_DET_CFG = 1000000 + n` como paso intermedio;
  el de DESARROLLO no toca beneficiarios.
- Los beneficiarios de un adicional (`CONFIG_CUOTA_PER_BENEF_TEMP`) se enganchan por
  (`COD_CONFIGURACION`, `ORDEN_CONFCUOPERCLI` = `ORDEN` del integrante, `ORDEN_CONFCLISERVADIC` =
  `ORDEN_DET_CFG`), como los lee `PROC_LIST_BENEF_ADIC_IND_TMP`. Pero `PROC_DELETE_ADIC_IND` de prod y
  `PROC_DELETE_BENF_TEMPIND` borran solo por `ORDEN_CONFCLISERVADIC`: funciona porque prod numera
  `ORDEN_DET_CFG` por solicitud. `PROC_GUARDAR_CUOPER_DE_TEMPO` copia **todas** las filas de la
  solicitud a `CONFIG_CUOTA_PER_BENEFICIARIO` al confirmar, así que un beneficiario huérfano pasa al
  contrato definitivo. En prod la tabla temporal tiene 1965 filas (última config 744027).
- En prod, `PROC_DELETE_ADIC_IND` renumera desde 1 los adicionales **del cliente**, lo que puede
  repetir `ORDEN_DET_CFG` entre integrantes después de un borrado (5 solicitudes de prod con número
  repetido al 2026-12-07).
- El webservice `PROC_INSERT_ADIC` pasa 5 parámetros: en DESARROLLO falla hoy con *input parameter
  mismatch* (el mismo error ya visto con `ws_crm_agregar_plan_grupal_a_contrato` en
  `ticket-74387-mostrar-productos-adicionales-contrato`, corregido del lado del webservice).

## Goals / Non-Goals

**Goals:**
- Que todo adicional agregado antes de auditoría quede asociado al integrante que usa la
  cotización, sin importar qué `COD_CLIENTE` envíe el formulario.
- Que el webservice `PROC_INSERT_ADIC` (5 parámetros) y los de 6 parámetros funcionen con el mismo SP.
- Que la grilla de planes por beneficiario siga mostrando a la persona real.

**Non-Goals:**
- Corregir los datos ya grabados en Plenitud producción (~20 solicitudes con adicional huérfano):
  tarea aparte, fuera de `db-scripts/` (los scripts de este repo nunca se aplican en bases de
  cliente). Criterio de detección: filas de `CONFIG_CLIENTE_SERV_ADIC_TEMP` sin integrante en
  `CONFIG_CUOTA_PER_CLI_TEMP` con el mismo (`COD_CONFIGURACION`, `ORDEN`, `COD_CLIENTE`); para las ya
  confirmadas por auditoría el arreglo es otro (contrato definitivo).
- Cambiar `PROC_SYNC_PRE_CONFIG_CUOTAS` o el momento en que se reemplaza la plantilla (opción C
  descartada: rompe el diseño de auditoría).
- Alinear `PROC_GET_CLIENTES_PLT_X_CONFIG` entre DESARROLLO y Plenitud, o tocar el JS de
  `btnGuardarPlanBenef`.
- Investigar los casos con adicional bien asociado pero importe 0 (739009 MESHADA1, 739052 HADA).

## Decisions

1. **Resolver en el SP (opción B), no en el JS (opción A).** Un solo punto cubre los cuatro
   formularios y los tres webservices; los caminos que hoy envían el cliente de
   `CONFIG_CUOTA_PER_CLI_TEMP` no cambian de resultado. La opción A dejaba expuestos los demás
   caminos y exigía tocar dos eventos en dos formularios.
2. **`ORDEN_DET_CFG` por solicitud, como en prod** (revisión 2026-12-07; antes: `MAX` por cliente,
   como DESARROLLO). El número es el mayor de la `COD_CONFIGURACION` + 1, así que es único en la
   solicitud: los beneficiarios que se borran o renumeran solo por `ORDEN_CONFCLISERVADIC`
   (`PROC_DELETE_BENF_TEMPIND`) siguen apuntando a un único adicional, y la PK (`COD_CLIENTE`,
   `COD_CONFIGURACION`, `ORDEN_DET_CFG`, `ORDEN`) no se duplica sin importar con qué cliente se grabe.
   Alternativa descartada: numerar por integrante (DESARROLLO y escenario "ORDEN_PLAN = 1" de
   `crm_cotizacion_adicionales`); repite el número entre integrantes, mezcla sus beneficiarios y
   obligaba a cambiar la firma de `PROC_DELETE_BENF_TEMPIND` y el JS que lo llama. Costo: se
   modifica ese escenario de la spec de `crm_cotizacion_adicionales` (el formulario usa el
   `ORDEN_PLAN` que devuelve el webservice, no asume 1). Se mantiene `IF (FECHA IS NULL) THEN FECHA =
   CURRENT_DATE` de la versión de DESARROLLO (prod no lo tiene; solo actúa con fecha nula).
3. **Fallback al parámetro** si no hay integrante para ese `ORDEN` (p. ej. integrante recién agregado
   aún no sincronizado): mismo comportamiento que hoy, sin error nuevo.
4. **`COD_VENDEDOR INTEGER = NULL` (default) y fallback a `CONFIG_CUOTAS_PER_TEMP`.** Es el último
   parámetro, así que Firebird 3 permite el default sin tocar llamadas. Alternativa descartada:
   agregar `@COD_VENDEDOR` al SSQL del webservice y al JS de dos formularios (más superficie, y
   igual quedaba el vendedor nulo en los checkboxes que no lo envían).
5. **Nombre en `PROC_GET_CLI_PLAN_CON_BENF_TEMP` desde `PRE_CONFIG_CLIENTE` por `ORDEN`**
   (`APELLIDO || ' ' || NOMBRE`, mismo formato que `CLIENTES.NOMBRE`, recortado a 100), con
   fallback a `CLIENTES.NOMBRE` y después a categoría/edad. Se aplica a las dos ramas del `UNION`
   (el webservice filtra `ORDEN_ADI_CLI IS NOT NULL`, solo se ven adicionales).
6. **`PROC_GET_ADIC_IND` resuelve el cliente solo si no hay filas.** La matriz de planes
   individuales (`verificarPlanIndividual`) consulta con el cliente de la grilla (persona real); al
   quedar el adicional grabado con la plantilla, no lo encontraba y el checkbox se destildaba
   (visto en testing, config 650968 de DESARROLLO). Si (config, cliente, orden) no tiene filas, se
   usa el cliente de `CONFIG_CUOTA_PER_CLI_TEMP` por (config, `PORDEN`). Mantener primero el cliente
   recibido evita cambiar el resultado para los consumidores que ya mandan el correcto
   (`PROC_GET_TODOS_ADIC_IND`, `getAdicionalesIndividualesDefinitivas` sobre contratos confirmados).
7. **`PROC_DELETE_ADIC_IND` resuelve vía `PRE_CONFIG_CLIENTE`.** Ahí `PORDEN` es el `ORDEN_DET_CFG`,
   no el orden del integrante, así que no se puede ir directo a `CONFIG_CUOTA_PER_CLI_TEMP`: si no
   existe la fila para (config, cliente, `ORDEN_DET_CFG`), se busca el `ORDEN` del integrante en
   `PRE_CONFIG_CLIENTE` por (config, `PCOD_CLIENTE`) y con él el cliente de
   `CONFIG_CUOTA_PER_CLI_TEMP`; el borrado y la renumeración usan ese cliente. Si no se resuelve, se
   comporta como hoy (no borra nada, `RESULTADO = 1`).
   **Beneficiarios (revisión 2026-12-07, base Plenitud prod):** antes de borrar el adicional se lee
   el `ORDEN` (integrante) de su fila; se borran los beneficiarios con `ORDEN_CONFCLISERVADIC =
   PORDEN` **y** `ORDEN_CONFCUOPERCLI` = ese `ORDEN`. En la renumeración, por cada adicional restante
   del cliente (en orden ascendente de `ORDEN_DET_CFG`) se mueve su fila a `1000000 + n` como en prod
   y sus beneficiarios (`ORDEN_CONFCUOPERCLI` = `ORDEN` de esa fila, `ORDEN_CONFCLISERVADIC` = número
   viejo) pasan a `n`; al final `ORDEN_DET_CFG = ORDEN_FILA_REMPLAZA`. Filtrar por integrante evita
   tocar beneficiarios de otro integrante con el mismo número (casos repetidos de prod, o dos
   integrantes con el mismo cliente plantilla). Al ir en orden ascendente, `n` nunca supera el
   número viejo, así que un beneficiario ya movido no vuelve a coincidir. Si la fila del adicional
   no existe, no se tocan beneficiarios.
8. **Contrato de retorno**: se mantiene el existente (`RESULTADO`, `ERROR`) aunque no sea el estándar
   `RESULTADO/MENSAJE_ERROR`: cambiarlo rompería a los cinco consumidores. Se agrega el encabezado de
   comentario (Nombre / Descripción / Última modificación). Sin `WHEN ANY`.
9. **Base y rollbacks desde Plenitud prod** (revisión 2026-12-07). `PROC_INSERT_ADIC` y
   `PROC_DELETE_ADIC_IND` se rehacen sobre la versión de plenitud-prod. Los rollbacks de esos dos y de
   `PROC_GET_ADIC_IND` se sacan de plenitud-prod (los de `rollback/` son de DESARROLLO y no
   coinciden con prod por HASH); los de `PROC_GET_CLI_PLAN_CON_BENF_TEMP` y
   `PROC_SYNC_PRE_CONFIG_CUOTAS` sí coinciden con prod. `PROC_GET_ADIC_IND` no se rehace: su única
   diferencia con prod es el `INNER JOIN CLIENTES` (comentado en prod), que no afecta porque los
   clientes plantilla existen en `CLIENTES`.

## Risks / Trade-offs

- [Llevar el SP a Plenitud cambia su firma (5 → 6 parámetros, el último opcional)] → compatible
  con los webservices de 5 y 6 parámetros; en prod ningún SP depende de `PROC_INSERT_ADIC`. La
  numeración queda por solicitud, como en prod (decisión 2).
- [En DESARROLLO cambia la numeración (de por cliente a por solicitud) y `PROC_DELETE_ADIC_IND`
  vuelve a tocar beneficiarios] → `crm_cotizacion_adicionales` y la matriz de `modificarcontratos`
  usan el `ORDEN_PLAN` que devuelve el webservice; se prueba en la task 5.7. El escenario
  "ORDEN_PLAN = 1" de la spec principal de `crm_cotizacion_adicionales` queda desactualizado hasta
  que se cree su delta en este change y se archive.
- [plenitud-test tiene hoy las versiones de la primera implementación, sin la lógica de
  beneficiarios] → quitar un plan con beneficiarios ahí deja huérfanos; volver a migrar los dos SPs
  (task 5.6) antes de que el cliente siga validando.
- [La renumeración por cliente de prod puede repetir `ORDEN_DET_CFG` entre integrantes] → se
  mantiene (fuera de alcance); el filtro por integrante de la decisión 7 evita que eso mezcle
  beneficiarios en este SP. `PROC_DELETE_BENF_TEMPIND` sigue expuesto en esos casos puntuales.
- [El adicional queda grabado con la plantilla hasta auditoría] → es el diseño: auditoría lo
  reasigna por `ORDEN`. Visualmente se cubre con la decisión 5.
- [Matriz de planes individuales de `modificarcontratos` (`clickPlanAdicInd` →
  `verificarPlanIndividual` / destildado) trabaja con el cliente de `PRE_CONFIG_CLIENTE`] →
  confirmado en testing (el check se destildaba); cubierto por las decisiones 6 y 7.
- [Importe 0 al agregar un plan que el integrante ya tenía] → en la prueba de la 650968 el plan 46
  ya estaba asignado (fila del 2026-05-22, invisible por el mismo desajuste) y los duplicados
  quedaron con importe 0; causa no confirmada (posible deduplicación del motor de precios). Se
  prueba con un plan no asignado (task 3.2). Las dos filas duplicadas se limpiaron con
  `datos-prueba/dm-ticket-72610-limpiar-duplicados-650968.sql`.
- [`DEFAULT` en parámetro de SP] → requiere que el driver/webservice no envíe el parámetro (no un
  valor vacío). El webservice `PROC_INSERT_ADIC` no lo declara, así que no lo envía.
