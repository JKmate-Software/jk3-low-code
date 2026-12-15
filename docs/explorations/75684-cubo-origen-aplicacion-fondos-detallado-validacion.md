# Validación de ticket #75684 — CREAR UN CUBO (CUBO DE ORIGEN Y APLICACION DE FONDOS DETALLADO)

**Veredicto:** Pedido bien planteado (actualizado el 2026-12-15 con las respuestas de seguimiento:
la regla de agrupación quedó definida y verificada en omsa-test). Antes: confirmar necesidad.

- Cliente: ORGANIZACION MARTINEZ S.A. (OMSA), contacto Adriel Sol Medina. Proceso: Cubos Paneles.
- Asignado a Roberto Gomez, prioridad baja, nueva funcionalidad, sin presupuesto ni tarea.

## Pedido literal
> "CRAR UN CUBO (CUBO DE ORIGEN Y APLICACION DE FONDOS DETALLADO)
> Y DENTRO DE ESE CUBO EN LOS INGRESOS NECESITARIA QUE SALGAN SEPARADOS LOS CLIENTES QUE TIENE PLAN
> OMSA Y BASICO POR UN LADO Y POR OTRO LO QUE TIENE PLAN COMUNIDAD
> ADJUNTO ARCHIVO CON LO QUE NECESITARIA DE INFO DENTRO DEL CUBO" (msj 27192, con 1 adjunto JPEG)

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | Un cubo de origen y aplicación de fondos detallado, con los ingresos separados en dos grupos: plan OMSA + Básico, y plan Comunidad. |
| Solución implícita | En parte. El cubo es el formato. La separación por plan es la necesidad concreta. |
| Objetivo / necesidad | Probable: ver cuánto ingresa por cada línea de planes. Los tres planes son nuevos (vigentes desde el 01/09/2026). Comunidad parece un producto distinto de OMSA/Básico, que van juntos. **No lo dice explícitamente.** |
| Contexto y motivo | Probablemente el lanzamiento de los planes nuevos. Frecuencia y período, desconocidos. |
| Reglas o restricciones citadas | La agrupación: OMSA y Básico juntos, Comunidad aparte. |
| Apertura | No. El adjunto define "lo que necesitaría de info". |

## Señales de alerta
- **El adjunto muestra la necesidad real**: el JPEG trae la información que esperan. **No se pudo
  ver** porque la descarga se bloqueó en la sesión. Antes de definir columnas hay que verlo.
- **Supone 1 a 1 cliente ↔ plan**: en omsa-test, 21 clientes tienen configuraciones de cuota con
  planes distintos. Un cobro de un cliente con dos planes no cae en un solo grupo si se asigna por
  cliente. Hay que asignarlo por la cuota o configuración que se cobra.
- **Faltan grupos (el dato puede no existir para todos)**: los ingresos de clientes con planes
  viejos (Cobertura de sepelio, Serv. médico, etc., vencidos en 2022 pero con la mayoría de las
  configuraciones) y los ingresos que no vienen de un cliente con plan (ventas, otros ingresos) no
  entran en ninguno de los dos grupos. Hay que definir dónde van ("Otros/Sin plan").
- **Pide un dato sin decir para qué**: ¿comparar los planes entre sí, controlar el lanzamiento,
  conciliar con caja? Eso define si alcanza con totales por grupo o hace falta el detalle por cliente.

## Verificación en el sistema (omsa-test)
- No hay ningún cubo de origen y aplicación (`PANELES` por nombre o por `CONSULTA_SQL` que use
  `ORIGEN_APLI`).
- Existen `ORIGEN_APLICACION_FONDOS`, `ORIGEN_APLICACION_FONDOS_SECTOR` y `ORIGEN_APLI_DETAL`
  (`FECHA_DESDE, FECHA_HASTA`). Este último devuelve, entre otros: tipo de comprobante, concepto,
  cuenta, agrupación, sector, debe/haber, fecha, concepto del artículo, proveedor, **cliente**,
  total, detalle, debe/haber del detalle, `COD_MOVIMIENTO`, empresa, grupos, categoría del cliente y
  tipo de concepto. **No trae el plan.**
- Planes en `PLAN_SERVICIOS_SOCIALES`: 32 PLAN COMUNIDAD, 33 PLAN BASICO y 34 PLAN OMSA, vigentes
  desde el 01/09/2026.
- El plan del cliente no está en `CONTRATOS_SS_PLAN_SERVICIOS_SOC` (vacía) ni en
  `CLIENTES_PLANES_SERVICIOS`. Está en `CONFIG_CUOTA_PER_CLIENTES.COD_PLAN_SERVICIO` (así lo lee
  `PRC_CARTERA_PARTICULARES`). Configuraciones por plan en omsa-test: 24 Sepelio 16.666, 30 Serv.
  médico 2.431, 26 Parcela 152, **32 Comunidad 91 (88 clientes)**, 28 Cremación 71, **34 OMSA 30**,
  **33 Básico 1**, otros 6.
- **Sin verificar**: el adjunto, la base de producción (omsa-test puede estar desactualizada en
  cantidades), y cómo vincular un ingreso del SP con la configuración de cuota cobrada (por
  `COD_MOVIMIENTO` → imputación → deuda → configuración).

## Alternativas

| Alternativa | Qué resuelve | Riesgo / a quién afecta |
|---|---|---|
| A. Lo pedido tal cual: cubo sobre `ORIGEN_APLI_DETAL` + dimensión de plan, asignada por cliente | Separa los ingresos en los dos grupos pedidos. | Los clientes con varios planes quedan mal asignados. Hay que modificar el SP o envolverlo, porque el SP no trae el plan. |
| B. Sin desarrollo | Ninguna real: el cubo no existe y el SP no trae el plan. | — |
| **C. Recomendada**: cubo sobre un SP envoltorio de `ORIGEN_APLI_DETAL` (sin tocar el original), con una dimensión "Grupo de plan" (OMSA/Básico · Comunidad · Otros/Sin plan) asignada por la cuota cobrada, y las columnas que pida el adjunto | Lo pedido, sin perder ingresos (los que no son de los planes nuevos quedan en "Otros") y sin ambigüedad por cliente. | Un objeto nuevo en la base de OMSA, que solo afecta al cubo nuevo. Hay que ver el rendimiento en períodos largos. |

## Mensaje al cliente

> Hola Adriel, entendemos que lo que necesitan es ver el origen y la aplicación de fondos con los
> ingresos separados según el plan del cliente: por un lado Plan OMSA y Plan Básico, y por otro Plan
> Comunidad. Antes de armarlo queremos confirmar algunos puntos, porque no todos los ingresos
> encajan directamente en esos dos grupos:
>
> 1. Los ingresos de clientes que todavía tienen los planes anteriores (por ejemplo, cobertura de
>    sepelio o servicio médico) y los que no vienen de un cliente con plan (ventas, otros ingresos):
>    ¿los mostramos en un tercer grupo "Otros / sin plan"?
> 2. Hay clientes con más de un plan. ¿Está bien que cada cobro se asigne según el plan de la cuota
>    que se está pagando?
> 3. ¿Necesitan ver el detalle por cliente o les alcanza con los totales de cada grupo?
> 4. ¿Qué período suelen consultar (un mes, un año)?
>
> Con el archivo que nos mandaron armamos las columnas del cubo.

(Publicado el 2026-12-14 como Roberto Gomez, msj 27937, sin revisar contra el adjunto.)

Relacionado: el ticket #75682 (OASIS NORTE SA, "CUBO ORIGEN Y APLICACIÓN DE FONDOS DETALLADOS") pide
lo mismo para otro cliente. Ver si el cubo base se comparte.

## Exploración (2026-12-14, omsa-test + Delphi)

- **El adjunto** (`workspace/75684/27EDD150F7BD7B6BBEB99F958EE0E8EB.jpeg`) es el cubo Delphi
  `TFormCuboOrigenAplicFondosDetallado` (`C:\Delphi\modulofondos\uCuboOrigenAplicacionDetalles.pas`).
  Usa `select * FROM ORIGEN_APLI_DETAL(:FECHA_DESDE,:FECHA_HASTA)`, con 23 dimensiones (Detalle,
  Cuenta, Empresa, Cliente, Proveedor, Tipo Comprobante, Concepto Movimiento, Tipo Resultado, Fecha,
  Mes, Grupos, Cat. Clientes, etc.) y los indicadores `DEBE_DET`/`HABER_DET`. La captura muestra Tipo
  Resultado en columnas, Cuenta en filas (Efectivo, Banco Credicoop, Banco Nación, Banco Galicia,
  Recaudación Mercado Pago) y Concepto Movimiento, Comprobante, Fecha Mov, Tipo Comprobante y Detalle
  como dimensiones disponibles. **El pedido es pasar ese cubo a JK3, más la separación por plan.**
- **`ORIGEN_APLI_DETAL` falla en omsa-test** (20 al 26/10/2026): "string right truncation, expected
  length 40, actual 50". La salida `TIPO_COMPROBANTE` es VARCHAR(40) y hay tipos de 45 caracteres
  ("Recibo Cobranza Parque Digital (Electronicos)"). `ORIGEN_APLICACION_FONDOS` sí corre. No hay
  alias de producción de OMSA para comparar.
- **Vínculo ingreso → plan**: `MOVIMIENTOS_FONDOS (COD_TALONARIO, NRO_COMPROBANTE)` →
  `CUOTAS_PERIODICAS (COD_TALONARIO_IMPUTACION, NRO_COMPROBANTE_IMPUTACION)` → `COD_CONFIGURACION` →
  `CONFIG_CUOTA_PER_CLIENTES` (integrantes vigentes con `FECHA_SALIDA` nula; `COD_PLAN_SERVICIO` e
  `IMPORTE` por integrante). Las facturas y los recibos de cuota no tienen `COD_MOVIMIENTO_FONDO`:
  `DISTRIBUIR_INGRESO` los deja en "SIN IMPUTAR".
- **Grupos mixtos**: un grupo familiar (configuración) puede tener integrantes de planes distintos
  (p. ej. la config 2746: Sepelio 9.200 + OMSA 11.200). Separar un cobro exige prorratearlo por
  `IMPORTE`.
- **Distribución (octubre 2026, omsa-test)**: 2.073 movimientos de cuotas periódicas (54,96 M) y 34
  de otro origen (65,17 M, incluye egresos). Por plan de los movimientos de cuotas: 24 Cobertura de
  sepelio 2.040, 32 Comunidad 23, 34 OMSA 14, otros 3. **Con la base de testing, el 98% de los cobros
  de cuotas no cae en ninguno de los dos grupos pedidos.**
- **Cubo JK3**: `PANELES` (`CONSULTA_SQL`, `TIPO_PANEL` 'Tabla Dinamica') + `DIMENSIONES_PANELES`
  (`NOMBRE`, `CAMPO`, `POSICION`) + `PARAMETROS_PANELES` (fechas). Se arma por script en la base del
  cliente, como en el #75577.
- **Ticket #75682 (Oasis Norte)**: es el mismo cubo Delphi, que piden pasar a JK3 tal cual, sin
  separar por plan. Su adjunto (`workspace/75682/899300D86E3218A7821C9F5246960CB0.png`) muestra el
  desglose Cuenta > Detalle > Comprobante > Fecha Mov > Tipo Comprobante Usuario > Proveedor. En
  oasis-test, `ORIGEN_APLI_DETAL` es otra versión (7.991 caracteres contra 7.397 en OMSA) y corre
  bien en octubre de 2026: ningún tipo de comprobante pasa de 30 caracteres.

## Respuestas del cliente (2026-12-14, msj 28081 a 28105)

1. **Clientes sin plan identificado**: se clasifican por "código de CARNET". Carnet 1 a 10.000 son
   OMSA y/o Básico; carnet 10.001 a 13.418 son Comunidad ("13418 último cliente cargado en sistema
   viejo").
2. **Cliente con los dos planes**: cada parte va al total de su plan (confirma el prorrateo por plan).
3. **Nivel de detalle**: solo los totales por plan. Adjunto nuevo
   (`workspace/75684/msj28101/8F0BEE0E5F615EBEDD371D119AE78DEB.png`): grilla del sistema viejo
   "Detalle de Formas de Cobranza y Tipos de Cliente", con columnas Nombre, FormaDePago e Importe y
   filas "Subtotal para OMSA" 806.800, "Subtotal para Plan Comunidad" 5.700.000 y TOTAL 6.506.800.
4. **Período**: rango libre (semana, mes, año): parámetros fecha desde / hasta.

### Análisis de las respuestas (omsa-test)
- **"Código de carnet" no es `COD_CLIENTE`**: ningún integrante vigente tiene `COD_CLIENTE` ≤ 13.418.
- **`CLIENTES.LEGAJO_EXTRA` es candidato, pero no cierra**: con ese campo hay integrantes de plan
  Comunidad (32) en el rango 1-10.000 (12), y 5.482 integrantes de Sepelio con legajo > 13.418, que
  la regla no cubre. Los 78 integrantes de los planes nuevos no tienen legajo.
- **Regla propuesta**: plan 33/34 → OMSA/Básico; plan 32 → Comunidad; otro plan → por rango de
  carnet; fuera de rango o sin carnet → "Otros".
- **La captura cambia la forma del entregable**: no es el cubo detallado sino una grilla de totales
  por grupo, con forma de pago. ¿Es una sección aparte del cubo del #75682, otro panel, o una
  dimensión "Grupo de plan" dentro del mismo cubo? En la captura Comunidad (5,7 M) supera a OMSA
  (0,8 M); en omsa-test, Comunidad es el 1,4% de lo cobrado.

## Análisis de las capturas (2026-12-15)

- **Captura 1 (cubo Delphi)**: tabla dinámica Cuenta × Tipo Resultado. Ingresos solo en DEBE
  (131.032.800,20) y egresos solo en HABER (104.607.710,29); cuentas Efectivo, Credicoop, Nación,
  Galicia y Mercado Pago. No tiene ninguna dimensión de plan ni de tipo de cliente: es el cubo a
  migrar, igual al del #75682.
- **Captura 2 (sistema viejo)**: es **otro informe**, "Detalle de Formas de Cobranza y Tipos de
  Cliente", no el cubo. Muestra solo subtotales (la columna FormaDePago está vacía en esas filas,
  probablemente agrupada/colapsada). Total 6.506.800 contra 131 M de ingresos del cubo: cubre solo la
  cobranza de cuotas, no todos los ingresos. Montos redondos (806.800 y 5.700.000).
- **"Forma de pago" ≈ cuenta de fondos** (Efectivo, bancos, Mercado Pago), que el cubo ya tiene como
  dimensión "Cuenta". Si el grupo de plan es una dimensión del cubo, Grupo × Cuenta da el informe de la
  captura 2 sin un desarrollo aparte.
- **Descartado: "Tipos de Cliente" ≠ categoría o grupo del cliente.** `ORIGEN_APLI_DETAL` ya trae
  `CAT_CLIENTE` y `GRUPOS`, pero en omsa-test `CAT_CLIENTES` solo tiene "beneficiarios" (20.842) y
  "migracion" (7.746), y `CLIENTES_GRUPOS` está vacía. El grupo de plan hay que calcularlo (plan de la
  cuota cobrada o carnet).
- **Riesgo de dimensión mal ubicada**: el SP emite una fila por cada línea de `DISTRIBUIR_INGRESO`, y
  los cobros de cuota quedan en "SIN IMPUTAR". La dimensión de plan tiene que calcularse sobre el
  movimiento (vía `CUOTAS_PERIODICAS`), prorrateada por integrante, y aplicarse solo a INGRESO; los
  egresos van a "No aplica".

## Respuestas de seguimiento (2026-12-15, msj 28460 a 28463)

1. **Carnet**: "lo vemos en Imputación y Facturación y en Generación de Servicios Sociales; en
   Consulta Mostrador se ve como Solicitud".
2. **Carnets > 13.418**: "ya están identificados según el plan que se le coloca en Generación de
   Servicios Sociales".
3. **Forma de pago**: no. "Solo los totales de cada plan y el total general".

Captura (`workspace/75684/2026-12-15/C5C92C8BC063D580ECAEF6B630EECEF6.png`): Generación de Servicios
Sociales, Carnet **13459**, popup Integrantes de BROULLOUD ROSA HIGINIA con Plan = PLAN COMUNIDAD
(opciones: Básico, Comunidad, OMSA), importe 25.000, grilla con 2 integrantes (Titular, Hijo).

### Verificación (omsa-test)
- **Carnet = `COD_CONFIGURACION`** (grupo de cuota). El 13459 de la captura es la configuración
  vigente de esa clienta (plan 32, importe 25.000) y de su hijo (GODOY EDUARDO EMMANUEL, plan 32).
  Antes estaba en la 10124 (plan 32, salida 22/10/2026), que el rango ya ubicaba en Comunidad.
- **No es** `CLIENTES.SOLICITUD` (nula) ni `LEGAJO_EXTRA` (10065).
- **La regla no tiene conflictos** (integrantes vigentes):

| Carnet | OMSA/Básico (33/34) | Comunidad (32) | Plan viejo |
|---|---|---|---|
| 1 a 10.000 | 3 grupos | 0 | 967 grupos (2.270 integrantes) |
| 10.001 a 13.418 | 0 | 10 grupos | 3.319 grupos (7.900 integrantes) |
| > 13.418 | 16 grupos | 29 grupos | **0** |

- **Ningún grupo > 13.418 mezcla Comunidad con OMSA/Básico**: no hace falta prorratear por integrante.
  El caso "un cliente con los dos planes" son grupos distintos y se resuelve por la cuota cobrada.
- **Vínculo cobro → grupo verificado**: `MOVIMIENTOS_FONDOS (COD_TALONARIO, NRO_COMPROBANTE)` →
  `CUOTAS_PERIODICAS (COD_TALONARIO_IMPUTACION, NRO_COMPROBANTE_IMPUTACION).COD_CONFIGURACION`.
  Octubre de 2026: 2.073 recibos de cuotas, **1.535 Comunidad y 538 OMSA/Básico, 0 mixtos, 0 sin
  grupo**.

### Regla final
- Carnet 1 a 10.000 → OMSA/Básico; 10.001 a 13.418 → Comunidad (cualquiera sea el plan).
- Carnet > 13.418 → por el plan del grupo (33/34 OMSA/Básico, 32 Comunidad); otro plan → "Otros"
  (hoy no hay ninguno; queda como resguardo).
- Ingresos que no vienen de una cuota (ventas, otros ingresos) → fuera de los dos grupos.

### Entregable
**Alcance confirmado por el desarrollador el 2026-12-15** (ver "Alcance confirmado" al final): el cubo
detallado (como el de Delphi) con una dimensión "Grupo de plan" en los ingresos. "Solo los totales de
cada plan" significa sin detalle por cliente ni por forma de pago dentro de la separación, **no** un
panel de totales en lugar del cubo. La dimensión sale del carnet de la cuota cobrada, sin prorrateo.

## Pendiente
- ~~Ver el adjunto~~: visto el 2026-12-14. Es el cubo Delphi; las columnas salen de
  `uCuboOrigenAplicacionDetalles.pas`.
- ~~Grupo de los planes viejos~~: resuelto por rango de carnet (2026-12-15).
- Truncamiento de `TIPO_COMPROBANTE`: se amplía la salida a VARCHAR(100) en la base de OMSA (falla
  también en producción; sin consumidores JK3, en Delphi solo el cubo).
- ~~Confirmar las cantidades por plan en producción de OMSA~~: hecho el 2026-12-15.
- ~~Vínculo ingreso → configuración de cuota~~: verificado (2026-12-15).
- ~~Respuestas del cliente~~: recibidas el 2026-12-14 y el 2026-12-15.

- Preguntas de seguimiento publicadas el 2026-12-14 (msj 28157): pantalla donde ven el carnet, grupo de los carnets > 13.418 y total por forma de pago.
- ~~Total general y forma~~: resuelto con el alcance confirmado (cubo + dimensión; el total general es
  el del cubo, los ingresos que no son cuotas van a "Otros ingresos").
- Siguiente: `jkmate-propose`. Sin mensaje al cliente: lo entregado se explica en el mensaje de inicio.

## Exploración (2026-12-15, jkmate-explore, omsa-test)

- **Ya hay paneles en OMSA que separan la cobranza por plan**: 5013 "Cobranza Plan Comunidad" y 5014
  "Cobranza Sin Plan Comunidad" (Grafico Barra), sobre `LIST_COBRANZA_CUOTAS_AGRUP_OMSA` /
  `_AGRU_NOMSA` → `LIST_COBRANZA_CUOTASRED_OMSA` / `_NOMSA`. El panel 4 alias `COD_CONFIGURACION AS
  CARNET` (confirma el campo).
  - Criterio Comunidad (`_OMSA`): `COD_CONFIGURACION BETWEEN 10001 AND 13418 OR EXISTS` integrante
    vigente con plan 32. Es la regla del cliente.
  - **Bug en `_NOMSA`**: `(COD_CONFIGURACION < 10001 AND COD_CONFIGURACION > 13418)` es siempre falso,
    así que el filtro queda en "sin integrante de plan 32": los grupos 10001-13418 con planes viejos
    (3.319) salen **en los dos paneles** (doble conteo). Debería ser `NOT (BETWEEN ...) AND NOT EXISTS`.
  - Base distinta del cubo: fecha de rendición/pago de la cuota, no fecha del movimiento de fondos.
- **Cómo sale un cobro de cuota en `ORIGEN_APLI_DETAL`**: los recibos no tienen `COMPROBANTES` ni
  `CUOTAS` (créditos) asociados, así que `DISTRIBUIR_INGRESO` devuelve una sola línea "SIN IMPUTAR" por
  cada línea DEBE del movimiento. El grupo se calcula por `COD_MOVIMIENTO` → `MOVIMIENTOS_FONDOS
  (COD_TALONARIO, NRO_COMPROBANTE)` → `CUOTAS_PERIODICAS` (índice `FK_CUOTAS_PERIODICAS3` sobre esos dos
  campos).
- **Ingresos de octubre que no son cobros de cuotas**:
  - "Transferencia de fondos" (MAIPU 43,7 M y PARQUE 10,9 M): el SP excluye `'Transferencia'` pero no
    `'Transferencia de fondos'`, así que el cubo (y el Delphi) las cuenta como ingreso. Van a "Otros".
  - **"Recaudo Credicoop CBU"** (3 movimientos, 9,8 M, débitos automáticos): sin cliente, sin
    comprobantes y sin cuotas vinculadas (`CUOTAS_PERIODICAS.COD_MOVIMIENTO_FONDO` vacío). Si son cuotas,
    con el vínculo actual quedan sin grupo. **Pregunta abierta.**
  - Los 14 tipos "Recibo Cobranza ..." están 100% vinculados a cuotas.
- **Truncamiento**: `ORIGEN_APLI_DETAL.TIPO_COMPROBANTE` es VARCHAR(40) y recibe `T.DESCRIPCION`;
  "Recibo Cobranza Parque Digital (Electronicos)" (45) es un tipo de cobro habitual: el SP falla en
  casi cualquier período. `JKMT_DONDE_SE_USA` (DESARROLLO): sin consumidores JK3. Delphi: solo el cubo
  `uCuboOrigenAplicacionDetalles`. Ampliar la salida a VARCHAR(100) en la base de OMSA es de bajo riesgo
  (solo se ensancha).
- **Visor**: es la grilla agrupada del #75682 (solo agrupa por dimensiones en "Fila", en orden de
  `COD_DIMENSION_CUBO`; los importes son dimensiones Fila con CAMPO = indicador). `GEN_PANELES` de
  omsa-test en 5014 = MAX(COD_PANEL): sin desfase. El fix de la primera ejecución del visor
  (`rg-cubos-paneles-indicadores-primera-ejecucion`) también le hace falta a OMSA.
- **Migraciones pendientes en la base local**: 33 scripts, ninguno toca estos objetos.

## Producción de OMSA (2026-12-15, noviembre 2026, consultas de `75684-consultas-produccion.sql` v2)

- **Regla carnet × plan sin conflictos**: A 1-10000: 3 grupos OMSA/Básico + 963 viejos; B 10001-13418:
  15 Comunidad + 3.314 viejos; C > 13418: 52 Comunidad + 21 OMSA/Básico, **0 viejos**. Sin grupos
  mixtos > 13418.
- **Cobros de cuotas con recibo en fondos**: 56,0 M (11 tipos "Recibo Cobranza ...", 100% vinculados;
  Maipu Digital (Electronicos) tiene 25.000 sin cuota).
- **CBU resuelto (verificado en omsa-test)**: los "Recibos Credicoop CBU" (tipo 91, serie C-0005, uno
  por cuota) debitan la cuenta puente "COBRANZA CBU (DEBITOS AUTOMATICOS)", con `ES_FONDOS = 0`: **el
  cubo no los ve**. El "Recaudo Credicoop CBU" (tipo 92, C-0006) pasa el total de la puente a la cuenta
  de fondos "RECAUDO CREDICOOP CBU", sin vínculo a cuotas. Recaudo → recibos: por
  `MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_FONDO_REF` cuando está cargado; si no, son los recibos sin REF del
  mismo día (oct.: 4494 = 235 recibos con REF + 1 sin REF; 5249 = 88 con REF; 5570 = 144 sin REF del
  31/10, 3.205.400 exacto). Producción nov.: recaudo 6.346.900 (C-0006-5 y -6) y ~280 recibos C-0005
  vinculados a cuotas por `CUOTAS_PERIODICAS.COD_MOVIMIENTO_FONDO`.
- **Tarjeta de crédito**: "Recibo Cobranza Tarjetas de Credito" (155 movimientos, 3.646.100, vinculados)
  y "Recaudo Cobranza Tarjeta de Credito" (1 movimiento, 3.646.100, sin vínculo) **suman DEBE en cuentas
  de fondos los dos**: en el cubo ese ingreso aparece dos veces (cupones y banco).
- **"Transferencia de fondos"**: 165,3 M en noviembre (Tesorería, Maipu, Parque) contados como ingreso.
- **Total de cuotas cobradas en nov.**: 56,0 M en recibos de fondos + 6,3 M de CBU = 62,4 M (cuotas por
  fecha de pago con recibo: 62,5 M; sin movimiento: 97 cuotas, 23.600).
- **Panel 5014: el bug está en producción** (mismo filtro imposible). `GEN_PANELES` 5015 = MAX
  (último panel: 5015 "Comisiones Vendedores por Cobranza").
- **`ORIGEN_APLI_DETAL` falla en producción** ("string right truncation"): 5 tipos de 41 a 45
  caracteres (50, 62, 63, 64, 78). Ampliar la salida es obligatorio para el cubo.

### Conclusión (superada por "Alcance confirmado")
- El panel de totales por grupo **no conviene armarlo sobre `ORIGEN_APLI_DETAL`**: ahí la cobranza CBU
  es un recaudo sin cliente, y la de tarjeta, doble. Recomendado: un panel con su propia consulta sobre
  los **recibos de cuotas** (`MOVIMIENTOS_FONDOS` de cobro + recibos CBU tipo 91, vinculados a
  `CUOTAS_PERIODICAS` por talonario/número o por `COD_MOVIMIENTO_FONDO`), por fecha del movimiento, con
  la regla de grupo. Total general = OMSA/Básico + Comunidad, igual que el sistema viejo.
- El cubo detallado (copia del de Oasis) va aparte, con la salida ampliada del SP.
- Sin mensaje al cliente: lo que se entrega se explica en el mensaje de inicio de `jkmate-propose`.

## Alcance confirmado (2026-12-15)

Revisado contra el pedido original (msj 27192: "crear un cubo ... y dentro de ese cubo en los ingresos
necesitaría que salgan separados" OMSA/Básico y Comunidad, con el cubo Delphi adjunto). El panel de
totales aparte y el borrador de mensaje que lo ofrecía **se descartan**: se alejaban del pedido.

| Parte | Cómo |
|---|---|
| Cubo detallado | Copia del panel de Oasis (#75682, con el ajuste del visor) en la base de OMSA |
| Truncamiento | Ampliar `ORIGEN_APLI_DETAL.TIPO_COMPROBANTE` a VARCHAR(100) |
| Grupo de plan | Columna `GRUPO_PLAN` por fila: `COD_MOVIMIENTO` → recibo → `CUOTAS_PERIODICAS.COD_CONFIGURACION` (carnet) → regla final. Ingresos que no son cuotas: "Otros ingresos"; egresos: sin grupo |
| CBU | SP envoltorio nuevo (sin tocar `ORIGEN_APLI_DETAL`) que reemplaza cada fila de recaudo CBU (tipo 92) por sus recibos (tipo 91, por `COD_MOVIMIENTO_FONDO_REF` o sin REF del mismo día), para asignarles el grupo |
| Visor | Niveles Tipo Resultado > Grupo de plan > Cuenta > ... (dentro de INGRESO se ven los totales por grupo) |

**Fuera de alcance**: panel de totales aparte; bug del panel 5014 (avisar o resolver por separado);
recaudo de tarjeta duplicado y "Transferencia de fondos" contadas como ingreso (mismo comportamiento que
el cubo Delphi; quedan en "Otros ingresos").
