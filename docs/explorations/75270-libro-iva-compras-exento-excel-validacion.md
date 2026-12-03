# Validación de ticket #75270 — Modificación Libro de Compras PDF y exportado a Excel (VU y PF)

**Veredicto:** Pedido bien planteado en los puntos 1 y 3 (dos bugs confirmados) y confirmar el alcance
del punto 2 (formato del Excel) con el responsable antes de implementarlo.

Cliente: VALLES UNIDOS S.A. (contacto Christian Fuentes). El ticket apunta al proceso desktop 462, pero
el formulario real es el web **`abm/LibroIVACompras`** (`COD_PROCESO_SISTEMA` 1008010180, JK3).
Bases analizadas: `valles-unidos-test` y `ivan-martinez-pf-test` (Protección Familiar). El HTML y el JS
compilados del formulario son idénticos en ambas (mismo largo y hash), y los SPs involucrados también.
Precompiladores: `PRJ_CHILE` en ambas (más `PRJ_VALLE_UNIDOS` / `PRJ_IVAN_MARTINEZ`).

## Pedido literal
> MODIFICACION LIBRO DE COMPRAS PDF FALTA INCOPORAR TOTAL COLUMNA EXENTO y EXPORTADO A EXCEL CAMBIAR
> ORDEN DE COLUMNAS, TEXTO MARCADO EN AMARILLO, ELIMNACION DE COLUMNAS SEGUN FORMATO ADJUNTO, MISMA FICHA
> PUEDES SELECCIONAR LIBRO DE IVA o LIBRO DE HONORARIOS EN PDF ESTA BIEN, PERO CUANDO LO EXPORTA A A EXCEL
> BAJA EL LIBRO DE IVA DEBIENDO SER EL LIBRO DE HONORARIOS

Adjuntos: captura del PDF (`SR_Libro_IVA_Compra_ARG`, oct-2026, página 3, con el total Exento vacío
resaltado) y Excel con dos bloques: "ACTUAL" (33 columnas) y "MODIFICADO" (13 columnas, `NETO` e `IVA`
en amarillo).

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | (1) Total de Exento en el PDF. (2) Excel: reordenar, renombrar `NETO_IVA`→`NETO` e `IMPORTE`→`IVA`, quitar columnas según el formato. (3) Al elegir Libro de Honorarios, el Excel sale con el Libro de IVA. |
| **Solución implícita** | (1) y (3) son reportes de error. (2) es un layout de Excel concreto. |
| **Objetivo / necesidad** | Un Excel del libro de compras (IVA y honorarios) listo para usar. Inferido: no dicen para qué. |
| **Contexto y motivo** | Cierre mensual (oct-2026). Afecta a ambas empresas (VU y PF). |
| **Reglas o restricciones citadas** | Ninguna explícita. |
| **Apertura** | No. |

Formato pedido (bloque MODIFICADO): `COD_COMPROBANTE_PROVEEDOR, FECHA, RAZON_SOCIAL, NRO_COMPROBANTE, CUIT,
CODIGO_TC, TIPO_COMPROBANTE, NO_GRAVADO, EXENTO, NETO, IVA, TOTAL, ALICUOTA`.

## Cómo funciona hoy el formulario (rama `PRJ_CHILE`)

| Acción | Control | Qué ejecuta |
|---|---|---|
| Imprimir (PDF) | `CONTROL_FORM_10080841` | `ReporteJKMT.stimulsoft('SR_Libro_IVA_Compra_ARG', ...)` → SP `LIST_LIBRO_IVA_COMPRA_ARG_FMT` → `PROC_GET_IVA_COMPRAS_GRAL` (una fila por comprobante). Manda `ES_LIBRO_HONORARIOS = 1` si está tildado `#rbLibroHonorario`. |
| **Exportar (Excel)** | **`BTN_EXPORTAR`** (11185189) | `BTN_EXPORTAR_CLICK`: llama al webservice `PROC_GET_LIBRO_IVA_COMPRAS` (Argentina usa `PROC_GET_IVA_COMPRAS_GRAL`, Futuro `PROC_GET_LIBRO_IVA_COMPRAS_FUT`), borra las claves `IVA`, `IMPUESTO`, `SIGLA`, `TIPO_FACTURA_PARAGUAY` y genera `libro_iva_compras.xlsx` con `XLSX.utils.json_to_sheet` (todas las columnas restantes, en el orden del SP). **No manda `ES_LIBRO_HONORARIOS`.** |
| Cargar grilla | `CONTROL_FORM_10080839` | `PROC_GET_LIBRO_IVA_COMPRAS` → `grillaComprobantes`. Sí manda el flag. No interviene en el Excel. |

## Señales de alerta
- **Supone 1 a 1 cuando es 1 a N (detectado por nosotros, no lo planteó el cliente):**
  `PROC_GET_LIBRO_IVA_COMPRAS` cruza cada comprobante con `DET_COMPROBANTES_PROV_ALICUOTAS` y devuelve
  **una fila por línea de alícuota**, repitiendo `EXENTO`, `NO_GRAVADO` y `TOTAL`. En VU, oct-2026: 165
  comprobantes con 1 línea y 2 con 2 (FC-000-18292292, IVA 718.337 + 11; FC-000-18262539, IVA 717.858 +
  12). Además no invierte el signo de las NC, que `PROC_GET_IVA_COMPRAS_GRAL` sí invierte (11 NC en VU,
  oct-2026). Sumado en Excel, el Excel no cuadra con el PDF. Impacto acotado (2 casos en el mes, con
  líneas de IVA de centavos) y el formato pedido incluye `ALICUOTA`, que sugiere que podrían querer el
  detalle por tasa. No se pudo ejecutar el SP (el filtro de seguridad lo bloquea por el INSERT en
  `TABLA_TEMPORAL_FILTRO`): deducido del código y de las tablas.
- **Cambia el comportamiento para todos:** el `BTN_EXPORTAR_CLICK` es común a todos los países y
  `PROC_GET_LIBRO_IVA_COMPRAS` es estándar. El formato pedido se debe condicionar a `PRJ_CHILE` en el JS
  (no tocar el SP).

## Verificación en el sistema

**Punto 1 — Total Exento en el PDF: bug confirmado.** `LIST_LIBRO_IVA_COMPRA_ARG_FMT` acumula `T_EXENTO`
y lo formatea en las bandas *Subtotal* y *Transporte anterior* (por eso la captura muestra 3.860.844 en
el transporte), pero en la banda **4 — Total General** falta el
`SELECT ... FORMATO_IMPORTES_CON_SEP(:T_EXENTO ...) INTO :EXENTO` y antes se limpió `EXENTO = NULL`.
Resultado: celda vacía. Igual en ambas bases. Se corrige en el SP, sin tocar el reporte.

**Punto 3 — Excel de honorarios: bug confirmado.** `BTN_EXPORTAR_CLICK` no agrega
`parametros.ES_LIBRO_HONORARIOS` (Imprimir y Cargar grilla sí lo hacen). El SP hace
`COALESCE(:ES_LIBRO_HONORARIOS, 0)` y filtra tipos con `IVA_COMPRAS = 1` → siempre libro de IVA. El
webservice ya declara el parámetro (`ES_LIBRO_HONORARIOS`, Smallint). En ambas bases el único tipo de
honorarios es `BH` (en VU oct-2026: 62 comprobantes por 12.880.127).

**Punto 2 — Formato del Excel.** Se arma en el mismo `BTN_EXPORTAR_CLICK`: hoy solo borra 4 claves y
exporta el resto. El bloque ACTUAL del adjunto coincide exactamente con eso (por eso no trae `IVA` ni
`IMPUESTO`). El formato pedido se logra mapeando cada fila a las 13 claves, en ese orden y con los
títulos nuevos, dentro de `if (existePrecompilador("PRJ_CHILE"))`. Para honorarios aplica el mismo
formato salvo que el cliente diga otra cosa.

**Detalle menor:** en `BTN_EXPORTAR_CLICK`, `filtroComprobante` se asigna sin declarar (global implícita)
y no se usa.

**DESARROLLO:** el formulario existe (eventos `FORM_ONLOAD`/`FORM_SCRIPTS` guardados el 2026-12-01
17:36), no está montado en `JK3-ADA/Forms/`.

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|---|
| A | **Total Exento en la banda Total General** de `LIST_LIBRO_IVA_COMPRA_ARG_FMT` | Punto 1 | Nulo | Todos los que usan `SR_Libro_IVA_Compra_ARG` (Argentina y Chile); es una mejora |
| B | **Pasar `ES_LIBRO_HONORARIOS` en `BTN_EXPORTAR_CLICK`** (mismo `if` que Imprimir) | Punto 3 | Nulo | Todos los países; es corrección de bug |
| **C (recomendada para el punto 2)** | **Formato pedido solo para `PRJ_CHILE`** en `BTN_EXPORTAR_CLICK`: mapear a las 13 columnas, en orden, con `NETO` e `IVA` | Punto 2 tal como lo pidieron | Mantiene una fila por línea de alícuota y NC en positivo, igual que hoy | Solo Chile |
| D | Como C, pero tomando `PROC_GET_IVA_COMPRAS_GRAL` (una fila por comprobante, NC en negativo, cuadra con el PDF) | Punto 2 + cuadre con el PDF | Cambia la granularidad que conocen; `ALICUOTA` deja de ser una columna única (pasa a montos por tasa) | Solo Chile |
| E | Lo pedido sin condicionar por precompilador | Punto 2 | Cambia el Excel de todos los países | Todos |

## Mensaje al cliente

> Hola Christian, revisamos el pedido del Libro de Compras para Valles Unidos y Protección Familiar.
>
> 1. **Total de Exento en el PDF:** confirmamos el error: el total general no estaba mostrando la columna
>    Exento, aunque el transporte entre páginas sí la acumulaba. Lo vamos a corregir.
> 2. **Excel de Libro de Honorarios:** confirmamos el error: el botón Exportar no tomaba la opción
>    "Libro de Honorario" y siempre descargaba el libro de IVA. Lo vamos a corregir.
> 3. **Formato del Excel:** vamos a dejar el Excel con las columnas, el orden y los títulos de su formato,
>    para ambas empresas.
>
> Una consulta: ¿el Libro de Honorarios en Excel lo necesitan con el mismo formato, o con otras columnas?

## Pendiente
- Responsable interno: aprobar C o D para el punto 2.
- Cliente: formato del Excel de honorarios.
- Antes de citar casos al cliente: confirmar en producción (lo visto es de la base de testing de VU).
