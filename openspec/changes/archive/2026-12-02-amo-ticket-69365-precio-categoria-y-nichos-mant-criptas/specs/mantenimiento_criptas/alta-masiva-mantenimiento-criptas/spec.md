## MODIFIED Requirements

### Requirement: Búsqueda de criptas candidatas
El formulario `abm/mantenimiento_criptas` SHALL listar en `GRILLA_CRIPTAS`, al pulsar `BTN_BUSCAR`,
las parcelas (criptas o nichos, sin distinguir el tipo de parcela) devueltas por
`PROC_LIST_CRIPTAS_INI_MANT` que cumplan todas estas condiciones:
- tienen un registro en `COSTOS_PARCELAS` con `OBRA_FINALIZADA = 1`;
- están asociadas, por `CONTRATOS_PARCELAS`, a un contrato de venta (`CONTRATOS`) activo: su
  `COD_ESTADO_CONTRATO` tiene `ESTADOS_CONTRATOS.ACTIVO = 1`. No se usan precontratos;
- no tienen el mantenimiento iniciado: la propuesta del contrato no tiene ninguna configuración
  activa en `CONFIG_CUOTAS_PERIODICAS` de la categoría de la plantilla elegida.

Los filtros son opcionales y se combinan entre sí:
- manzana (`FILTRO_MANZANA`, sobre `PARCELA.COD_MANZANA`);
- ubicación desde y hasta (`FILTRO_UBIC_LETRA_DESDE` + `FILTRO_UBIC_NRO_DESDE`,
  `FILTRO_UBIC_LETRA_HASTA` + `FILTRO_UBIC_NRO_HASTA`, sobre `PARCELA.UBICACION_LETRA` +
  `PARCELA.UBICACION_NUMERO`, con el orden letra y después número). El número se compara como
  número: si `UBICACION_NUMERO` no es numérico o está vacío, cuenta como 0, y lo cargado en los
  filtros de número también se toma como número (0 si no lo es). Con números y sin letras, se filtra
  solo por el rango numérico.

El formulario SHALL NOT ofrecer filtro por fecha de construcción: no existen los controles
`FILTRO_FECHA_CONS_DESDE` ni `FILTRO_FECHA_CONS_HASTA` y la búsqueda no envía `P_FECHA_CONS_DESDE`
ni `P_FECHA_CONS_HASTA`. `PROC_LIST_CRIPTAS_INI_MANT` SHALL ignorar `P_FECHA_CONS_DESDE` y
`P_FECHA_CONS_HASTA` aunque lleguen con valor.

Cada fila SHALL mostrar el contrato, el cliente titular, la ubicación, la manzana
(`MANZANA.NOMBRE`), la parcela (`PARCELA.LEGAJO`), la fecha de construcción, el precio anual y el
primer cargo sugerido.

Los títulos del formulario SHALL nombrar los dos tipos: `PANEL_CRIPTAS` muestra "Criptas y nichos a
iniciar" y `GRILLA_CRIPTAS` muestra "Criptas y nichos". Los mensajes de `BSAlert` y `BSConfirm` del
formulario SHALL decir "cripta o nicho" (o "criptas o nichos") donde antes decían solo "cripta".

#### Scenario: Solo criptas construidas de contratos activos
- **WHEN** el operador pulsa `BTN_BUSCAR` y en la manzana filtrada hay una cripta con obra finalizada
  y contrato en un estado con `ACTIVO = 1`, otra con contrato en un estado con `ACTIVO = 0` (por
  ejemplo BAJA) y otra sin `OBRA_FINALIZADA = 1`
- **THEN** `GRILLA_CRIPTAS` muestra solo la primera, con su `COSTOS_PARCELAS.FECHA_DESDE` como fecha
  de construcción

#### Scenario: Nichos en la búsqueda
- **WHEN** el operador filtra una manzana de nichos (por ejemplo "MODULO I") que tiene un nicho con
  obra finalizada, contrato activo y sin mantenimiento de la categoría de la plantilla
- **THEN** `GRILLA_CRIPTAS` muestra ese nicho igual que una cripta, con su precio anual y su primer
  cargo sugerido

#### Scenario: Cripta con mantenimiento ya iniciado
- **WHEN** una cripta cumple los filtros pero la propuesta de su contrato ya tiene una configuración
  activa de la categoría de la plantilla elegida
- **THEN** esa cripta no aparece en `GRILLA_CRIPTAS`

#### Scenario: Rango solo por número
- **WHEN** el operador filtra con ubicación desde (número) 10 y hasta (número) 20, sin letras
- **THEN** `GRILLA_CRIPTAS` incluye las criptas con número de ubicación entre 10 y 20 de cualquier
  letra, y excluye las de número 9 y 21

#### Scenario: Rango de ubicación
- **WHEN** el operador filtra con ubicación desde A-10 hasta B-5
- **THEN** `GRILLA_CRIPTAS` incluye A-10, A-25 y B-5, y excluye A-9 y B-6

#### Scenario: Búsqueda sin plantilla elegida
- **WHEN** el operador pulsa `BTN_BUSCAR` sin haber elegido una opción en `PLANTILLA`
- **THEN** el formulario avisa con `BSAlert` que tiene que elegir la plantilla y no invoca
  `PROC_LIST_CRIPTAS_INI_MANT`

#### Scenario: Sin filtro de fecha de construcción
- **WHEN** el operador abre `abm/mantenimiento_criptas`
- **THEN** el panel de filtros muestra manzana y ubicación, pero no "Construida desde" ni
  "Construida hasta"

#### Scenario: Búsqueda desde la pantalla sin fecha de construcción
- **WHEN** el operador busca con la plantilla y una fecha de inicio válidas, con un jardín que tiene
  candidatas (por ejemplo JORDAN)
- **THEN** `GRILLA_CRIPTAS` las muestra, aunque el webservice complete con algún valor
  `P_FECHA_CONS_DESDE` y `P_FECHA_CONS_HASTA`, que el formulario no manda

#### Scenario: Textos para criptas y nichos
- **WHEN** el operador abre `abm/mantenimiento_criptas` y pulsa `BTN_GENERAR` sin haber buscado
- **THEN** los títulos dicen "Criptas y nichos a iniciar" y "Criptas y nichos", y el `BSAlert` pide
  buscar las criptas o nichos antes de generar el mantenimiento

### Requirement: Alta masiva del mantenimiento
Al pulsar `BTN_GENERAR`, el formulario SHALL enviar todas las filas seleccionadas en una sola
invocación de `PROC_INS_MANT_CRIPTAS_MASIVO`, con las líneas en un parámetro BLOB. Por cada línea que
se procesa bien, el SP SHALL:
- crear una configuración en `CONFIG_CUOTAS_PERIODICAS` con los datos de la plantilla, a nombre del
  titular del contrato (`CONTRATOS_CLIENTES` con carácter Titular), con `COD_PROPUESTA` de la
  cripta o nicho, `COD_MEDIO_COBRO` nulo, `USAR_PRECIOS_CATEGORIA` = 1 (igual que el alta individual)
  y `PRIMER_CUOTA` = 01/01 del año siguiente al de la fecha de inicio;
  - con primer cargo (`CHK_INICIAR_ANIO_SIGUIENTE` sin marcar): `FECHA_INICIO` = fecha de inicio
    normalizada al día 1 e `IMPORTE` = primer cargo, igual que el alta individual;
  - sin primer cargo (`CHK_INICIAR_ANIO_SIGUIENTE` marcada): `FECHA_INICIO` = 01/01 del año siguiente
    e `IMPORTE` = precio anual de lista;
- en ambos casos, crear una fila en `CONFIG_CUOTAS_PER_FECHAIMPORTE` por el precio anual de lista
  desde el 01/01 del año siguiente, como registro del precio al momento del alta (con
  `USAR_PRECIOS_CATEGORIA` = 1 el proceso anual no la usa para cobrar);
- si el primer cargo es mayor a 0, crear en `CUOTAS_PERIODICAS` la cuota 1 de esa configuración por
  el monto del primer cargo, desde el primer día del mes de inicio hasta el 31/12 de ese año,
  pendiente de pago y sin comprobante asociado.

Con `CHK_INICIAR_ANIO_SIGUIENTE` marcada no se crea ninguna cuota. Una línea que falla no deshace
las líneas que ya se procesaron bien.

Las configuraciones que el alta masiva generó antes de este cambio con primer cargo SHALL quedar
corregidas con la misma regla: `FECHA_INICIO` = `FECHA_CUOTA` de su cuota 1 e `IMPORTE` = `MONTO`
de su cuota 1.

Las configuraciones activas que el alta masiva generó antes de este cambio con
`USAR_PRECIOS_CATEGORIA` = 0 SHALL quedar corregidas con `USAR_PRECIOS_CATEGORIA` = 1, sin cambiar
sus fechas, su importe, sus cuotas ni su `CONFIG_CUOTAS_PER_FECHAIMPORTE`.

#### Scenario: Alta con primer cargo
- **WHEN** se genera una línea con fecha de inicio 01/06/2026, precio anual 1.575,00 y primer cargo
  919
- **THEN** su configuración tiene `FECHA_INICIO` = 01/06/2026, `IMPORTE` = 919, `PRIMER_CUOTA` =
  01/01/2027, `USAR_PRECIOS_CATEGORIA` = 1 y `COD_MEDIO_COBRO` nulo;
  `CONFIG_CUOTAS_PER_FECHAIMPORTE` tiene (01/01/2027, 1.575,00); y existe una sola fila en
  `CUOTAS_PERIODICAS` (cuota 1, monto 919, del 01/06/2026 al 31/12/2026) sin comprobante

#### Scenario: Consulta general después del alta
- **WHEN** después de esa alta se consulta el cliente en `abm/consultageneralcliente`
- **THEN** la fila `CONFIG_CUOTAS_PERIODICAS` de la cripta muestra fecha de inicio 01/06/2026 e
  importe 919

#### Scenario: Alta iniciando el año siguiente
- **WHEN** se genera una línea con `CHK_INICIAR_ANIO_SIGUIENTE` marcada y fecha de inicio 01/09/2026
- **THEN** la configuración tiene `FECHA_INICIO` = 01/01/2027, `IMPORTE` = precio anual y
  `USAR_PRECIOS_CATEGORIA` = 1, y no se crea ninguna fila en `CUOTAS_PERIODICAS`

#### Scenario: Primer cargo en 0 sin iniciar el año siguiente
- **WHEN** una línea llega con primer cargo 0 y `CHK_INICIAR_ANIO_SIGUIENTE` sin marcar
- **THEN** esa línea queda excluida con su motivo y no se escribe nada para esa cripta o nicho

#### Scenario: Corrección de las configuraciones ya generadas
- **WHEN** se aplica la corrección sobre una configuración que el alta masiva generó con
  `FECHA_INICIO` = 01/01/2027, `IMPORTE` = 1.575 y cuota 1 de 919 desde el 01/06/2026
- **THEN** la configuración queda con `FECHA_INICIO` = 01/06/2026 e `IMPORTE` = 919, y no cambian
  sus cuotas, su `PRIMER_CUOTA` ni su `CONFIG_CUOTAS_PER_FECHAIMPORTE`

#### Scenario: Corrección de la fuente del precio
- **WHEN** se aplica `UPD_USAR_PRECIOS_CAT_MANT_MASIVO.sql` sobre una configuración activa del alta
  masiva con `USAR_PRECIOS_CATEGORIA` = 0
- **THEN** queda con `USAR_PRECIOS_CATEGORIA` = 1, sin otros cambios, y una segunda corrida del
  script no encuentra filas para corregir

### Requirement: Control de duplicados
`PROC_INS_MANT_CRIPTAS_MASIVO` SHALL volver a validar cada línea antes de escribir. Una cripta o nicho
que ya tiene el mantenimiento iniciado (según la misma regla de la búsqueda) o cuyo contrato dejó de
estar activo (`ESTADOS_CONTRATOS.ACTIVO = 1`) SHALL quedar excluida con su motivo, sin escribir nada.
Los motivos que devuelve `PRV_GET_CRIPTA_INI_MANT` SHALL decir "cripta o nicho" donde antes decían
"cripta".

#### Scenario: Cripta procesada dos veces
- **WHEN** se envía una cripta que otra tanda ya procesó después de la búsqueda
- **THEN** esa línea queda excluida con el motivo "La cripta o nicho ya tiene el mantenimiento
  iniciado." y no se crea una segunda configuración

#### Scenario: Cripta ya procesada no vuelve a aparecer
- **WHEN** el operador repite la misma búsqueda después de generar una tanda
- **THEN** las criptas procesadas ya no aparecen en `GRILLA_CRIPTAS`

### Requirement: Compatibilidad con el proceso anual de cuotas
Las configuraciones creadas por este formulario SHALL poder ser tomadas por el proceso anual de
generación de cuotas de mantenimiento aunque tengan `COD_MEDIO_COBRO` nulo, sin error. Las cuotas de
los años siguientes SHALL cobrarse con el importe vigente de la categoría
(`SUM(CAT_CUOTAS_SERVICIOS.IMPORTE)`), igual que los mantenimientos del alta individual, de modo que
un aumento del importe de la categoría se aplique también a ellas.

#### Scenario: Proceso anual sobre una configuración sin medio de cobro
- **WHEN** el proceso anual de generación de cuotas corre sobre una configuración creada por
  `PROC_INS_MANT_CRIPTAS_MASIVO`
- **THEN** genera las cuotas del año que empieza en su `FECHA_INICIO` sin error, con el medio de
  cobro vacío y con el importe vigente de `CAT_CUOTAS_SERVICIOS` de su categoría

#### Scenario: Aumento del importe de la categoría
- **WHEN** el importe de `CAT_CUOTAS_SERVICIOS` de la categoría pasa de 1.575 a 1.700 con vigencia
  desde el 01/01/2027, y el proceso anual genera la cuota 2027 de una configuración del alta masiva
- **THEN** la cuota 2027 sale por 1.700, igual que la de un mantenimiento del alta individual
