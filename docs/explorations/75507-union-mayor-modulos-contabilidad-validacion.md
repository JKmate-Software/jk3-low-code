# Validación de ticket #75507 — Unión del mayor del módulo detallado con el mayor de la contabilidad

**Veredicto:** Confirmar necesidad

Cliente del ticket: PARQUE DEL DESCANSO S.A. (contacto: De Angelis Facundo; cargado por Nazar Rosa).
Proceso del ticket: "Mayor Contabilidad" (`TFConfiguracionListadoMayor`, listado de escritorio).
Base analizada: `flores-test` (empresa "Empresa Flores S.A."), por indicación del desarrollador.

## Pedido literal
> Necesito que se unan estos mayores o un listado nuevo donde esten combinados para que sea mas facil
> y agil nuestro trabajo. Y no tener que entrar a uno por uno.

Sin adjuntos ni más mensajes del cliente.

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Unir el "Mayor de los módulos Detallado" con el "Mayor Contabilidad", o un listado nuevo que los combine. |
| **Solución implícita** | Sí: un listado combinado. |
| **Objetivo / necesidad** | No está explícito. "No tener que entrar a uno por uno" admite dos lecturas: (a) no abrir dos listados distintos (mayor contable y mayor de módulos) para la misma cuenta y período, o (b) no abrir asiento por asiento del mayor contable para ver el comprobante, tercero o detalle del módulo que lo generó. Probablemente sea controlar o conciliar lo contable contra lo operativo. |
| **Contexto y motivo** | Tarea habitual de contabilidad ("nuestro trabajo"); no dice frecuencia ni para qué cuentas. |
| **Reglas o restricciones citadas** | Ninguna. |
| **Apertura** | Sí: "o un listado nuevo". |

## Señales de alerta
- **Pide un dato o reporte sin decir para qué**: no dice qué decisión toma con el listado combinado (controlar diferencias módulo vs contabilidad, ver el comprobante detrás de cada asiento, armar un papel de trabajo).
- **Supone una relación 1 a 1 que puede ser 1 a N**: combinar los mayores por renglón requiere que cada asiento contable tenga un solo asiento de módulo. En flores-test se cumple en 2026 (5041 asientos contables generados desde módulos, 1 asiento de módulo por cada uno), pero hay 78 asientos de módulo de 2026 sin asiento contable, y los asientos manuales no tienen detalle de módulo. Un listado combinado tiene que mostrar los tres casos, no solo las coincidencias.
- **El cliente usa los listados viejos de escritorio**: el ticket viene del "Mayor Contabilidad" de escritorio. El formulario JK3 ya está en la base del cliente, pero en una versión anterior (ver abajo). Si nunca lo usaron, parte del pedido puede resolverse mostrándoles la pantalla nueva.

## Verificación en el sistema

### Qué hace hoy `abm/mayor_contabilidad` (DESARROLLO, 100841194)
- Es **una sola pantalla con 10 modos**. Cada ítem del menú es un alias que abre la misma pantalla con
  un `FORM_ALIAS` distinto: Libro Mayor (contable), Mayor de Módulos Detallado (`mayormodulodetalle`),
  Mayor de Módulos por Terceros, Informe Control Contable Módulos, Informe Control Contable, Balance
  de Comprobación, Balance Suma y Saldos, Estados de Resultados, Balance Prueba Terceros y Centros de
  Costos por Asientos. El modo sale de la URL y no se puede cambiar desde la pantalla.
- **No combina los dos mayores.** Cada modo llama a su propio SP y muestra su propia grilla y reporte:
  - Libro Mayor → `ListarReporteLibroMayor` → `LIST_REPORTE_MAYOR` (lee `ASIENTOS`/`DET_ASIENTOS`).
    Ya agrega por renglón el tercero, el número de documento, `CONCEPTO_MOD` y un `NRO_COMPROBANTE`
    de `ASIENTOS_MODULOS`, o sea parte del detalle de módulo.
  - Mayor de Módulos Detallado → `PROC_MAYOR_MODULOS_DET_JK3` → `PRV_MAYOR_MODULOS_DET` (lee
    `ASIENTOS_MODULOS` + `MOVIMIENTOS_FONDOS`).
- **Conclusión: el formulario no cubre lo que pide el ticket si la necesidad es un único listado.**
  Unifica las pantallas, pero el usuario sigue entrando a dos modos distintos.
- Lo que más se acerca hoy es el **Informe Control Contable Módulos** (`PROC_LIST_CONTROL_MOV_CONTABLE`),
  que lista el detalle de módulos y fondos con comprobante, tercero, centro de costo y sucursal. Pero
  no cruza contra los asientos contables.
- A revisar, fuera de este ticket: en `LIST_REPORTE_MAYOR` (rama `SALDOS_INCLUIDOS = 1`), el
  comprobante de módulo se busca con `AM.COD_ASIENTO = :COD_ASIENTO` (código del asiento **contable**)
  en vez de `AM.COD_ASIENTO_CONTABLE`. En flores-test ningún asiento de módulo de 2026 cumple
  `COD_ASIENTO = COD_ASIENTO_CONTABLE`, así que ese dato sale vacío o de otro comprobante. Es igual en
  DESARROLLO y en Flores (mismo fuente).
- "Comparativo Mayor Módulos" (`abm/comparativo_mayor_modulos`) **no** sirve: compara saldos por
  descripción entre 2 o 3 períodos, y en DESARROLLO está vacío.

### flores-test vs DESARROLLO
El formulario 100841194 y sus alias **ya existen en Flores**, pero con una versión anterior (JS de
85 111 caracteres contra 115 114; HTML de 115 760 contra 139 428). En Flores, el modo Mayor de
Módulos Detallado llama a `PROC_MAYOR_MODULOS_DET` (versión monolítica vieja), no a `_JK3`. Flores
tampoco tiene el alias `abm/informe_control_contable` (111741620): su 111741549 sigue con
`FORM_ALIAS=controlcontable`.

SPs que usa el formulario en DESARROLLO:

| SP | En Flores |
|---|---|
| `PROC_MAYOR_MODULOS_DET_JK3`, `PRV_MAYOR_MODULOS_DET`, `PROC_ARMAR_FILTRO_CUENTAS` | **Falta** |
| `PROC_LIST_CONTROL_ASI_CONTABLE`, `LIST_BALANCE_PRUEBA_3RO_CONTAB` | **Falta** |
| `PROC_GET_ESTADOS_RESUL_CC_X_NIV`, `PROC_ACT_ESTADO_RESUL_CC` | **Falta** |
| `PROC_MAYOR_MODULOS_DET` | Distinto (Flores 17 079 caracteres, monolítico; DESARROLLO 2 788, wrapper de `PRV_`) |
| `PROC_LIST_CONTROL_MOV_CONTABLE`, `PROC_BALANCE_COMPROBACION_JK3`, `PROC_ENCAB_REPORT_CONTABLE`, `PROC_LIST_MAYOR_FONDOS_JK3`, `PROC_LIST_MAYOR_TERCEROS_JK3` | Distinto (Flores más viejo) |
| `PROC_GET_FORMATO__MONEDA`, `PROC_LLENAR_TABLA_TEMP_FILTRO` | Difiere en 1 carácter (probablemente un salto de línea; confirmar con diff) |
| `LIST_REPORTE_MAYOR`, `LIST_REPORTE_MAYOR_FMT`, `LIS_CUENTAS_X_AGRUPA_Y_TIPO`, `PROC_BUSCAR_PERSONA_X_DETMOVF`, `PROC_GET_BUSCACUENTAS`, `PROC_GET_CAT_SUCURSALES`, `PROC_GET_EMPRESA_X_COD`, `PROC_GET_SUCURSALES`, `PROC_GET_TIPO_COMP_X_USR`, `PROC_LIST_ESTADOS_RESULTADOS`, `PROC_LLENAR_TABLA_TEMP_FIL_ART` | Igual (mismo hash) |

Webservices que faltan en Flores (`METODOS_WEBSERVICES`): `PROC_MAYOR_MODULOS_DET_JK3`,
`PROC_LIST_CONTROL_ASI_CONTABLE`, `LIST_BALANCE_PRUEBA_3RO_CONTAB`, `PROC_GET_ESTADOS_RESUL_CC_X_NIV`,
`PROC_ACT_ESTADO_RESUL_CC` y `PROC_GET_CAT_SUCURSALES` (el SP sí existe).

Si se actualiza el formulario en producción, hay que subir **juntos** los SPs faltantes, los distintos,
los webservices y el formulario, más el alias 111741620. Si se sube solo el formulario, el modo
Mayor de Módulos Detallado falla (llamaría a un webservice inexistente). Antes de pisar SPs de Flores
que difieren, conviene hacer un diff para no perder alguna adaptación propia del cliente
(precompiladores).

### Sin verificar
- Si en Flores los usuarios tienen habilitados en el menú los alias JK3 o solo los listados de escritorio.
- Que flores-test esté al día con producción.
- La relación entre el cliente del ticket (Parque del Descanso S.A.) y la base flores-test ("Empresa
  Flores S.A."): la indicó el desarrollador.
- El diff de contenido de los SPs que difieren (solo se compararon largo y hash).

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo / a quién afecta |
|---|---|---|---|
| 1 | **Lo pedido tal cual**: unir ambos mayores en un modo nuevo del formulario | Un solo listado | Hay que definir cómo se cruzan los renglones: asientos manuales sin módulo, módulos sin contabilizar, fondos, saldos iniciales de dos fuentes distintas. Riesgo de un listado enorme e ilegible si se mezclan los dos detalles completos. Afecta a todos los clientes del formulario si cambia un modo existente; por eso conviene un alias nuevo. |
| 2 | **Sin desarrollo de lógica**: actualizar en Flores el formulario JK3 a la versión de DESARROLLO y mostrarles que ambos mayores están en la misma pantalla, con los mismos filtros | Acceso unificado y versión al día | No da un listado único. Solo sirve si la queja es por los listados viejos de escritorio. Requiere subir los SPs y webservices de la tabla. |
| 3 | **Orientada a la necesidad (recomendada si la lectura es b)**: Libro Mayor contable con columnas de detalle del módulo por renglón (tipo y número de comprobante, tercero, módulo, concepto), cruzando por `COD_ASIENTO_CONTABLE`, y corregir de paso la búsqueda del comprobante | Evita abrir asiento por asiento; el saldo sigue siendo el contable | Cambio acotado si va como opción ("mostrar detalle de módulos"). En Flores la relación es 1 a 1, pero hay que verificarla en otros clientes antes de hacerlo general. |
| 4 | **Orientada a la necesidad (si la lectura es a, conciliar)**: un control "Contabilidad vs Módulos" por cuenta: saldo contable, saldo de módulos, diferencia y renglones sin par (módulos sin contabilizar, asientos manuales) | Muestra directo dónde no coinciden | Desarrollo mayor. Se superpone en parte con el Informe Control Contable Módulos. |

Recomendada: primero confirmar la lectura (a o b) con el cliente. Con (b) va la 3; con (a), la 4. En
los dos casos conviene hacer la 2 (actualizar Flores), porque cualquier desarrollo nuevo se construye
sobre la versión actual del formulario.

## Mensaje al cliente

> Hola Facundo, ¿cómo estás?
>
> Entendemos que hoy, para revisar una cuenta, tienen que consultar por un lado el Mayor de
> Contabilidad y por otro el Mayor de los Módulos Detallado, y quieren verlo todo junto para ahorrar
> tiempo.
>
> Antes de armarlo queremos asegurarnos de hacer el listado que realmente les sirve, porque "unir" los
> dos mayores puede hacerse de varias formas y no todas quedan prolijas (por ejemplo, los asientos
> manuales no tienen detalle de módulo).
>
> ¿Nos ayudan con estas preguntas?
> 1. Cuando dicen "entrar uno por uno", ¿se refieren a abrir los dos listados por separado, o a
>    tener que abrir cada asiento del mayor contable para ver qué comprobante, cliente o proveedor lo
>    generó?
> 2. ¿Para qué usan el listado combinado: para controlar que lo contable coincida con lo de los módulos
>    (encontrar diferencias), o para ver el detalle del comprobante detrás de cada movimiento contable?
> 3. ¿Lo usan para todas las cuentas o para algunas en particular (proveedores, clientes, caja/bancos)?
> 4. ¿Hoy usan la versión web del Libro Mayor o los listados del sistema de escritorio?
>
> Si tienen un ejemplo de cómo lo arman hoy (un Excel o una captura), nos sirve mucho.
>
> Saludos.

## Respuesta del cliente (2026-11-26, mensaje 24493, 2 capturas no disponibles vía MCP)

> El libro mayor no muestra que ese pago [Bobadilla, 21/10, ~51.000.000] está compuesto por varias
> facturas, cosa que sí hace el módulo detallado. Muestra hasta los cheques con lo que se pagó.
> El número de comprobante aparece vacío. Ahí se podría incluir el número de factura, que es
> necesario para el trabajo de los chicos. El CUIT se podría retirar.

Necesidad aclarada: lectura (b). Desde el Libro Mayor contable quieren ver qué hay detrás de cada
movimiento (facturas, cheques) sin ir al mayor de módulos.

### Verificación en flores-test
- Pago: `MOVIMIENTOS_FONDOS` 937998, P-0001-00002267, 21/10/2026, proveedor 9368 BOBADILLA MILTON
  GUILLERMO. Asiento contable 1818891 (código 18107964): Debe 37 Proveedores de Ataúdes 52.090.500;
  Haber 220 Banco Macro 51.233.980 y 195 Ret. Gcias. a depositar 856.520. El "~51.000.000" es el
  renglón del **Banco Macro**: miran el mayor de la cuenta bancaria.
- Pagado con **17 cheques** (16 de 3.000.000 y uno de 3.233.980).
- Factura que cancela: en flores-test, **una sola**, A-0003-00000188 del 01/10/2026 por 52.090.500
  (`CUOTAS_PROVEEDORES.COD_CREDITO_PROVEEDOR` 17346 → `COMPROBANTES_PROVEEDORES.COD_CREDITO_PROVEEDOR`).
  El cliente habla de "varias facturas": puede llamar facturas a los renglones de cheques, o
  flores-test puede diferir de producción. **Confirmar con las capturas.**
- El mayor de módulos detallado (Flores `PROC_MAYOR_MODULOS_DET` y DESARROLLO `PRV_MAYOR_MODULOS_DET`)
  abre el renglón del banco en un renglón por cheque, pero **no** lista las facturas que cancela un
  pago (no lee `CUOTAS_PROVEEDORES`). Ningún mayor actual hace la relación pago → facturas.
- **"Nro. comprobante vacío"**: `LIST_REPORTE_MAYOR` lo busca solo en `ASIENTOS_MODULOS`, y con la
  clave mal puesta (`AM.COD_ASIENTO` en vez de `COD_ASIENTO_CONTABLE`). Los pagos son movimientos
  de fondos (`MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE`), no están en `ASIENTOS_MODULOS`, así que en
  los pagos sale vacío siempre.
- **1 a N**: de enero a octubre de 2026, 132 de 1056 pagos cancelan más de una factura (máximo 35). Un
  único "número de factura" por renglón no alcanza.

### Capturas (workspace/75507/)
- `F23C6AAE…jpeg`: Libro Mayor web (`ReporteLibroMayorOriginal`), cuenta Banco Macro. El 21/10,
  asiento 18107964: "Pago a Proveedor COD: 9368 | BOBADILLA…", CUIT 20203347678, Haber 51.233.980,
  en un solo renglón. Columnas: fecha, asiento, concepto, CUIT, tercero, debe, haber, saldo. No se ve
  el número de comprobante.
- `647328DF…jpeg`: Mayor de Módulos Detallado (`SR_mayordetallado`), 21/10. El mismo asiento 18107964
  abierto en **17 renglones, uno por cheque** (Nro. Cheque 68740742 … 66896525; 16 de 3.000.000 y uno
  de 3.233.980), todos con comprobante **P-0001-00002267** (el pago). **No aparecen facturas**: las
  "varias facturas" del cliente son los cheques. Coincide exacto con flores-test.
- Posible bug aparte en el detallado: la columna Saldo muestra -6.000.000 en cada cheque de 3.000.000
  (el SP hace `SALDO = DEBE - HABER` y después `SALDO = SALDO + DEBE - HABER`, o sea que lo duplica)
  y no acumula.

### Señales nuevas
- **Supone 1 a 1**: un pago cancela varias facturas (máximo 35) y se paga con varios cheques (17 en el ejemplo).
- **Reutilizar un campo**: "Nro. comprobante" debería mostrar el comprobante del asiento (el número
  del pago, P-0001-00002267). Ponerle el número de factura cambia su significado para quien lo use
  en asientos de facturas o cobranzas.
- **Quitar el CUIT**: la pantalla es compartida con otros clientes; quitarlo tiene que ser opcional o
  quedar solo para este cliente.

### Alternativa actualizada (recomendada)
Opción "Ver detalle de módulos" en el Libro Mayor. Debajo de cada renglón contable que viene de un
módulo, sub-renglones con el detalle: para pagos, las facturas canceladas (número, fecha, importe
aplicado) y los cheques; para facturas, el comprobante. Además, corregir "Nro. comprobante" para que
muestre el comprobante real del asiento (pago o factura, por `COD_ASIENTO_CONTABLE` en módulos y en
fondos). El CUIT, como columna que se puede ocultar.

### Mensaje al cliente tras su respuesta (borrador, sin publicar)

> Hola Rosita, gracias por el ejemplo.
>
> Entendemos que lo que necesitan es que, desde el Libro Mayor, se pueda ver qué hay detrás de cada
> movimiento (por ejemplo, en el pago a Bobadilla del 21/10, con qué cheques se pagó y qué facturas
> cancela) sin tener que ir al Mayor de Módulos.
>
> Revisamos el caso: ese pago de $51.233.980 se hizo con 17 cheques y cancela la factura
> A-0003-00000188. Hay pagos que cancelan muchas facturas (hasta 35), así que un único número de
> factura en la columna no alcanzaría. Proponemos agregar al Libro Mayor una opción "Ver detalle",
> que muestre debajo de cada pago sus cheques y las facturas que cancela, y que la columna
> "Nro. comprobante" muestre el número del pago o de la factura del asiento.
>
> Para armarlo bien:
> 1. En el detalle de un pago, ¿necesitan ver los cheques (número e importe), las facturas que
>    cancela, o ambos?
> 2. En la columna "Nro. comprobante" de un pago, ¿les sirve el número del pago (P-0001-00002267),
>    dado que las facturas se verían en el detalle?
> 3. ¿Les sirve que la columna CUIT se pueda ocultar, en vez de eliminarla?
>
> Saludos.

### Decisión (2026-11-26, Christian)
No se desglosa el Libro Mayor por cheques ni facturas: el mayor muestra los movimientos contables tal
como se generaron, y el detalle está en el Mayor de Módulos Detallado. **Sí se completa
"Nro. comprobante"** con el comprobante que generó el asiento (p. ej. la orden de pago). El borrador de
arriba queda descartado. Se publicó en el ticket (visible al cliente, mensaje 24691, en respuesta al
24493) la explicación y el compromiso de completar el comprobante. El CUIT no se trató.

## Pendiente
- Desarrollo: completar "Nro. comprobante" en `LIST_REPORTE_MAYOR` (pagos desde `MOVIMIENTOS_FONDOS`,
  módulos por `COD_ASIENTO_CONTABLE`); confirmar con Christian que el número es el del comprobante del
  asiento y no el de la factura.
- **Estado del ticket inconsistente**: quedó RESUELTO / Esperando confirmación de cierre (09:56:56), pero
  el cliente respondió un minuto después con un pedido nuevo (mensaje 24493). Hay que volver a ponerlo
  en gestión o abrir un ticket nuevo para el desarrollo (desarrollador).
- Capturas revisadas: "varias facturas" = cheques del pago. Confirmar con el cliente: (1) si en el
  Libro Mayor quieren el detalle de cheques de cada pago (número e importe) como en el detallado;
  (2) qué número va en "Nro. comprobante" de un pago: el del pago (P-0001-00002267) o el de la(s)
  factura(s) que cancela (A-0003-00000188; hay pagos con hasta 35 facturas); (3) confirmar que el
  CUIT se puede ocultar.
- 2026-11-26: a pedido del desarrollador, en vez del mensaje con preguntas se publicó en el ticket
  (visible al cliente, mensaje 24479) uno más corto: ambos mayores ya están en la misma pantalla del
  Libro Mayor web, cada uno desde su opción de menú, y se les pide que lo prueben. Queda esperar su
  respuesta; las preguntas 1–4 siguen siendo útiles si piden un listado único.
- Confirmar que flores-test corresponde a Parque del Descanso S.A. y está al día con producción (desarrollador).
- Diff de los SPs que difieren entre Flores y DESARROLLO antes de actualizar producción (desarrollador).
- Decidir si se actualiza Flores a la versión actual del formulario independientemente del desarrollo nuevo (desarrollador / cliente).
- Revisar aparte el cruce `AM.COD_ASIENTO = :COD_ASIENTO` de `LIST_REPORTE_MAYOR` (posible bug, afecta a todos los clientes).
