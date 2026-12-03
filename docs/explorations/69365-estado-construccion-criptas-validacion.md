# Validación de ticket #69365 — Campo de construcción en criptas y año

**Veredicto:** Pedido bien planteado para la parte que toca a este desarrollo (alta masiva de
mantenimientos). Queda cubierto por lo ya desarrollado, **nichos incluidos** (consulta 10 en
`tepic-or-test`, 2026-11-25), sin change nuevo. Hay una decisión interna opcional: alinear el
precio del alta masiva con el de la categoría (ver "Precio congelado").

> **Actualización 2026-11-24 (Andres Pelaez):** todo lo de costo y construcción (estado de
> construcción, fecha, marca masiva) **ya está realizado** y no es parte de este desarrollo. Lo que
> corresponde de este ticket es solo la segunda parte, el alta masiva de mantenimientos, que ya está
> desarrollada en los dos changes archivados. Por eso pierden vigencia las señales sobre el campo de
> construcción, la fecha del costo, la documentación enviada y el mensaje al cliente.

> Validación hecha a posteriori, el 2026-11-24. El alcance normalizado ya se desarrolló (changes
> archivados `2026-10-13-amo-alta-masiva-mantenimiento-criptas` y
> `2026-10-14-amo-ticket-69365-ajustes-mantenimiento-criptas`, tarea #6199). Este análisis compara el
> pedido original con lo construido para detectar huecos. No discute el desarrollo hecho.
> El historial lo pegó el desarrollador, porque el MCP de tickets no estaba autorizado. Los mensajes
> de Andres Pelaez son notas internas.

## Pedido literal
> Se solicita que a las criptas y nichos (parcelas) se les agregue un campo de estado de construcción
> para que se guarde el dato donde se sepa si esta cripta o nicho está CONSTRUIDA o SIN CONSTRUIR y que
> cuando se cambie el dato a construida que active un campo donde se le pueda poner el año en que se
> construye esa cripta o nicho y además a partir de qué fecha se inicia a cobrar el mantenimiento;
> adicional […] que se pueda hacer este cambio con una herramienta de forma masiva donde se puedan
> seleccionar las líneas […]; ya que como no se construyen todas juntas sí es necesario tener el
> registro de cada una y así mismo cuando se ponga el inicio de mantenimiento que en automático genere
> el cargo de mantenimiento de esa cripta tomando en cuenta la fecha de inicio […] para que saque la
> parte proporcional del pago […].

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Un campo de estado de construcción (CONSTRUIDA / SIN CONSTRUIR) en la parcela, más el año de construcción y la fecha de inicio del mantenimiento. Todo editable en forma masiva por selección de líneas, y que al poner el inicio se genere solo el cargo proporcional. |
| **Solución implícita** | Sí: un campo nuevo en la parcela y una herramienta masiva para editarlo. |
| **Objetivo / necesidad** | Empezar a cobrar el mantenimiento de cada cripta (y nicho) desde que se termina de construir. El primer año se cobra proporcional, sin calcularlo a mano ni cargarlo de a un contrato. Además, saber qué parcelas están construidas y desde cuándo. |
| **Contexto y motivo** | Las criptas se terminan de a tandas, no todas juntas. Hoy el alta del mantenimiento es de a un contrato y el primer cargo se calcula por fuera. |
| **Reglas o restricciones citadas** | "No se paga el año completo si no se construye el 01 de enero": el año de mantenimiento es calendario. |
| **Apertura** | No la hay de forma explícita. Igual se hizo una validación de alcance (`docs/validaciones-cliente/alta-mantenimiento-criptas-masivo.md`) y el pedido quedó normalizado (nota interna del 29/09). |

## Señales de alerta

- **Pide un campo que ya existe en otro lado.** El estado "construida" ya se guarda como
  `COSTOS_PARCELAS.OBRA_FINALIZADA`, junto con `FECHA_DESDE`. Lo carga la pantalla de costos de
  parcelas con `PROC_INS_COSTOS_PARCELAS`, que **ya es masiva**: zona, manzana y rango de letra y
  número, con fecha, costo y obra finalizada. El alta masiva desarrollada toma de ahí qué criptas
  están construidas y su "fecha de construcción". Un campo nuevo en `PARCELA` duplicaría el dato.
- **La documentación que recibió el cliente contradice lo implementado.** La validación de alcance le
  dijo que "el sistema no guarda hoy la fecha en que se terminó de construir cada cripta". Después se
  usó `COSTOS_PARCELAS` como fuente. Lo de "obra finalizada en costos de parcelas" figura solo en la
  nota interna del 29/09. Si nadie se lo explicó al cliente, puede no saber que para que una cripta
  aparezca en la pantalla nueva hay que marcarla antes como obra finalizada en Costos.
- **El dato tiene otro significado.** `COSTOS_PARCELAS.FECHA_DESDE` es la fecha desde la que rige un
  costo, no necesariamente la de fin de obra. Marcar "obra finalizada" obliga a cargar un costo
  (registro con ajuste contable posible: `COD_TALONARIO_AJUSTE`, `PROC_GET_DIF_COSTO_PARCELA`). Si al
  terminar una cripta el costo no cambia, el operador tiene que cargar un costo igual solo para
  marcarla.
- **Supone una relación 1 a 1 que puede ser 1 a N (contrato ↔ cripta).** El alta masiva detecta el
  "mantenimiento iniciado" por propuesta y categoría, no por parcela. Si un contrato tiene dos criptas
  que se terminan en fechas distintas, la segunda queda excluida con "ya tiene el mantenimiento
  iniciado". En DESARROLLO no hay contratos con más de una parcela: en Tepic no está verificado.
- **Alcance distinto del pedido: nichos.** El pedido nombra "criptas y nichos". Todo lo desarrollado
  habla de criptas. El SP no filtra por tipo de parcela (toma cualquier parcela con obra finalizada),
  pero no se verificó si los nichos tienen filas en `COSTOS_PARCELAS`.

## Verificación en el sistema

Contra DESARROLLO (`jk3-DESARROLLO`), el 2026-11-24:
- `COSTOS_PARCELAS`: `COD_COSTO_PARCELA, COD_PARCELA, FECHA_DESDE, COSTO, OBRA_FINALIZADA,
  COD_TALONARIO_AJUSTE, NRO_COMPROBANTE_AJUSTE`. 1161 filas, 581 parcelas, todas con obra
  finalizada, `FECHA_DESDE` entre 2023-11-01 y 2024-01-01, ninguna con ajuste.
- `OBRA_FINALIZADA` la leen o escriben: `PROC_GET_COSTOS_PARCELAS`, `PROC_GET_DIF_COSTO_PARCELA`,
  `PROC_GET_INVENTARIO_MANZANA`, `PROC_INS_COSTOS_PARCELAS`, `PROC_LIST_CRIPTAS_INI_MANT` y
  `PRV_GET_CRIPTA_INI_MANT`.
- `PROC_INS_COSTOS_PARCELAS` recibe `COD_ZONA_PARQUE, COD_MANZANA, LETRA_DESDE/HASTA,
  NUMERO_DESDE/HASTA, FECHA_DESDE, COSTO, OBRA_FINALIZADA`. Es masivo por rango, no por selección
  de líneas.
- `CONTRATOS_PARCELAS`: no hay contratos con más de una parcela en DESARROLLO.
- `PRV_GET_CRIPTA_INI_MANT` (v2, aplicado): la candidata es una parcela con obra finalizada y
  contrato activo, sin configuración activa de la categoría **para la propuesta**.

Sin verificar: datos de Tepic (sin acceso desde el repo), si los nichos tienen costos o qué tipo de
parcela son, contratos con varias criptas en Tepic, cómo se usa hoy la pantalla de costos en Tepic
(nombre exacto del formulario) y si el cliente ya probó el flujo completo (costos → alta masiva).
Los servers `firebird-*` no conectaron en esta sesión.

## Alternativas

| # | Alternativa | Resuelve | Riesgo | Afecta a |
|---|---|---|---|---|
| A | **Lo pedido tal cual**: campo de estado y año en `PARCELA` y una herramienta masiva para editarlo | El dato visible en la parcela | Duplica `OBRA_FINALIZADA` y la fecha de `COSTOS_PARCELAS`, que pueden divergir. El alta masiva y el inventario por manzana seguirían leyendo costos. Es trabajo nuevo sobre algo ya resuelto | Todos los que usan parcelas |
| B | **Sin desarrollo (recomendada)**: explicar el flujo ya disponible. 1) En Costos de parcelas se marca la obra finalizada por manzana y rango de ubicación, con la fecha. 2) En la pantalla nueva de mantenimiento se seleccionan las criptas y se genera el primer cargo proporcional | Todo lo pedido salvo la selección por línea al marcar construida y lo de nichos | Que la fecha del costo no represente bien la de construcción, o que haya que cargar un costo solo para marcar | Solo Tepic |
| C | **Orientada a la necesidad, si B no alcanza**: en la pantalla nueva, un paso previo para marcar como construidas las criptas seleccionadas con su fecha, sin cargar costo | El marcado por selección de líneas en el mismo lugar donde se inicia el mantenimiento | Toca cómo se registra la obra finalizada (hoy atada al costo y su ajuste contable): hay que definirlo con quien usa Costos | Tepic. Revisar `PROC_GET_INVENTARIO_MANZANA` y `PROC_GET_DIF_COSTO_PARCELA` |
| D | **Ajuste puntual, si se confirma el caso**: detectar el mantenimiento iniciado por parcela, no por propuesta, para contratos con varias criptas | Contratos con dos o más criptas terminadas en fechas distintas | Hay que ver cómo se vincula una configuración con una parcela (hoy se vincula por propuesta) | Alta masiva de criptas |

## Mensaje al cliente

**No aplica después de la actualización del 2026-11-24:** la parte de construcción ya está resuelta
y no se le pregunta nada al cliente. Se conserva el borrador original como referencia:

> Hola Mireya. Entendemos que lo que necesitan es empezar a cobrar el mantenimiento de cada cripta
> desde que se termina de construir: el primer año proporcional y sin calcularlo ni cargarlo de a un
> contrato. Además, quieren saber qué criptas están construidas y desde cuándo.
>
> Para eso no hace falta un campo nuevo, porque el sistema ya guarda si cada cripta tiene la obra
> finalizada y desde qué fecha. Eso se carga en la pantalla de **Costos de parcelas**, que ya permite
> marcarlo para varias a la vez (por manzana y rango de ubicaciones). El circuito completo queda así:
>
> 1. En **Costos de parcelas**, marcar como obra finalizada las criptas que se terminaron, con su fecha.
> 2. En la nueva pantalla de **Mantenimiento de criptas**, buscar por manzana y ubicación, seleccionar
>    las criptas y generar el mantenimiento: el sistema calcula solo el primer cargo proporcional
>    hasta diciembre.
>
> Para confirmar que con esto queda cubierto lo que pidieron, ¿nos pueden responder?
>
> 1. ¿Les sirve marcar la obra finalizada desde Costos de parcelas, o necesitan poder hacerlo
>    eligiendo cripta por cripta en la misma pantalla del mantenimiento?
> 2. Cuando se termina una cripta, ¿cambia su costo? ¿O tendrían que cargar el mismo costo solo para
>    marcarla como terminada?
> 3. ¿Los **nichos** también se manejan así (se marcan como construidos y llevan mantenimiento), o por
>    ahora es solo para criptas?
> 4. ¿Hay contratos con **más de una cripta** que se terminen en fechas distintas?

## Pendiente

Después de la actualización del 2026-11-24, las alternativas A, B y C quedan descartadas (la parte de
construcción ya está hecha) y no se manda mensaje al cliente. Queda solo lo que toca al alta masiva:

- **Desarrollador / Andres:** verificar en Tepic si hay contratos con más de una cripta. Si los hay,
  la segunda cripta queda excluida con "ya tiene el mantenimiento iniciado", y corresponde la
  alternativa D (detectar el mantenimiento iniciado por cripta) en un change nuevo.
- **Andres:** confirmar si los nichos también tienen que pasar por el alta masiva. El SP no filtra por
  tipo de parcela: si un nicho tiene la obra finalizada y contrato activo, ya aparece.
- **Arrastrado del change `2026-10-14-amo-ticket-69365-ajustes-mantenimiento-criptas`:** el
  diagnóstico en Tepic del alert "error" de la consulta general del cliente sigue sin cerrar.
- Si no aparece nada de lo anterior, el ticket queda cubierto por lo ya desarrollado.

**Respuestas de Andres (2026-11-24):**
- ¿Hay contratos con más de una cripta en Tepic? **No.** La alternativa D queda descartada.
- ¿Los nichos también tienen que pasar por el alta masiva? **Sí.**

**Nichos, qué se constató en DESARROLLO:**
- `PRV_GET_CRIPTA_INI_MANT` no filtra por tipo de parcela. Un nicho con obra finalizada en
  `COSTOS_PARCELAS` y contrato activo ya aparece y se procesa igual que una cripta.
- `PARCELA` no tiene un campo de tipo. `COD_ARTICULO` está en NULL en las 72.135 parcelas, y no hay
  tablas, vistas ni SPs con "NICHO" en el nombre. En DESARROLLO no se puede distinguir un nicho de
  una cripta a nivel parcela: es probable que se distinga por manzana o zona.
- El precio sale de la plantilla elegida para la tanda, no de la parcela. Si una misma búsqueda
  devuelve criptas y nichos con mantenimientos distintos, todos llevarían el precio de la misma
  plantilla.
- Los textos del formulario y los motivos del SP dicen "cripta" ("La cripta ya tiene el
  mantenimiento iniciado"). Es solo cosmético.

**Pendiente para nichos (Andres o el desarrollador, en Tepic):**
1. ¿Los nichos se marcan como obra finalizada en Costos de parcelas? Si no, no aparecen.
2. ¿Los nichos están en manzanas o zonas separadas de las criptas? Si es así, se buscan aparte y se
   elige su plantilla.
3. ¿Hay una plantilla de mantenimiento **anual** para nichos, con precio en su lista? El alta masiva
   solo acepta plantillas anuales.

**Exploración del 2026-11-25 (pedido del desarrollador):**

Confirmado por el código (versión DESARROLLO de los SP):
- La regla de candidata (`PRV_GET_CRIPTA_INI_MANT` v2) no menciona el tipo de parcela. Pide obra
  finalizada en `COSTOS_PARCELAS`, contrato activo con propuesta y que no haya una configuración
  activa de la categoría.
- El combo de plantillas (`PROC_GET_PLANTILLAS_CAT_CUO_MAN`) trae todas las plantillas cuya categoría
  tiene `CON_COTITULARES = 0`, y el formulario las filtra a anuales. Una plantilla anual de nichos
  aparecería sin cambios.
- `MANZANA` tampoco tiene un campo de tipo (`COD_MANZANA, COD_ESTADO_MANZANA, NOMBRE, …,
  COD_ZONA_PARQUE`). Si Tepic distingue nichos de criptas, lo hace por el nombre de la manzana
  (jardín) o por la zona, no por un campo.

No se pudo verificar: DESARROLLO no tiene datos de Tepic. Solo hay dos manzanas con obra finalizada
("MANZANA 7" y "CB1") y sus plantillas de mantenimiento son de otros clientes (Minga Guazú, Parque
Futuro). `firebird-clientes`, con la copia `tepic-or-test` usada en el #75347, no conectó en la
sesión. La búsqueda en los manuales de `conocimiento-jkmate-mcp` falló por un error del server.

Consultas para correr en `tepic-or-test` (solo lectura):

```sql
-- 1 y 2. Parcelas con obra finalizada por zona y manzana (los nombres muestran si hay jardines de nichos)
SELECT M.COD_ZONA_PARQUE, M.COD_MANZANA, M.NOMBRE, COUNT(*) AS PARCELAS,
       SUM(IIF(EXISTS (SELECT 1 FROM COSTOS_PARCELAS CP
                       WHERE CP.COD_PARCELA = PA.COD_PARCELA AND CP.OBRA_FINALIZADA = 1), 1, 0)) AS CON_OBRA_FIN
FROM PARCELA PA
INNER JOIN MANZANA M ON M.COD_MANZANA = PA.COD_MANZANA
GROUP BY 1, 2, 3
ORDER BY 1, 3;

-- 3. Plantillas anuales que ofrece el combo (buscar una de nichos)
SELECT P.COD_PLANTILLA_CUOTA_PERIODICA, P.NOMBRE, C.CATEGORIA, P.COD_LISTA_PRECIO_ARTICULO
FROM PLANTILLAS_CUOTAS_PERIODICAS P
INNER JOIN CAT_CUOTAS_PERIODICAS C ON C.COD_CAT_CUOTA_PERIODICA = P.COD_CAT_CUOTA_PERIODICA
WHERE C.CON_COTITULARES = 0 AND P.PERIODO_CUOTA = 1 AND P.TIEMPO_PERIODO_CUOTA = 'Año'
ORDER BY P.NOMBRE;
```

También hay que confirmar que en Tepic `PRV_GET_CRIPTA_INI_MANT` y `PROC_GET_PLANTILLAS_CAT_CUO_MAN`
coinciden con DESARROLLO.

**Resultados en `tepic-or-test` (corridos por el desarrollador el 2026-11-25, capturas):**
- Consulta 1, vista parcial (hasta "MODULO 14"): todo es zona 2. Casi todos los jardines tienen el
  100 % de sus parcelas con obra finalizada (ALAMO 1010/1010, CANAA 1141/1141, JERUSALEN
  1632/1632…). Las excepciones son ETERNIDAD (288 de 1349, el jardín nuevo), GALILEA (0 de 1354) y
  JAZMIN (678 de 681). Además hay jardines "MODULO 1", "MODULO 13", "MODULO 14" con 36 a 40
  parcelas, todas con obra finalizada: **probablemente sean los nichos** (sin confirmar).
- Consulta 2: hay **tres plantillas anuales**: "Cuota Fija" (1191692), "Fideicomiso" (1191694) y
  "Mantenimiento" (1191691), las tres con la lista de precios 3. **No hay una plantilla de
  mantenimiento propia de nichos.**

Lectura:
- Si los MODULO son nichos, ya están marcados con obra finalizada y aparecen en la búsqueda.
- Con una sola plantilla "Mantenimiento", nichos y criptas reciben el **mismo precio anual**: la suma
  de los artículos de esa categoría en la lista 3. Funciona solo si en Tepic el nicho paga el mismo
  mantenimiento que la cripta. Si paga otro importe, al nicho se le generaría el precio de la cripta.
- Al margen: como casi todo está marcado con obra finalizada, la búsqueda también trae criptas viejas
  de contrato activo que no tengan una configuración de "Mantenimiento". La regularización de lo
  construido en años anteriores quedó fuera de alcance: hay que tenerlo presente al usarla.

Consultas para cerrar el punto (en `tepic-or-test`):

```sql
-- 4. Artículos de la categoría "Mantenimiento" y su precio en la lista de la plantilla
SELECT S.COD_SERVICIO, A.DESCRIPCION, S.FECHA_DESDE, S.FECHA_HASTA,
       (SELECT MAX(D.PRECIO_VENTA) FROM DET_LISTAS_PRECIOS_ARTICULOS D
        WHERE D.COD_LISTA_PRECIO_ARTICULO = P.COD_LISTA_PRECIO_ARTICULO
          AND D.COD_ARTICULO = S.COD_SERVICIO) AS PRECIO_LISTA
FROM PLANTILLAS_CUOTAS_PERIODICAS P
INNER JOIN CAT_CUOTAS_SERVICIOS S ON S.COD_CAT_CUOTA_PERIODICA = P.COD_CAT_CUOTA_PERIODICA
LEFT JOIN ARTICULOS A ON A.COD_ARTICULO = S.COD_SERVICIO
WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = 1191691;

-- 5. Mantenimientos activos por jardín: cuántos hay y qué importe anual vigente tienen
SELECT M.NOMBRE AS JARDIN, COUNT(DISTINCT CFG.COD_CONFIGURACION) AS CONFIGS,
       MIN(FI.IMPORTE) AS IMP_ANUAL_MIN, MAX(FI.IMPORTE) AS IMP_ANUAL_MAX
FROM CONFIG_CUOTAS_PERIODICAS CFG
INNER JOIN CONTRATOS CT ON CT.COD_PROPUESTA = CFG.COD_PROPUESTA
INNER JOIN CONTRATOS_PARCELAS CTP ON CTP.COD_CONTRATO_PARCELA = CT.COD_CONTRATO
INNER JOIN PARCELA PA ON PA.COD_PARCELA = CTP.COD_PARCELA
INNER JOIN MANZANA M ON M.COD_MANZANA = PA.COD_MANZANA
LEFT JOIN CONFIG_CUOTAS_PER_FECHAIMPORTE FI
       ON FI.COD_CONFIGURACION = CFG.COD_CONFIGURACION
      AND FI.FECHA_DESDE = (SELECT MAX(F2.FECHA_DESDE) FROM CONFIG_CUOTAS_PER_FECHAIMPORTE F2
                            WHERE F2.COD_CONFIGURACION = CFG.COD_CONFIGURACION)
WHERE CFG.FECHA_BAJA IS NULL
  AND CFG.COD_CAT_CUOTA_PERIODICA = (SELECT P.COD_CAT_CUOTA_PERIODICA FROM PLANTILLAS_CUOTAS_PERIODICAS P
                                     WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = 1191691)
GROUP BY M.NOMBRE
ORDER BY M.NOMBRE;
```

- Si la 4 trae un solo artículo y la 5 muestra el mismo importe en los MODULO que en los jardines de
  criptas, los nichos funcionan sin desarrollo.
- Si la 4 trae artículos separados para cripta y nicho, el precio sumaría los dos, y para los dos
  tipos estaría mal: requiere un change.
- Si la 5 muestra importes distintos en los MODULO, el nicho necesita su propio precio: requiere un
  change (una plantilla o categoría de nichos, o el precio por tipo de parcela).

**Resultados de la 4 y la 5 (capturas del desarrollador, 2026-11-25):**
- 4: la categoría "Mantenimiento" tiene **un solo artículo**, `SERVADD-0030` "CARGO DE MANTENIMIENTO
  1…", vigente desde el 01/01/2000, con precio de lista **1575**. No hay un artículo aparte para
  nichos.
- 5 (vista parcial, hasta "MODULO 15"): en los jardines de criptas el importe anual vigente es 1575
  (ALCATRAZ y CAOBA 1562, JORDAN entre 262 y 1575). **En los MODULO 1, 13, 14 y 15 (24, 33, 27 y 28
  mantenimientos activos) y en LA FE (236), el importe sale en NULL**: esas configuraciones no tienen
  filas en `CONFIG_CUOTAS_PER_FECHAIMPORTE`.

Lectura:
- Los nichos (si son los MODULO) **ya tienen mantenimiento** en la mayoría de sus parcelas, cargado
  de otra forma que las criptas. Lo más probable es `USAR_PRECIOS_CATEGORIA = 1` o el importe en
  `CONFIG_CUOTAS_PERIODICAS.IMPORTE`, porque no tienen historial de importes. Con estos datos no se
  ve cuánto pagan.
- La pantalla masiva grabaría a un nicho nuevo con `USAR_PRECIOS_CATEGORIA = 0`, un historial de
  importes y 1575. Si eso coincide con lo que paga hoy un nicho, no hay problema. Si no, queda
  distinto de los nichos que ya existen.

```sql
-- 6. Cómo pagan hoy los mantenimientos sin historial de importes (nichos y LA FE) frente a un jardín de criptas
SELECT M.NOMBRE AS JARDIN, CFG.USAR_PRECIOS_CATEGORIA,
       EXTRACT(YEAR FROM CU.FECHA_CUOTA) AS ANIO,
       COUNT(DISTINCT CFG.COD_CONFIGURACION) AS CONFIGS,
       MIN(CFG.IMPORTE) AS IMP_CFG_MIN, MAX(CFG.IMPORTE) AS IMP_CFG_MAX,
       MIN(CU.MONTO) AS CUOTA_MIN, MAX(CU.MONTO) AS CUOTA_MAX
FROM CONFIG_CUOTAS_PERIODICAS CFG
INNER JOIN CONTRATOS CT ON CT.COD_PROPUESTA = CFG.COD_PROPUESTA
INNER JOIN CONTRATOS_PARCELAS CTP ON CTP.COD_CONTRATO_PARCELA = CT.COD_CONTRATO
INNER JOIN PARCELA PA ON PA.COD_PARCELA = CTP.COD_PARCELA
INNER JOIN MANZANA M ON M.COD_MANZANA = PA.COD_MANZANA
LEFT JOIN CUOTAS_PERIODICAS CU
       ON CU.COD_CONFIGURACION = CFG.COD_CONFIGURACION
      AND CU.FECHA_CUOTA >= '2025-01-01'
      AND COALESCE(CU.ANULADO, 0) = 0
WHERE CFG.FECHA_BAJA IS NULL
  AND CFG.COD_CAT_CUOTA_PERIODICA = (SELECT P.COD_CAT_CUOTA_PERIODICA FROM PLANTILLAS_CUOTAS_PERIODICAS P
                                     WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = 1191691)
  AND (M.NOMBRE STARTING WITH 'MODULO' OR M.NOMBRE IN ('LA FE', 'ALAMO'))
GROUP BY 1, 2, 3
ORDER BY 1, 3;

-- 7. Importe del artículo en la categoría (el que se usa con USAR_PRECIOS_CATEGORIA = 1)
SELECT S.COD_SERVICIO, S.IMPORTE, S.FECHA_DESDE, S.FECHA_HASTA
FROM PLANTILLAS_CUOTAS_PERIODICAS P
INNER JOIN CAT_CUOTAS_SERVICIOS S ON S.COD_CAT_CUOTA_PERIODICA = P.COD_CAT_CUOTA_PERIODICA
WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = 1191691;
```

Para confirmar con Andres o el desarrollador: ¿los "MODULO n" son los nichos, y qué es LA FE?

**Resultados de la 6 y la 7 (capturas del desarrollador, 2026-11-25):**
- 6: ALAMO (criptas), LA FE y MODULO 1, 13 y 14 tienen todos `USAR_PRECIOS_CATEGORIA = 1`. El
  importe de la configuración va de 1035 a 1575 en los tres casos, y la cuota máxima por año es
  1575 en los tres (2025 a 2032). Las cuotas mínimas varían: son primeros cargos proporcionales o
  importes viejos. **Un nicho (MODULO) paga lo mismo que una cripta.**
- 7: el importe del artículo en la categoría (`CAT_CUOTAS_SERVICIOS.IMPORTE`) es **1575**, igual que
  el precio de lista.

**Conclusión sobre nichos:** funcionan con la pantalla masiva **sin desarrollo**:
- ya están marcados con obra finalizada, así que aparecen en la búsqueda;
- usan la misma plantilla y el mismo artículo, y el precio (1575) coincide con lo que pagan hoy los
  nichos existentes.

Lo único opcional es cambiar los textos "cripta" por "cripta o nicho". Falta solo confirmar que los
"MODULO n" son los nichos.

**Observación aparte, no exclusiva de nichos, viene del diseño del primer change:** las altas
masivas se graban con `USAR_PRECIOS_CATEGORIA = 0` y un historial de importes, y las existentes
(criptas y nichos) usan `= 1`, el precio de la categoría. Hoy los dos dan 1575. Si Tepic sube el
mantenimiento cambiando solo el importe de la categoría, las altas masivas no lo toman: hay que
cargarles el importe nuevo en su historial o en la lista de precios. Conviene que quien actualiza
precios en Tepic lo sepa.

**Precio congelado, revisión del 2026-11-25:**
- Así figura en el design.md archivado ("Precio congelado en la configuración", en Risks): se
  documentó como riesgo aceptado y la actualización quedó fuera del change.
- En DESARROLLO, lo único que actualiza importes de forma masiva, `ACTUALIZAR_IMPORTE_CUOTA_PER`,
  tiene todos sus `UPDATE` e `INSERT` comentados. No hay un proceso vigente que cargue importes
  nuevos en el historial.
- No se sabe cómo sube Tepic el mantenimiento. Lo que muestran los datos: las configuraciones
  existentes cobran el importe de la categoría (`USAR_PRECIOS_CATEGORIA = 1`).
- Alternativa interna, para decidir antes de hablar con el cliente: que el alta masiva grabe
  `USAR_PRECIOS_CATEGORIA = 1`, como el resto, y corregir las ya generadas. Hoy el importe no
  cambiaría, porque la categoría y la lista dan 1575, y los aumentos se aplicarían igual que a las
  demás. Requiere un change chico.

```sql
-- 8. ¿Los MODULO son nichos? Tipo de contrato y disposición de las parcelas, comparados con un jardín de criptas
SELECT M.NOMBRE AS JARDIN, TC.NOMBRE AS TIPO_CONTRATO, TC.CATEGORIA, COUNT(*) AS CONTRATOS,
       MIN(PA.NIVELES) AS NIV_MIN, MAX(PA.NIVELES) AS NIV_MAX,
       MAX(PA.NRO_FILA) AS FILAS, MAX(PA.NRO_COLUMNA) AS COLUMNAS,
       MIN(PA.ANCHO) AS ANCHO, MIN(PA.ALTO) AS ALTO
FROM PARCELA PA
INNER JOIN MANZANA M ON M.COD_MANZANA = PA.COD_MANZANA
INNER JOIN CONTRATOS_PARCELAS CTP ON CTP.COD_PARCELA = PA.COD_PARCELA
INNER JOIN CONTRATOS C ON C.COD_CONTRATO = CTP.COD_CONTRATO_PARCELA
LEFT JOIN TIPOS_CONTRATOS TC ON TC.COD_TIPO_CONTRATO = C.COD_TIPO_CONTRATO
WHERE M.NOMBRE STARTING WITH 'MODULO' OR M.NOMBRE IN ('ALAMO', 'LA FE')
GROUP BY 1, 2, 3
ORDER BY 1, 2;

-- (Resultados de la 8 y la 9 más abajo)
-- 9. Cuántos mantenimientos activos generó el alta masiva (precio congelado)
SELECT COUNT(*) AS CONFIGS_PRECIO_PROPIO
FROM CONFIG_CUOTAS_PERIODICAS CFG
WHERE CFG.FECHA_BAJA IS NULL
  AND CFG.USAR_PRECIOS_CATEGORIA = 0
  AND CFG.COD_CAT_CUOTA_PERIODICA = (SELECT P.COD_CAT_CUOTA_PERIODICA FROM PLANTILLAS_CUOTAS_PERIODICAS P
                                     WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = 1191691);
```

**Resultados de la 8 y la 9 (capturas del desarrollador, 2026-11-25):**
- 8: el tipo de contrato **no sirve para distinguir**. Casi todo es "TERRENOS Y NICHOS", incluso
  ALAMO. Solo algunos contratos sueltos de MODULO II, III y IX dicen "NICHOS". Lo que sí distingue es
  la parcela:
  - ALAMO y LA FE: 4 niveles, 233 × 98. Son **criptas**, LA FE incluida.
  - MODULO 1 a 19 (números arábigos): 1 nivel, 101 × 81. **Tipo sin confirmar**: más chicas que una
    cripta de 4 niveles, pero no tienen el tamaño de un nicho.
  - MODULO I, II, III, IV, V, IX… (números romanos): 1 o 2 niveles, 30 × 30, con algunos contratos
    "NICHOS". **Son, con mucha probabilidad, los nichos.**
  - Filas y columnas vienen en NULL.
- 9: el alta masiva generó **2** mantenimientos activos con precio propio en `tepic-or-test`.
  Alinearlos al precio de la categoría implica corregir solo 2 configuraciones.

Corrección de lo concluido antes: los resultados de las consultas 1, 5 y 6 mostraban los MODULO de
números arábigos, no los romanos. **Para los nichos de 30 × 30 todavía no se verificó si tienen obra
finalizada ni cuánto pagan de mantenimiento.**

```sql
-- 10. Por tipo de parcela (niveles y medidas): obra finalizada, mantenimientos activos y cuota 2026
SELECT PA.NIVELES, PA.ANCHO, PA.ALTO,
       MIN(M.NOMBRE) AS JARDIN_DESDE, MAX(M.NOMBRE) AS JARDIN_HASTA,
       COUNT(DISTINCT PA.COD_PARCELA) AS PARCELAS,
       COUNT(DISTINCT IIF(EXISTS (SELECT 1 FROM COSTOS_PARCELAS CP
                                  WHERE CP.COD_PARCELA = PA.COD_PARCELA AND CP.OBRA_FINALIZADA = 1),
                          PA.COD_PARCELA, NULL)) AS CON_OBRA_FIN,
       COUNT(DISTINCT CFG.COD_CONFIGURACION) AS MANT_ACTIVOS,
       MIN(CU.MONTO) AS CUOTA_2026_MIN, MAX(CU.MONTO) AS CUOTA_2026_MAX
FROM PARCELA PA
INNER JOIN MANZANA M ON M.COD_MANZANA = PA.COD_MANZANA
LEFT JOIN CONTRATOS_PARCELAS CTP ON CTP.COD_PARCELA = PA.COD_PARCELA
LEFT JOIN CONTRATOS C ON C.COD_CONTRATO = CTP.COD_CONTRATO_PARCELA
LEFT JOIN CONFIG_CUOTAS_PERIODICAS CFG
       ON CFG.COD_PROPUESTA = C.COD_PROPUESTA
      AND CFG.FECHA_BAJA IS NULL
      AND CFG.COD_CAT_CUOTA_PERIODICA = (SELECT P.COD_CAT_CUOTA_PERIODICA FROM PLANTILLAS_CUOTAS_PERIODICAS P
                                         WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = 1191691)
LEFT JOIN CUOTAS_PERIODICAS CU
       ON CU.COD_CONFIGURACION = CFG.COD_CONFIGURACION
      AND CU.FECHA_CUOTA BETWEEN '2026-01-01' AND '2026-12-31'
      AND COALESCE(CU.ANULADO, 0) = 0
WHERE M.NOMBRE STARTING WITH 'MODULO' OR M.NOMBRE IN ('ALAMO', 'LA FE')
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;
```

**Resultado de la 10 (captura del desarrollador, 2026-11-25):**

| Niveles | Medidas | Jardines | Parcelas | Obra finalizada | Mant. activos | Cuota 2026 mín / máx |
|---|---|---|---|---|---|---|
| 1 | 30 × 30 | MODULO I a XXI | 1518 | 1518 | 1375 | 25 / 1575 |
| 1 | 101 × 81 | MODULO 1 a 6 | 452 | 452 | 228 | 25 / 1575 |
| 2 | 30 × 30 | MODULO III a XVIII | 197 | 197 | 186 | 400 / 1575 |
| 2 | 233 × 98 | ALAMO | 1 | 1 | 0 | — |
| 4 | 60 × 30 | MODULO XI | 7 | 7 | 6 | 1575 / 1575 |
| 4 | 233 × 98 | ALAMO a LA FE | 1290 | 1290 | 1223 | 2 / 1575 |

**Conclusión sobre nichos (definitiva):**
- Los nichos (30 × 30, MODULO de números romanos) tienen **todas** las parcelas con obra finalizada:
  aparecen en la búsqueda.
- La mayoría ya tiene mantenimiento activo, de la misma categoría que las criptas, y la cuota anual
  máxima de 2026 es **1575**, igual que en todos los tipos de parcela. Las mínimas son primeros
  cargos proporcionales o pagos parciales.
- Un solo precio para todos los tipos: la plantilla "Mantenimiento" sirve igual para nichos.
  **Funcionan sin desarrollo.** Lo único opcional son los textos "cripta".

Si las tres dan "sí", los nichos ya funcionan sin desarrollo. Lo único opcional serían los textos
("criptas" → "criptas y nichos"). Si los nichos comparten manzana con criptas y llevan otro precio,
hace falta un filtro por tipo, y antes hay que averiguar dónde se guarda ese tipo en Tepic: eso va a
`jkmate-explore`.

Sigue abierto, fuera de esta validación, el diagnóstico del alert "error" de la consulta general.
