# Design

## Context

Ver proposal.md (Why). Lo que condiciona el enfoque:

- El comprobante llega a su asiento por `ASIENTOS_MODULOS` (`COD_TALONARIO`, `NRO_COMPROBANTE` -> `COD_ASIENTO_CONTABLE`) y
  el movimiento por `MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE`. Las dos rutas tienen índice. La cuenta tiene 730.666 líneas en
  2026 y las consultas agrupadas por esas rutas respondieron sin problemas.
- `DET_ASIENTOS.COD_CLIENTE` viene vacío en 575.772 de esas líneas: no sirve para identificar al tercero.
- `COMPROBANTES.NRO_DOCUMENTO` está vacío en 4.465 líneas de 2026 cuyo asiento coincide con el cliente.
- `NRO_DOCUMENTO_CALC` puede traer espacios al final (`'32400463       '`).

## Goals / Non-Goals

**Goals:**
- Que cada caso se pueda decidir mirando una sola fila, y rastrear hasta el comprobante.

**Non-Goals:**
- Proponer el documento correcto. El Excel muestra a nombre de quién está cada número, pero no sugiere una respuesta.
- Explicar por qué el asiento tomó otro documento. Si aparece un patrón claro, se anota en el documento de análisis.

## Decisions

1. **Tres cruces, no dos.** Con `TRIM` en todos los documentos:
   - A: `COMPROBANTES.NRO_DOCUMENTO` y `CLIENTES.NRO_DOCUMENTO` contra el asiento del comprobante.
   - B: `CLIENTES.NRO_DOCUMENTO` de `MOVIMIENTOS_FONDOS.COD_CLIENTE` contra el asiento del movimiento.
   - C: asiento del recibo contra asiento de la factura de cada cuota que pagó (`CUOTAS_PERIODICAS` y `CUOTAS`, por
     `COD_MOVIMIENTO_FONDO` y `COD_TALONARIO_FACTURACION` / `NRO_COMPROBANTE_FACTURACION`).

   C hace falta: en el recibo X-0010-00199304 el cliente del movimiento y el asiento coinciden (21787823), y la
   diferencia solo aparece contra la factura P-0022-00000630, que está en 663405. B también: los recibos de 32400463 son de
   un crédito sin factura y C no los ve.
2. **Un documento vacío en el comprobante no es una diferencia.** Se compara con el del cliente. Un documento vacío en el
   asiento sí lo es, y va como tipo aparte ("Asiento sin documento"), porque no entra en ninguno de los dos que pide la tarea.
   En 2026 son 35 líneas de la cuenta en total.
3. **Un caso es una combinación de documentos**: asiento, comprobante, cliente y, si sale del cruce C, asiento de la otra
   punta. Agrupa todos sus comprobantes y recibos, que van uno por uno en la hoja Detalle. Una línea de asiento que sale en
   más de un cruce se cuenta una sola vez, en el caso que tenga más documentos informados.
   - Alternativa: una fila por comprobante. Se descarta: Sandra tendría que repetir la misma respuesta varias veces.
4. **Clasificación**, con la primera regla que se cumple:

   | Tipo | Subtipo | Regla |
   |---|---|---|
   | Asiento sin documento | - | `NRO_DOCUMENTO_CALC` vacío |
   | Mismo tercero, número escrito distinto | Dígito de verificación o formato | Iguales al sacar lo que no es dígito, o uno es el otro con un dígito más al final (900511771 / 9005117718) |
   | Mismo tercero, número escrito distinto | Error de tipeo | Mismo nombre y un dígito cambiado, o dos vecinos invertidos (43268331 / 43286331) |
   | Mismo tercero, número escrito distinto | Mismo nombre, otro número | Mismo nombre, y el otro número no figura en `CLIENTES` a nombre de otra persona |
   | Terceros distintos | - | El resto |

   El nombre solo no alcanza: 3354596 figura en asientos de ACOSTA BERNAL CAROLINA y también de ACOSTA BETANCUR JOSE GABRIEL.
   Por eso la última regla de "mismo tercero" mira de quién es el número en `CLIENTES`. Los nombres se comparan sin acentos,
   en mayúsculas y sin espacios repetidos.
5. **Sin filtro de fecha en los asientos.** Los de 2025 llegan al balance por la apertura. Dos columnas permiten priorizar:
   la fecha del último comprobante y el saldo actual de la 13050501 en cada documento (ejercicio 20). Si la factura y el
   cobro están los dos en el mismo número equivocado (1035414104: 208.800 y -208.800), el saldo es 0 y el caso no afecta la
   conciliación, pero igual se informa.
6. **Importes separados en débitos y créditos.** El neto esconde casos como el anterior. El Resumen trae cantidad, débitos,
   créditos y neto por tipo.
7. **Consultas por MCP y Excel con Python (`openpyxl`, ya instalado).** Son cientos de filas. El resultado de cada consulta
   se guarda como JSON en el scratchpad y el script arma las tres hojas. Los documentos se escriben como texto.
   - Alternativa: un SP o una tabla temporal en plenitud-prod. Se descarta: no hace falta escribir en producción.

## Risks / Trade-offs

- [La base cambia durante la extracción] -> Correr las consultas seguidas, anotar fecha y hora en el Resumen y no mezclar
  resultados de días distintos.
- [Una consulta supera el límite de tiempo, como pasó en la exploración] -> Partirla por trimestre de `ASIENTOS.FECHA`.
- [El cruce C multiplica filas: un recibo paga varias cuotas] -> El importe del cobro sale de la línea del asiento, una vez
  por recibo; el de la factura, de las cuotas que pagó ese recibo.
- [Pagar por otra persona puede ser válido] -> El tipo se llama "Terceros distintos", no "error". Lo define Sandra.
- [Reversiones: el recibo y su reverso dan dos líneas que se compensan] -> Se informan y se marcan en Detalle.
- [Datos personales en el Excel] -> No se commitea. El desarrollador lo adjunta al ticket.
