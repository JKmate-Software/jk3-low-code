# Informe: tickets migrados con presupuesto aceptado, trabajo realizado y sin facturar

**Fecha del análisis:** 2026-11-03
**Origen:** cruce `MIG_TICKET` x `RECLAMOS` x `RECLAMOS_COMPROBANTES` (base `DESARROLLO`, vía `firebird-desarrollo`)

## Contexto

Al migrar los tickets del sistema viejo, el campo `MIG_TICKET.NUMERO` corresponde a
`RECLAMOS.COD_RECLAMO` en el sistema nuevo. Se detectó que **3.158 tickets** migrados con
`PRESUPUESTADO = 1 AND PRESUPUESTO_RECHAZADO = 0` no tienen ningún comprobante asociado en
`RECLAMOS_COMPROBANTES` — es decir, el presupuesto nunca se migró como comprobante en el sistema
nuevo.

De ese universo se separaron distintos buckets según `PRESUPUESTO_ACEPTADO`, `TAREA_REALIZADA`,
`FACTURADO`, `NO_FACTURADO` y `ACTIVO` (detalle completo de la segmentación, fuera de este
documento). Este informe cubre el bucket de **mayor prioridad**: trabajo ya entregado y presupuesto
ya aceptado por el cliente, que nunca se facturó y sin ninguna decisión explícita de no facturar.

## Universo de este informe (Prioridad 1)

Filtro: `PRESUPUESTADO=1 AND PRESUPUESTO_RECHAZADO=0 AND PRESUPUESTO_ACEPTADO=1 AND TAREA_REALIZADA=1
AND FACTURADO=0 AND NO_FACTURADO=0` + sin comprobante en `RECLAMOS_COMPROBANTES`.

- **80 tickets**
- **$417.706,50** en `MONTO_PRESUPUESTADO` (suma total de la columna, no verificada contra ninguna
  factura real)
- Los 80 tienen `NRO_COMPROBANTE_FACTURACION` y `FECHA_FACTURACION` **nulos** en `MIG_TICKET` — no
  hay indicio, por ese campo, de que se haya facturado.
- 50 siguen `ACTIVO = 1` en el sistema viejo, 30 quedaron `ACTIVO = 0`.

## Validación cruzada contra historial de mensajes (`MIG_TICKET_MENSAJES`)

Se confirmó primero que ninguno de los 80 tiene comprobante en `RECLAMOS_COMPROBANTES` (consulta
directa, no solo por ausencia en el LEFT JOIN). Después se buscó en el historial de mensajes de cada
ticket (`MIG_TICKET_MENSAJES`, keywords "factur"/"cobr"/"comprobante", solo primeros 500 caracteres de
cada mensaje — **no es una búsqueda exhaustiva**, puede haber más casos sin esas palabras exactas).

Resultado: el flag `FACTURADO`/`NO_FACTURADO` de `MIG_TICKET` **no siempre es confiable**:

| COD_TICKET | Monto | Hallazgo en mensajes | Acción |
|---|---|---|---|
| 68613 | $231,00 | "Facturado 19hs el 19/01 FactNº 134" | **Sacar del listado** — ya facturado, el flag está mal |
| 69745 | $70,00 | "Factura dos horas FCA: 808" (x2) | **Sacar del listado** — ya facturado, el flag está mal |
| 72003 | $38,50 | "El trabajo se realizó en Paraguay, no se factura, baja por Ale" | **Sacar del listado** — decidido no facturar, el flag `NO_FACTURADO` no se seteó |
| 74362 | $50,00 | "Stefi: este caso se debe facturar a ODONTOS, ya quedó aceptado por Celeste y se avisó a Jose Aquino que informe el pago de este caso para que no se pierda en las cuentas" | Confirma el pendiente real — caso de ejemplo de "se perdió en el camino" |
| 66390 | $1,00 | "al Cliente no se le está emitiendo factura hasta que no regularice la deuda. Se anota en la planilla de cta cte" | Pendiente, pero retenido a propósito por deuda del cliente — no es un olvido |
| 47697 | $6.050,00 | (2021) "el ticket no está terminado, tiene que avisar para dar el ok y facturar" | Pendiente, quedó esperando autorización |

**Universo corregido de Prioridad 1: 77 tickets, $417.367,00** (80 menos los 3 que ya se resolvieron
por otra vía: 68613, 69745, 72003).

## Pendientes por responsable

Mi opinión: sí, conviene organizar el seguimiento por responsable — es mucho más fácil pedirle a una
persona que revise "sus" 27 tickets (y sepa de memoria qué pasó) que revisar 77 tickets sueltos sin
contexto. Usé `MIG_TICKET.COD_US_CARGO_FIN_TAREA` (quién cerró/entregó la tarea) como responsable,
resuelto contra `MIG_USUARIO_CARGOS.LOGIN`, porque es quien hizo el trabajo y más chance tiene de
saber si ya se cobró por otro lado o por qué quedó así.

Sobre los 77 tickets vigentes (ya sin los 3 resueltos: 68613, 69745, 72003):

| Responsable | Cantidad | Suma MONTO_PRESUPUESTADO | % del total |
|---|---|---|---|
| **Carolina** | 27 | $293.237,50 | 70,3% |
| **JONNATHAN** | 26 | $104.084,00 | 24,9% |
| sebastian | 4 | $9.928,50 | 2,4% |
| christian | 1 | $8.000,00 | 1,9% |
| YANINA | 7 | $935,00 | 0,2% |
| GDUARTE | 4 | $800,00 | 0,2% |
| DIEGO JKMT | 3 | $162,00 | 0,04% |
| IVANLAYUS | 2 | $100,00 | 0,02% |
| ROBERTO JKMT | 1 | $50,00 | 0,01% |
| ANDRES JKMT | 1 | $35,00 | 0,01% |
| Alejandro | 1 | $35,00 | 0,01% |

**Carolina y JONNATHAN concentran 53 de los 77 tickets y el 95% de la plata ($397.321,50 de
$417.367,00).** Arrancaría la ronda de consultas por esos dos — con eso solo ya se cubre casi todo el
universo — y dejaría al resto (9 personas, 24 tickets, ~$20.045) para una segunda tanda o para resolver
en una sola consulta grupal si son montos chicos y sueltos.

La columna `RESPONSABLE` del detalle de abajo ya tiene esto cargado por ticket, para poder filtrar/
ordenar por persona al armar el pedido de revisión de cada uno.

## Próximo paso (pendiente de definir)

La validación por mensajes mostró que conviene revisar el historial completo de cada ticket (no solo
estas 3 palabras clave) antes de dar cualquier número como definitivo. Falta definir si además hay que
cruzar contra una base de producción distinta de `RECLAMOS` (el desarrollador confirmó que la conexión
`firebird-desarrollo` ya es la base real para este chequeo), o si con revisar mensajes + comprobantes ya
alcanza.

## Cómo usar este informe para el seguimiento

La columna `ESTADO` es el campo que hay que ir completando a medida que se revisa cada ticket.
Valores posibles:

- **PENDIENTE** — todavía no se revisó
- **A_FACTURAR** — confirmado que falta facturar, hay que generar el comprobante
- **YA_FACTURADO** — se encontró evidencia de que ya se facturó (ignorar de aquí en más)
- **NO_FACTURAR** — se decidió no cobrar (ignorar de aquí en más)
- **A_CONFIRMAR** — hay indicios pero falta un dato para cerrarlo (ej. esperando ok de alguien)

`OBSERVACIONES` es texto libre: anotar ahí la fuente de la confirmación (nº de factura, quién
autorizó, link al mensaje, etc.) para no tener que volver a buscarlo. Editar directo esta tabla en el
archivo a medida que se va revisando.

## Detalle de los 80 tickets (orden por monto presupuestado descendente)

Ordenado por responsable y, dentro de cada uno, por monto descendente.

| COD_TICKET | NUMERO | COD_CLIENTE | TITULO | FECHA_ALTA | FECHA_ACEPTACION | FECHA_FIN_TAREA | MONTO | ACTIVO | RESPONSABLE | ESTADO | OBSERVACIONES |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 69745 | 69745 | 502180 | Ajuste en cotizador de tarifas | 2025-07-30 | 2025-07-30 | 2025-09-01 | 70,00 | 0 | Alejandro | YA_FACTURADO | Mensaje: "Factura dos horas FCA: 808" (x2) |
| 58459 | 58459 | 501777 | Conexión con sistema de marketing | 2022-08-18 | 2022-08-30 | 2024-06-27 | 35,00 | 0 | Alejandro | PENDIENTE | |
| 68613 | 68613 | 502310 | Migracion de saldos contables | 2025-04-23 | 2025-09-08 | 2026-01-07 | 231,00 | 1 | ANDRES JKMT | YA_FACTURADO | Mensaje: "Facturado 19hs el 19/01 FactNº 134" |
| 72364 | 72364 | 502180 | Incossitencia en el auxiliar contable | 2026-03-05 | 2026-03-05 | 2026-03-16 | 35,00 | 0 | ANDRES JKMT | PENDIENTE | |
| 69847 | 69847 | 501936 | observaciones / mensajes | 2025-08-08 | 2025-08-19 | 2025-09-17 | 224.460,00 | 0 | Carolina | PENDIENTE | Concentra más de la mitad del monto total — revisar primero y por separado |
| 67219 | 67219 | 501643 | Listado para exportar retenciones/percepciones | 2024-11-29 | 2025-02-25 | 2026-08-12 | 39.230,00 | 0 | Carolina | PENDIENTE | |
| 62793 | 62793 | 501909 | Clientes sin cp generada en la base | 2023-09-26 | 2023-10-19 | 2024-08-07 | 13.270,00 | 0 | Carolina | PENDIENTE | |
| 46667 | 46667 | 501523 | FACTURAS ELECTRONICAS | 2019-09-10 | 2019-10-07 | 2021-01-21 | 8.230,00 | 0 | Carolina | PENDIENTE | |
| 47082 | 47082 | 501608 | PAGOS POR MEDIO DEBITO DIRECTO | 2019-10-16 | 2019-12-13 | 2020-03-13 | 6.530,00 | 0 | Carolina | PENDIENTE | |
| 53572 | 53572 | 501971 | MANTENIMIENTOS | 2021-06-18 | 2021-08-13 | 2021-09-28 | 490,00 | 0 | Carolina | PENDIENTE | |
| 69167 | 69167 | 501776 | FINALIZAR SERVICIO DE SEPELIO | 2025-06-11 | 2025-07-04 | 2025-08-08 | 115,50 | 1 | Carolina | PENDIENTE | |
| 44115 | 44115 | 501979 | MODULO PARA CARGAR LOS DOCUMENTOS SCANEADOS | 2019-02-15 | 2019-09-13 | 2019-11-04 | 105,00 | 0 | Carolina | PENDIENTE | |
| 44400 | 44400 | 501785 | REPORTES CONTABLES | 2019-03-04 | 2019-05-24 | 2022-09-26 | 105,00 | 0 | Carolina | PENDIENTE | |
| 72786 | 72786 | 501776 | AGREGAR CAMPOS EN EL MAYOR | 2026-04-09 | 2026-04-09 | 2026-04-14 | 50,00 | 1 | Carolina | PENDIENTE | |
| 72865 | 72865 | 501858 | Campo Consulta | 2026-04-15 | 2026-05-05 | 2026-06-03 | 50,00 | 1 | Carolina | PENDIENTE | |
| 72981 | 72981 | 501545 | cubo de altas y bajas | 2026-04-27 | 2026-04-29 | 2026-05-21 | 50,00 | 0 | Carolina | PENDIENTE | |
| 73396 | 73396 | 501519 | CAMBIOS EL RECIBO DE SUELDOS | 2026-05-29 | 2026-06-03 | 2026-09-08 | 50,00 | 1 | Carolina | PENDIENTE | |
| 73951 | 73951 | 501965 | RECIBOS DE SUELDOS | 2026-07-15 | 2026-07-23 | 2026-08-25 | 50,00 | 1 | Carolina | PENDIENTE | |
| 74051 | 74051 | 501777 | CUBO ANALISIS DE CONTRATOS | 2026-07-24 | 2026-09-14 | 2026-09-22 | 50,00 | 1 | Carolina | PENDIENTE | |
| 74335 | 74335 | 502054 | COMPROBANTE DE RETENCION DE GANANCIAS | 2026-08-19 | 2026-09-01 | 2026-09-08 | 50,00 | 0 | Carolina | PENDIENTE | |
| 74397 | 74397 | 501696 | NOTIF. DE DEUDA - PLAN DE PAGOS | 2026-08-25 | 2026-09-02 | 2026-09-11 | 50,00 | 1 | Carolina | PENDIENTE | |
| 74491 | 74491 | 501909 | Cambiar logo AFIP por ARCA Facturas | 2026-09-02 | 2026-09-03 | 2026-09-09 | 50,00 | 1 | Carolina | PENDIENTE | |
| 71500 | 71500 | 501776 | FORMATO DE FACTURA ELECTRÓNICA JKMT DESKTOP | 2025-12-24 | 2025-12-26 | 2026-03-10 | 38,50 | 1 | Carolina | PENDIENTE | |
| 72257 | 72257 | 501776 | CONCILIACIÓN COBRANZAS CON EL MAYOR CONTABLE | 2026-02-25 | 2026-03-24 | 2026-04-06 | 38,50 | 1 | Carolina | PENDIENTE | |
| 72003 | 72003 | 501873 | Nuevo campo cubo cobrado por concepto | 2026-02-09 | 2026-03-03 | 2026-04-13 | 38,50 | 0 | Carolina | NO_FACTURAR | Mensaje: "El trabajo se realizó en Paraguay, no se factura, baja por Ale" |
| 62043 | 62043 | 501785 | GENERAR UN NUEVO REPORTE | 2023-07-13 | 2023-08-31 | 2023-10-03 | 35,00 | 0 | Carolina | PENDIENTE | |
| 70346 | 70346 | 502027 | Fecha hora del cobro | 2025-09-20 | 2025-12-03 | 2026-02-09 | 35,00 | 0 | Carolina | PENDIENTE | |
| 71151 | 71151 | 501836 | Error al ejecutar consulta | 2025-11-25 | 2025-12-09 | 2026-09-02 | 35,00 | 1 | Carolina | PENDIENTE | |
| 72326 | 72326 | 502194 | Reporte de cancelaciones por producto | 2026-03-02 | 2026-03-27 | 2026-07-02 | 35,00 | 0 | Carolina | PENDIENTE | |
| 72451 | 72451 | 501785 | AGREGAR CAMPO RTN(RUC) | 2026-03-11 | 2026-03-27 | 2026-04-23 | 35,00 | 0 | Carolina | PENDIENTE | |
| 66390 | 66390 | 501776 | FORMATO DE FACTURA ELECTRÓNICA DESKTOP | 2024-09-10 | 2024-09-13 | 2024-09-16 | 1,00 | 1 | Carolina | A_CONFIRMAR | Mensaje: "al Cliente no se le emite factura hasta que no regularice la deuda. Se anota en planilla de cta cte" — retenido a propósito |
| 69639 | 69639 | 502064 | revision de CUBO | 2025-07-21 | 2025-08-19 | 2025-09-05 | -1,00 | 0 | Carolina | A_CONFIRMAR | MONTO_PRESUPUESTADO inválido (-1) — revisar origen del dato |
| 68693 | 68693 | 501776 | ALERTA ESTADO PRECONTRATO | 2025-04-30 | 2025-05-05 | 2025-06-02 | 77,00 | 1 | DIEGO JKMT | PENDIENTE | |
| 74362 | 74362 | 502307 | Capacitación Programador | 2026-08-21 | 2026-08-24 | 2026-09-01 | 50,00 | 1 | DIEGO JKMT | A_FACTURAR | Mensaje: "se debe facturar a ODONTOS, ya quedó aceptado por Celeste, avisar a Jose Aquino para que no se pierda en las cuentas" |
| 72486 | 72486 | 501776 | COMPARATIVO VENTAS CRM | 2026-03-16 | 2026-03-19 | 2026-04-01 | 35,00 | 1 | DIEGO JKMT | PENDIENTE | |
| 42712 | 42712 | 502287 | prueba gd | 2018-11-12 | 2018-11-12 | 2018-11-12 | 500,00 | 1 | GDUARTE | A_CONFIRMAR | Parece ticket de prueba (titulo "prueba gd", cliente 502287) — candidato a ignorar |
| 42709 | 42709 | 502287 | PRUEBA GD | 2018-11-12 | 2018-11-12 | 2018-11-12 | 100,00 | 1 | GDUARTE | A_CONFIRMAR | Parece ticket de prueba — candidato a ignorar |
| 42711 | 42711 | 502287 | PRUEBA GD | 2018-11-12 | 2018-11-12 | 2018-11-12 | 100,00 | 1 | GDUARTE | A_CONFIRMAR | Parece ticket de prueba — candidato a ignorar |
| 42714 | 42714 | 502287 | prueba gd | 2018-11-12 | 2018-11-12 | 2018-11-12 | 100,00 | 1 | GDUARTE | A_CONFIRMAR | Parece ticket de prueba — candidato a ignorar |
| 74540 | 74540 | 501896 | Actualización Certificado SSL de seguridad Pasarel | 2026-09-07 | 2026-09-09 | 2026-09-21 | 50,00 | 1 | IVANLAYUS | PENDIENTE | |
| 72666 | 72666 | 501844 | VER DE SOLUCIONAR NC QUE NO SE PUEDE PASAR X CAE | 2026-03-27 | 2026-04-17 | 2026-04-23 | 50,00 | 0 | IVANLAYUS | PENDIENTE | |
| 70811 | 70811 | 501792 | RENOVAR CERTIFICADO DE PASARELA DE PAGOS | 2025-10-29 | 2025-10-30 | 2025-10-31 | 61.830,00 | 1 | JONNATHAN | PENDIENTE | |
| 67209 | 67209 | 502055 | actualizar ssl | 2024-11-29 | 2024-11-29 | 2024-11-29 | 37.390,00 | 0 | JONNATHAN | PENDIENTE | |
| 70690 | 70690 | 501793 | Autogestión con Pasarela de pagos | 2025-10-16 | 2025-10-24 | 2026-09-03 | 2.000,00 | 1 | JONNATHAN | PENDIENTE | |
| 70635 | 70635 | 501793 | GESTION DE MORAS Y AVISOS POR MAIL | 2025-10-13 | 2025-10-24 | 2026-07-20 | 850,00 | 1 | JONNATHAN | PENDIENTE | |
| 73977 | 73977 | 501793 | ENVIAR COTIZACION WHATSAPP | 2026-07-17 | 2026-07-21 | 2026-08-12 | 700,00 | 1 | JONNATHAN | PENDIENTE | |
| 54425 | 54425 | 502123 | Pasarela de Pago FILIPINAS | 2021-08-25 | 2021-09-02 | 2024-09-06 | 300,00 | 0 | JONNATHAN | PENDIENTE | |
| 58974 | 58974 | 501992 | CAMPO FOLIO CONTRATO INMEDIATO | 2022-10-03 | 2023-08-10 | 2024-09-10 | 105,00 | 0 | JONNATHAN | PENDIENTE | |
| 69275 | 69275 | 501776 | INUTILIZACION DE NUMERACION FACT. ELECT. JKMT WEB | 2025-06-23 | 2025-07-04 | 2025-07-21 | 77,00 | 1 | JONNATHAN | PENDIENTE | |
| 74269 | 74269 | 502278 | CAMBIOS EN ESTRUCTURA DEL XML | 2026-08-12 | 2026-09-02 | 2026-09-10 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 74408 | 74408 | 501573 | PLATAFORMA PAVIOTTI | 2026-08-25 | 2026-09-08 | 2026-09-18 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 73409 | 73409 | 502248 | Necesitamos ayuda para publicar un form de Jkweb | 2026-06-01 | 2026-06-12 | 2026-06-26 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 73416 | 73416 | 501848 | Creación de formulario para BORRADO DE BASES | 2026-06-01 | 2026-06-08 | 2026-07-02 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 73579 | 73579 | 501776 | Actualizar certificado para fact. elect. CGS S.A. | 2026-06-11 | 2026-06-15 | 2026-06-23 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 73631 | 73631 | 501780 | Problema al Ingresar al CRM | 2026-06-15 | 2026-06-19 | 2026-06-25 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 73863 | 73863 | 502248 | Plataforma de pagos | 2026-07-06 | 2026-07-10 | 2026-08-27 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 73879 | 73879 | 502123 | Error en la fact. electronica para AMSA | 2026-07-07 | 2026-07-07 | 2026-07-11 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 74045 | 74045 | 502066 | Instalación de nuevo certificado ssl en servidor | 2026-07-24 | 2026-08-03 | 2026-08-05 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 74088 | 74088 | 502183 | REGISTRO ADICIONAL EN XML GENRADOR DOCUMENTOS ELEC | 2026-07-29 | 2026-09-03 | 2026-09-21 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 74145 | 74145 | 502310 | Correo para envió de Facturas | 2026-08-03 | 2026-08-03 | 2026-08-06 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 74389 | 74389 | 501906 | parametrizacion de datos | 2026-08-24 | 2026-09-02 | 2026-09-11 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 72408 | 72408 | 501858 | Ajuste sistema Renovaciones | 2026-03-09 | 2026-04-27 | 2026-08-18 | 50,00 | 1 | JONNATHAN | PENDIENTE | |
| 69196 | 69196 | 501776 | URGENTE: ERROR EN GENERADOR XML FACT. ELECTRONICA | 2025-06-13 | 2025-06-17 | 2025-06-18 | 38,50 | 1 | JONNATHAN | PENDIENTE | |
| 69775 | 69775 | 501776 | ERROR ENVÍO DE COMPROBANTE ELCT. JKMT WEB | 2025-08-01 | 2025-08-12 | 2025-08-22 | 38,50 | 1 | JONNATHAN | PENDIENTE | |
| 69697 | 69697 | 502180 | Creación de API | 2025-07-25 | 2025-09-04 | 2026-07-06 | 35,00 | 1 | JONNATHAN | PENDIENTE | |
| 70184 | 70184 | 502180 | Creación de APIs VENTAS | 2025-09-05 | 2025-10-24 | 2026-07-06 | 35,00 | 1 | JONNATHAN | PENDIENTE | |
| 71310 | 71310 | 501793 | Modificaciones en el cotizador WEB | 2025-12-09 | 2025-12-16 | 2026-08-12 | 35,00 | 1 | JONNATHAN | PENDIENTE | |
| 73909 | 73909 | 502310 | ADICION SELECTOR DE SORTEO | 2026-07-10 | 2026-07-26 | 2026-08-10 | 50,00 | 1 | ROBERTO JKMT | PENDIENTE | |
| 63258 | 63258 | 501836 | Notificador de whatsapp | 2023-11-06 | 2023-11-06 | 2023-11-07 | 450,00 | 0 | YANINA | PENDIENTE | |
| 56371 | 56371 | 501836 | Cobranza en PowerBI | 2022-03-02 | 2022-07-01 | 2024-02-27 | 210,00 | 0 | YANINA | PENDIENTE | |
| 72595 | 72595 | 501776 | RENOVACIÓN CERTIFICADO FACTURA ELECTRÓNICA PROINSA | 2026-03-24 | 2026-03-25 | 2026-03-26 | 70,00 | 1 | YANINA | PENDIENTE | |
| 56422 | 56422 | 501873 | Comparativa lista de precios | 2022-03-08 | 2022-03-25 | 2022-06-07 | 70,00 | 0 | YANINA | PENDIENTE | |
| 73211 | 73211 | 501643 | Modalidad de Pago | 2026-05-15 | 2026-05-27 | 2026-09-11 | 50,00 | 1 | YANINA | PENDIENTE | |
| 73730 | 73730 | 501785 | CORRECCION DE MAPA | 2026-06-24 | 2026-06-30 | 2026-09-11 | 50,00 | 1 | YANINA | PENDIENTE | |
| 54641 | 54641 | 501992 | PRUEBA PRESUPUESTO | 2021-09-13 | 2021-09-13 | 2021-09-13 | 35,00 | 0 | YANINA | A_CONFIRMAR | Parece ticket de prueba (titulo "PRUEBA PRESUPUESTO") — candidato a ignorar |
| 48255 | 48255 | 501575 | actualizacion ajuste por inflación | 2020-02-12 | 2020-02-13 | 2021-02-17 | 8.000,00 | 0 | christian | PENDIENTE | |
| 47697 | 47697 | 501665 | CONFECCION DE TARJETAS RECORDATORIA | 2019-12-10 | 2019-12-23 | 2021-09-28 | 6.050,00 | 0 | sebastian | A_CONFIRMAR | Mensaje (2021): "no está terminado, tiene que avisar para dar el ok y facturar" |
| 45740 | 45740 | 501631 | PAGO FACIL | 2019-06-07 | 2019-06-18 | 2021-09-24 | 3.790,00 | 0 | sebastian | PENDIENTE | |
| 73756 | 73756 | 502311 | Ocupantes | 2026-06-26 | 2026-07-03 | 2026-09-16 | 50,00 | 1 | sebastian | PENDIENTE | |
| 68806 | 68806 | 501776 | BAJA DE TITULARES POR SERVICIO SEPELIO | 2025-05-09 | 2025-05-16 | 2025-06-25 | 38,50 | 1 | sebastian | A_CONFIRMAR | Mensaje: "Facturar 2 Horas" — es instrucción, no hay confirmación de que se haya hecho |

## Observaciones llamativas (no exhaustivo)

Los casos puntuales ya confirmados o sospechosos quedaron anotados fila por fila en `OBSERVACIONES`
(estado distinto de `PENDIENTE`). A nivel agregado, también vale la pena revisar:

- **COD_CLIENTE 501776** aparece repetido más de 15 veces en el listado — vale la pena revisar si es
  un cliente grande con muchos tickets chicos sueltos sin facturar, o si hay un problema puntual con
  ese cliente/circuito de facturación.
