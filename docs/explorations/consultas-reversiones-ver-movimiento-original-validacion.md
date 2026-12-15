# Validación — Consulta de reversiones: "Ver movimiento original" y "Imprimir selección"

**Veredicto:** Pedido bien planteado

Sin ticket. Pedido recibido en texto libre (2026-10-14). Formulario `111741693-consultas_reversiones`
(`abm/consultas_reversiones`, módulo Fondos).

**Captura adjunta**: pantalla en `http://192.168.70.19:7000`, usuario JAKEMATE, caja "CAJA VALLARTA 3"
(cuenta BANORTE, cliente de México). **No es DESARROLLO**: las reversiones de la captura son del
02/10/2026 al 13/10/2026 (28 registros), y la más reciente en DESARROLLO es del 28/07/2026. Marca con
un recuadro rojo el botón "Imprimir seleccion" y escribe abajo "Ver reversión", o sea que solo ilustra
el renombre. No muestra el síntoma de "Ver movimiento original". Hay una fila seleccionada
(R-0001-00000333, original R-0001-00015373).

Los originales de la captura tienen prefijos variados: `R-0001`, `R-0002`, `R-0004` (posiblemente
recibos), `A-O002`, `A-L002`, `C-C004` y `T-0002-00000618`. Este último no tiene cliente y figura con
la cuenta BANORTE, probablemente una transferencia o un movimiento vario. Son justamente los casos
donde el formato de impresión cambia según el tipo y el talonario.

## Pedido literal
> En el formulario abm/consultas_reversiones hay que ajustar el botón "Ver movimiento original", ya
> que no imprime el movimiento. Y donde dice "Imprimir selección", hay que poner "Ver reversión".

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | (1) Arreglar "Ver movimiento original" porque "no imprime el movimiento". (2) Renombrar "Imprimir selección" a "Ver reversión". |
| **Solución implícita** | (1) No es una solución, es un reporte de falla. (2) Es un cambio de etiqueta. |
| **Objetivo / necesidad** | Desde una reversión seleccionada en la grilla, ver en pantalla el comprobante de la reversión y el del movimiento que revirtió (cobro, pago, movimiento varios). El renombre deja claros los dos botones, que hacen lo mismo pero sobre comprobantes distintos, y los diferencia de "Imprimir", que imprime el listado. |
| **Contexto y motivo** | No se indica. Falta saber el síntoma ("no imprime" puede ser un mensaje de error, un reporte vacío, un reporte equivocado o que no pase nada) y con qué tipo de movimiento original pasa. |
| **Reglas o restricciones citadas** | Ninguna. |
| **Apertura** | No aplica. |

## Señales de alerta

- **Reporta un error, pero puede ser otra interpretación**: aplica solo de forma parcial. No se
  describe el síntoma, y el reporte que se abre depende del tipo y del talonario del movimiento
  original (ver abajo). Hay que reproducirlo antes de decidir dónde corregir. No hace falta preguntarle
  al cliente: se reproduce desde la vista previa.

No aparece ninguna otra señal: no habilita ni quita controles, no toca datos y el renombre solo cambia
una etiqueta en un formulario de consulta.

## Verificación en el sistema

**Cómo funciona hoy** (eventos en `eventos/`):

- `btnImprimirSeleccion` (`1117412210`, título "Imprimir seleccion"): toma `COD_MOVIMIENTO_FONDO` de
  la fila seleccionada, llama a `PROC_GET_FORMATO_COMPROBANTE` y abre el reporte con
  `ReporteJKMT.stimulsoft`. Imprime **la reversión**. El nombre "Ver reversión" describe bien lo que
  hace: el destino es `Pantalla` y abre el visor.
- `btnVerMovimientoOriginal` (`1117412211`): mismo camino, pero con `COD_MOVIMIENTO_FONDO_ORIGINAL`, que
  devuelve `PROC_MOVIMIENTOS_REVERSION` y no es una columna de la grilla. Lo lee con
  `FuncionesGrillas.buscarFila` + `obtenerFila`.
- `CONTROL_FORM_1117412095` ("Imprimir"): imprime en HTML **todo el listado**. No se toca.

**Datos de DESARROLLO** (10 reversiones más recientes):

- Cada reversión tiene exactamente un original, enlazado por `ORIGINAL.COD_MOVIMIENTO_REVERTIDO =
  REVERSION.COD_MOVIMIENTO_FONDO`. El SP de la grilla lo resuelve bien (es lo mismo que llena
  "Comprobante original").
- `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 1` para la reversión y para todos los tipos de
  original probados:

| Movimiento | Tipo | Talonario | Reporte que devuelve |
|---|---|---|---|
| 1075051868 (reversión) | Reversión de fondos | 1073741849 | `CR_ComprobanteFondo` |
| 1073757506 (original) | Movimientos varios | 463 | `pagoProveedores` ⚠ |
| 1075048888 (original) | Pago | 1073742551 | `pagoProveedores` |
| 1075048401 (original) | Cobro | sin talonario | `reporteReciboCaja` |
| 1075048138 (original) | Cobro | 1073742036 | `reporteReciboCaja` |

**Conclusión**: la falla no está en encontrar el movimiento original ni en obtener el formato. Las
hipótesis que quedan, a confirmar al reproducir:

1. **Front**: `fila.COD_MOVIMIENTO_FONDO_ORIGINAL` no llega en la fila de la grilla. Saldría el mensaje
   "Esta reversion no tiene un movimiento original asociado". `#construirfila` copia la fila completa
   con `Object.assign`, así que en teoría debería llegar, pero no se probó en la pantalla. La
   corrección sería tomar el dato de `window.resultadoWS` o agregar la columna oculta.
2. **Reporte**: el reporte del original (`pagoProveedores` / `reporteReciboCaja`) se abre vacío con los
   parámetros que arma el SP (solo `COD_MOVIMIENTO_FONDO` o `P_COD_MOVIMIENTO_FONDO` + filtro).
3. **Configuración**: un "Movimientos varios" sale con `pagoProveedores` por el formato del talonario
   463. Podría mostrar un comprobante equivocado o vacío. Es configuración del talonario, no del
   formulario.

**Sin verificar**: el síntoma real en pantalla y en qué cliente o base se vio. Ninguno de los reportes
`CR_ComprobanteFondo`, `pagoProveedores` ni `reporteReciboCaja` está en `dependencias.json`, pero
"Imprimir selección" funcionaría igual sin estar linkeado, así que esto no parece ser la causa.

Nota: probar `PROC_GET_FORMATO_COMPROBANTE` generó filas en `TABLA_TEMPORAL_FILTRO` (filtros 1565674
a 1565676), igual que una impresión normal. Es una tabla temporal.

## Alternativas

| Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|
| **Lo pedido tal cual** ✅ recomendada: reproducir, corregir la causa de "Ver movimiento original" y cambiar el título de `btnImprimirSeleccion` a "Ver reversión" | Las dos cosas | Bajo. Si la causa es el reporte o el talonario (hipótesis 2 y 3), el arreglo sale del formulario y puede afectar a otras pantallas que impriman esos comprobantes | Usuarios de la consulta. Si el arreglo es del reporte, también a quien imprima cobros y pagos |
| Sin desarrollo | Solo si la causa es la configuración del talonario (hipótesis 3) | No resuelve una falla del front | — |
| Cambiar también "Ver movimiento original" a un nombre paralelo ("Ver original") | Que los dos botones se entiendan como un par | Nadie lo pidió | Cosmético, opcional |

## Mensaje al cliente
No aplica (pedido bien planteado). Si al reproducir no aparece la falla, preguntar: con qué
comprobante original pasa (cobro, pago, movimiento varios) y qué ve (un mensaje, el reporte vacío,
otro comprobante o nada).

## Implementado (2026-10-14, directo sin OpenSpec, a pedido del desarrollador)

El desarrollador redefinió el pedido: "Ver movimiento original" ahora **imprime** (PDF), "Imprimir
selección" pasa a llamarse "Ver reversión" y "Imprimir" (listado) se arregla porque abría una
pestaña en blanco.

- `btnImprimirSeleccion` (1117412210): `TITULO` = "Ver reversión". El evento no cambia.
- `btnVerMovimientoOriginal_CLICK`: abre el comprobante original como PDF
  (`ReporteJKMT.stimulsoft(..., false, true)`) en vez del visor. Si
  `COD_MOVIMIENTO_FONDO_ORIGINAL` no viene en la fila de la grilla, lo toma de `window.resultadoWS`.
- `CONTROL_FORM_1117412095_CLICK` (Imprimir): imprime desde un iframe oculto en la misma página en
  lugar de `window.open("")` + `document.write`. El HTML del listado no cambia.
- Compilado OK. En la base el título quedó bien. En `form.html` del VFS la "ó" aparece como U+FFFD,
  pero pasa en varios formularios: es un problema de la proyección del VFS, no de este cambio.

## Pendiente
- Probar los tres botones en la instancia del cliente (Firefox) después de publicar.
- Identificar qué base sirve `192.168.70.19:7000` (cliente de México, CAJA VALLARTA) y si hay un MCP
  `firebird-<base>` de solo lectura para consultarla. Los datos de DESARROLLO no reproducen el caso de
  la captura. Lo confirma el desarrollador.
- Reproducir en esa instancia, con la fila R-0001-00000333 y con la del original `T-0002-00000618`, y
  anotar el síntoma (mensaje, reporte vacío, otro comprobante o nada). Si no se puede, preguntarle
  qué ve al cliente que mandó la captura.
- Correr `PROC_GET_FORMATO_COMPROBANTE` en esa base para esos originales: los talonarios y formatos
  son de cada cliente y pueden no coincidir con DESARROLLO.
