# Validación de ticket #75491 — CAMBIO EN EL FORMATO DEL LIBRO IVA COMPRAS (consultar con Cristian)

**Veredicto:** Pedido bien planteado (con dos confirmaciones internas antes de proponer: Andrés/Cristian)

Cliente: Servicios Exequiales CEPAR S.A. (Aires de Paz) · contacto Lucía · base analizada: `aires-paz-test`.

## Pedido literal
> En el libro iva compras, tanto el reporte de impresion como en el archivo de excel, sale en una sola
> columna los importes netos, en vez de haber una columna de importes netos gravado por cada alicuota,
> es decir, neto 10,5% , neto 21% y neto 27%.
> Dejo adjunto excel del iva compras del sistema desktop que se usa actualmente para comparar.

Contexto interno (desarrollador): Andrés dice que "eso ya debe estar hecho… el IVA compras se debería
poder imprimir condensado o expandido".

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | Neto gravado desagregado por alícuota (10,5 / 21 / 27) en la impresión y en el Excel. |
| Solución implícita | Es un formato de salida, no un rodeo: pide columnas, que es lo que necesita. |
| Objetivo / necesidad | Tener en JK3 el mismo Libro IVA Compras que usan hoy en desktop (migración), con neto por alícuota para control/presentación impositiva. |
| Contexto y motivo | Están pasando de desktop a JK3 y comparan contra el Excel de desktop (adjunto, no lo tenemos). |
| Reglas citadas | Ninguna explícita. |
| Apertura | No. |

## Señales de alerta
- **Cambia el comportamiento para todos**: el reporte impreso `SR_Libro_IVA_Compra_ARG` y el SP
  `PROC_GET_IVA_COMPRAS_GRAL` los usan todos los clientes con `PRJ_ARGENTINA`. Cambiar el formato fijo
  afecta a todos → por eso tiene sentido la opción "condensado / expandido" que menciona Andrés
  (condensado = formato actual, expandido = neto por alícuota).
- **El dato pedido puede no existir tal cual**: el sistema guarda por comprobante un único `NETO`
  (`COMPROBANTES_PROVEEDORES.NETO`) y, por alícuota, solo el **importe del impuesto**
  (`DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE`, sin base imponible). `DET_COMPROBANTES_PROVEEDORES` tiene
  `NETO`/`IVA` por línea pero sin código de alícuota. En comprobantes con una sola alícuota de IVA el neto
  se asigna directo; en los mixtos hay que derivar la base (IVA / porcentaje) y cuadrar el redondeo
  contra el `NETO` total. En aires-paz-test, 2026: **25 de 810** comprobantes con IVA tienen más de una
  alícuota.
- **"Ya debe estar hecho"**: no se encontró en ninguna de las dos bases (ver verificación). Confirmar a
  qué se refiere Andrés antes de desarrollar.

## Verificación en el sistema

Formulario JK3: `abm/LibroIVACompras` (1008010180). En aires-paz-test (rama `PRJ_ARGENTINA`):

| Salida | Fuente | Qué muestra hoy |
|---|---|---|
| Grilla `COMPROBANTES_ARG` (Procesar) | `PROC_GET_IVA_COMPRAS_GRAL` | `NETO` único + hasta 15 columnas `MONTO_ALICUOTA*` = **impuesto** por alícuota (IVA 21, IVA 10,5, IVA 27, percepciones…), con agrupador opcional (`checkUsarAgrupador`). |
| Excel (`BTN_EXPORTAR`) | mismo SP, `json_to_sheet` directo | Igual: un neto, impuestos por alícuota. |
| Impresión (`CONTROL_FORM_10080841`) | reporte `SR_Libro_IVA_Compra_ARG` ← `LIST_LIBRO_IVA_COMPRA_ARG_FMT` | Columna "Neto" única + hasta 6 columnas de impuesto (fuerza `USAR_AGRUPADOR = 1`), resto en "Otros imp". |

- Alícuotas usadas en 2026: IVA 21 (770), Percepción IVA (117), IVA 27 (45), IVA 10,5 (43),
  Percepción IIBB (6), Retención IIBB (1). Ninguna tiene agrupador asignado.
- **No existe opción condensado/expandido** en el formulario JK3 ni en los SPs de IVA compras, ni en
  aires-paz-test ni en DESARROLLO (búsqueda de `CONDENS`/`EXPANDID`/`NETO_ALICUOTA`/`NETO_GRAVADO` en
  fuentes de SPs y controles). Hipótesis: Andrés se refiere al listado **desktop**
  (`TFormConfiguracionListadoIvaCompras`, proceso 4629, que usa `CONS_LIBRO_IVA_COMPRAS_TMP`), que es
  justamente el Excel que adjunta el cliente.
- Sin verificar: el Excel adjunto (columnas exactas de desktop) y cómo calcula desktop el neto por
  alícuota en comprobantes mixtos.

## Alternativas

| # | Alternativa | Resuelve | Riesgo / a quién afecta |
|---|---|---|---|
| A | Lo pedido tal cual: cambiar el formato fijo a neto por alícuota | Aires de Paz | Cambia el libro de **todos** los clientes `PRJ_ARGENTINA`; ancho del reporte (6 alícuotas × neto + impuesto). |
| B | Sin desarrollo | — | No aplica: el dato no se muestra hoy en ninguna salida JK3. |
| **C (recomendada)** | Opción **Condensado / Expandido** en el formulario: condensado = actual; expandido = por cada alícuota de IVA, columnas "Neto X%" + "IVA X%", percepciones aparte. Aplica a grilla, Excel e impresión (variante del reporte). Neto por alícuota derivado en el SP con cuadre contra `NETO`. | La necesidad y respeta al resto de clientes | Definir regla de prorrateo para comprobantes mixtos (25/810) y NC (signo). Reporte nuevo o variante del actual. |

## Mensaje al cliente
No aplica por ahora (pedido bien planteado). Si se quiere, solo pedir el Excel de desktop si no está
en el adjunto del ticket.

## Pendiente
- **Andrés / Cristian**: a qué se refiere "ya debe estar hecho / condensado o expandido" (¿desktop?,
  ¿otro cliente?, ¿otro reporte web?). Si existe en otra base, reutilizar.
- **Desarrollador**: bajar el Excel adjunto del ticket y fijar columnas exactas (orden, si incluye
  percepciones/no gravado/exento separados).
- **Cristian (contable)**: regla para el neto por alícuota en comprobantes con varias alícuotas
  (IVA ÷ porcentaje con ajuste de redondeo contra el neto total, o cómo lo hace desktop).
- Siguiente paso: `jkmate-explore` 75491 (o `jkmate-propose` si las confirmaciones internas llegan
  claras).
