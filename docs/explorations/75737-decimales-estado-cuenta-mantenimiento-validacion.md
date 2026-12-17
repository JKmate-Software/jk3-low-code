# Validación de ticket #75737 — ERROR: NO MUESTRA DECIMALES EN LOS ESTADOS DE CUENTA DE MANTENIMIENTO

**Veredicto:** Pedido bien planteado

Cliente: Desarrollo Urbano de Tepic (contacto Mireya, cargado por Alondra Gonzalez). Proceso: Estado Crédito.
Caso: ROMERO CHAVEZ GEORGINA EDITH, contrato/configuración 25551 (Mant. OLIVOS-H-32).

## Pedido literal
> "En el estado de cuenta de mantenimiento no se visualizan los decimales, sin embargo cuando te vas al
> formulario de imputación y facturación ahí si salen y muestra lo correcto. Entonces se necesita que el
> estado de cuenta refleje esos decimales."

Capturas (`workspace/75737/`): Imputación y Facturación muestra la cuota 18 pago 15 con TOTAL 108.16; el
PDF `ReporteConfigCuotasPeriodicas` (PCOD_CONFIGURACION=25551) muestra la misma cuota con Monto 108 y
Total 108, y los pagos parciales como 49 y 60.

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | Que el estado de cuenta de mantenimiento muestre los decimales. |
| Solución implícita | No: reporta un problema (el PDF redondea) y pide el resultado, no un mecanismo. |
| Objetivo / necesidad | Entregar al cliente final un estado de cuenta con los mismos importes que cobra el sistema (los que ve en Imputación y Facturación). |
| Contexto y motivo | Visto con un cliente puntual, pero afecta a todos: el formato del reporte es fijo. En Tepic (México) las cuotas de mantenimiento tienen centavos. |
| Reglas citadas | Ninguna. Toma Imputación y Facturación como referencia de lo correcto. |
| Apertura | No. |

## Señales de alerta
- **La solución cambia el comportamiento para todos**: el reporte `ReporteConfigCuotasPeriodicas`
  (COD 1008416) existe igual en DESARROLLO y se instala en otras bases. Si se cambia en DESARROLLO, el
  formato nuevo llega a los demás clientes. Se resuelve cuidando el separador (ver abajo), no hace falta
  confirmarlo con el cliente.
- **Reporta un error que puede ser otra interpretación**: descartada. Es un redondeo de formato, no un
  dato distinto. El SP devuelve 108.16 y el reporte lo imprime con 0 decimales.

## Verificación en el sistema
- Reporte `ReporteConfigCuotasPeriodicas` (COD_REPORTE_WEB 1008416, "Reporte estado de mantenimiento"),
  datasource `PROC_GET_CUOTAS_PERIODICAS` (columnas en `System.String`).
- En DESARROLLO, los textos de importes tienen `StiNumberFormatService` con `DecimalDigits: 0` y
  `DecimalSeparator: ","`:
  - Filas: `Text5` MONTO, `Text41` TOTAL, `Text50` DESCUENTO.
  - Totales: `Text70` Sum(TOTAL), `Text34` Sum(TOTAL_CANCELADO), `Text40` Sum(TOTAL_PEND),
    `Text43` Sum(TOTAL_PEND_FECHA).
  - `Text42` PUNITORIO no tiene formato: muestra el valor tal cual viene.
- En tepic-test (servidor 192.168.70.19, el de las capturas), las 8 versiones del reporte (todas del
  2026-02-24) también tienen `"DecimalDigits": 0` y ninguna `"DecimalDigits": 2`. La causa es la misma.
- **Ojo con el separador:** `State` solo personaliza `DecimalDigits, DecimalSeparator`. El separador de
  miles sale de la cultura (por eso se ve "1,240"). Si solo se pasa a 2 decimales, se imprimiría
  "1,240,00" o "108,16", que en México se lee mal. Hay que usar `DecimalSeparator: "."` para Tepic, o
  quitar `DecimalSeparator` del `State` para que lo tome de la cultura.
- Los totales del pie también se redondean: con decimales, "Total Abonado/Pendiente" pueden cambiar en
  centavos respecto de lo que muestra hoy.
- Sin verificar: qué otras bases tienen este reporte con este mismo formato y si alguna usa importes
  sin centavos a propósito. Se decide al proponer si el cambio va solo en Tepic o también en DESARROLLO.

## Alternativas

| Alternativa | Resuelve | Riesgo | Afecta a |
|---|---|---|---|
| **Lo pedido tal cual: 2 decimales en importes y totales del reporte, con el separador de la cultura (recomendada)** | Importes iguales a Imputación y Facturación | Bajo: es solo formato. Revisar que no se corten las columnas (font 6, ancho) y que punitorio quede igual que el resto | Todo cliente que use el reporte. Con el separador de la cultura, cada base lo ve con su formato local |
| Sin desarrollo | Nada: no hay parámetro ni opción para cambiar el formato | — | — |
| Ajuste solo en la base de Tepic (formato fijo con "." decimal) | El caso del cliente | Diverge de DESARROLLO: una próxima instalación del reporte lo pisa | Solo Tepic |

## Mensaje al cliente
No aplica (pedido bien planteado). Si hace falta un aviso de inicio, que lo maneje `jkmate-propose`.

## Decisión de exploración (2026-12-17, desarrollador)
Se descartan las alternativas de arriba y se sigue la propuesta del desarrollador: un SP nuevo
`PROC_GET_CUOTAS_PERIODICAS_FMT` con el patrón de los `_FMT` de DESARROLLO (`PROC_LIST_DIARIO_FMT`,
`LIST_LIBRO_IVA_ARG_FMT`, `LIST_LIBRO_IVA_COMPRA_ARG_FMT`).

1. **SP envoltorio**: llama a `PROC_GET_CUOTAS_PERIODICAS(:PCOD_CONFIGURACION)`, que no se modifica.
   Devuelve todas sus columnas, más una `_FMT` por importe (MONTO, PUNITORIO, PUNITORIO_CALCULADO,
   DESCUENTO, TOTAL, TOTAL_PEND, TOTAL_PEND_FECHA, TOTAL_CANCELADO), formateada con
   `FORMATO_IMPORTES_CON_SEP`.
2. **Totales del pie**: se calculan en una primera pasada sobre el SP original y van en columnas nuevas
   ya formateadas, repetidas en cada fila (p. ej. `TOTAL_GRAL_FMT`, `TOTAL_CANCELADO_GRAL_FMT`,
   `TOTAL_PEND_GRAL_FMT`, `TOTAL_PEND_FECHA_GRAL_FMT`). El reporte deja de usar `Sum()`.
3. **Moneda**: se lee `CONFIG_CUOTAS_PERIODICAS.COD_MONEDA` del `PCOD_CONFIGURACION` y se pasa a
   `FORMATO_IMPORTES_CON_SEP`. Separadores y decimales van en NULL, para que salgan de `MONEDAS`
   (sin moneda, de `MONEDA_COR`), y `PREFIJO = ''`, sin símbolo.
4. **Futuro / precompiladores**: se omite. El reporte muestra el formato de la moneda de cada base.
5. **Reporte `ReporteConfigCuotasPeriodicas`**:
   - Dar de alta el webservice del SP nuevo, asociarlo al reporte y quitar el anterior.
   - Reemplazar todas las referencias `{PROC_GET_CUOTAS_PERIODICAS.*}`, no solo las de importes.
   - Quitar el `TextFormat` numérico de los 7 importes y dar formato también al punitorio (Text42).
   - Cambiar los `Sum()` del pie por las columnas de totales y revisar los anchos.

Valores esperados: en Tepic, `108.16` y `1,240.00` (moneda 1 MXN: 2 decimales, `.` y `,`). En
DESARROLLO, `108,16` y `1.240,00`.

## Pendiente
- Comparar la copia del reporte en Tepic con la de DESARROLLO antes de instalar.
- Instalación en Tepic: SP (db-scripts, aplicado a mano o por migración), webservice y reporte.
- Revisar en preview el ancho de las columnas Monto/Descuento/Total y del pie con importes de 4 dígitos
  y centavos (`preferencias-reportes.md`: textos que el PDF puede cortar).
