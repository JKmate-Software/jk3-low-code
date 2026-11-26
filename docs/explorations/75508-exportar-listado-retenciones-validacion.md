# Validación de ticket #75508 — listado de retencion el boton exportar, no funciona

**Veredicto:** Confirmar necesidad

- **Cliente:** PARQUE DEL DESCANSO S.A. (contacto: Rosita / Nazar Rosa)
- **Formulario:** `abm/config_listado_retenciones` — `JK3-ADA/Forms/111741409-config_listado_retenciones`
  (proceso 839 "Configuración para listado de Retenciones", ruta legacy `TFormConfListadoRetenciones`)
- **Estado:** EN TRÁMITE, prioridad BAJA, agendado 2026-11-26 09:00 para Roberto Gomez. Sin adjuntos.

## Pedido literal
> "listado de retencion el boton exportar, no funciona"
> "el boton exportar, no exporta a excel como deberia ser"

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que el botón "Exportar" del listado de retenciones exporte a Excel. |
| **Solución implícita** | Supone que "Exportar" debe generar un Excel. Es un reporte de error, no un pedido de función nueva. |
| **Objetivo / necesidad** | **No está dicho.** Puede ser (a) tener el listado en Excel para controlarlo o pasarlo al contador, o (b) obtener el archivo para presentar las retenciones ante AFIP/ARCA (SICORE/SIRE) o la DGR, que es lo que el botón parece pensado para generar. |
| **Contexto y motivo** | Sin datos: no dice qué impuesto/cómputo elige, qué ve al tocar el botón (nada, grilla vacía, un error) ni si alguna vez funcionó. |
| **Reglas o restricciones citadas** | "como debería ser": da por hecho que el resultado esperado es Excel. |
| **Apertura** | No. |

## Señales de alerta

- **Reporta un error, pero puede ser otra interpretación**: el botón "Exportar" no está diseñado para
  generar un Excel. Con `EXPORTAR = 1` el SP arma la columna `LINEA`, un renglón de texto de ancho
  fijo con el formato de importación de retenciones (código de comprobante, fechas `dd/mm/aaaa`,
  importes con coma rellenados a izquierda, código de régimen, CUIT, nro. de certificado). Es el
  formato de un archivo `.txt` para el aplicativo fiscal, no una planilla.
- **Pide un dato sin decir para qué**: hay que saber qué hace con lo exportado (control en Excel o
  presentación ante el fisco). Cambia por completo la solución.
- **El dato pedido puede no existir como tal**: la grilla de "Datos Exportar" **no tiene la columna
  `LINEA`**; el texto para el archivo se calcula y se descarta. Hoy ningún camino del formulario
  entrega el archivo de importación.

## Verificación en el sistema

Constatado en DESARROLLO (VFS + `firebird-desarrollo`):

- `eventos/111741409-111746597-BTNEXPORTAR_CLICK.js`: valida fechas, impuesto y cómputo, llama
  `wsListRetenciones` → `PROC_LIST_RETENCIONES(..., EXPORTAR = 1)`, pasa a la pestaña "Datos Exportar"
  y llena `GRILLA_DATOS_EXPORTAR`. **No descarga ningún archivo** (ni Excel ni TXT). Es decir, para el
  usuario "exportar" = ver una grilla, que coincide con "no funciona".
- La grilla `GRILLA_DATOS_EXPORTAR` tiene 10 columnas (Régimen … Retenciones Ganancia), **sin `LINEA`**.
- El menú contextual de las grillas (`api/cFuncionesGrillas.js`, clic derecho → "Exportar Excel" /
  "Exportar CSV") sí permite bajar la grilla a Excel. Es una vía sin desarrollo **si la versión de la
  API del cliente la tiene** (no verificado en su base) y si el usuario la conoce.
- `PROC_LIST_RETENCIONES` devuelve los errores de validación **como fila** (`RESULTADO = 0`,
  `MENSAJE_ERROR`) en vez de fallar: p. ej. IVA o Ingresos Brutos con cómputo "A favor del
  Contribuyente" con `EXPORTAR = 1` → "Esta configuración no genera archivo para exportar". El evento
  **no lee `RESULTADO`**: muestra una fila vacía en la grilla y ningún mensaje. Para Ingresos Brutos
  con cómputo DGI/DGR, el archivo solo existe con el precompilador `PRJ_APOSTOLES`; en otro cliente
  cae en el mismo mensaje silencioso. Esto también puede ser lo que ve el cliente.
- El callback de error usa `alert(error)` (las convenciones piden `BSAlert`/mensajes JK3).
- `PROCESOS_SIS_CONTROL_EVENTOS` del botón: una sola versión (`COD_MODIFICACION 1`, 2026-11-26 12:18,
  desarrollador 111749); sin historial previo en `PROCESOS_SIS_CTRL_EVENT_HIST`. No hay versión
  anterior que haya generado un archivo en JK3.
- La ruta legacy `TFormConfListadoRetenciones` indica que es una migración de un form Delphi; la
  columna `LINEA` sugiere que el original grababa el `.txt` de importación y la migración quedó a
  medio camino (hipótesis, no verificada).

Sin verificar:
- Versión del formulario, del evento y de `cFuncionesGrillas.js` en la base de Parque del Descanso
  (no hay alias claro en `firebird-clientes`; `descanso-res-test` puede ser otro cliente).
- Qué impuesto/cómputo usa el cliente y qué ve exactamente al tocar el botón.
- Si `PRJ_APOSTOLES` aplica o no a este cliente.

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|---|
| 1 | **Lo pedido tal cual**: que "Exportar" descargue un Excel de la grilla | Tener el listado en planilla | Si lo que necesitan es el archivo para AFIP/DGR, sigue sin resolverse y además se pisa el propósito del botón (la `LINEA` queda definitivamente huérfana) | Todos los clientes con este form |
| 2 | **Sin desarrollo**: explicar el clic derecho sobre la grilla → "Exportar Excel" (en "Datos Exportar" o tras "Imprimir" en pantalla) | Excel del listado, hoy | Depende de que su versión de API tenga el menú; no da el archivo fiscal | Solo este cliente |
| 3 | **Orientada a la necesidad (fiscal)** ⭐ recomendada si confirman presentación: que "Exportar" descargue el `.txt` con las `LINEA` del SP (nombre según impuesto/período), y muestre el `MENSAJE_ERROR` del SP cuando la configuración no genera archivo | Completa la migración: el botón hace lo que su SP ya prepara | Hay que validar el formato contra el aplicativo vigente (SICORE/SIRE/DGR) con datos reales antes de liberar | Todos los clientes con este form |
| 4 | **Mínima, en cualquier caso**: leer `RESULTADO`/`MENSAJE_ERROR` en el evento y avisar con `BSAlert`, reemplazar `alert` | Evita la grilla vacía sin explicación | Ninguno | Todos |

La 4 conviene sumarla a cualquiera de las otras.

## Mensaje al cliente

> Hola Rosita, gracias por el aviso. Revisamos el listado de retenciones y entendemos que necesitan
> sacar del sistema la información de las retenciones del período con el botón "Exportar".
>
> Hoy ese botón muestra los datos en la pestaña "Datos Exportar", pero no descarga ningún archivo, y
> en algunas combinaciones de impuesto y cómputo no muestra nada ni avisa por qué. Antes de
> corregirlo queremos asegurarnos de darles el archivo que realmente usan:
>
> 1. ¿Para qué usan lo exportado: para controlarlo o enviarlo al contador en Excel, o para presentar
>    las retenciones en AFIP/ARCA (SICORE/SIRE) o en Rentas (archivo de texto para importar)?
> 2. ¿Qué impuesto y qué cómputo seleccionan cuando lo usan?
> 3. Al tocar "Exportar", ¿qué ven: la grilla con datos, la grilla vacía, un mensaje de error o nada?
> 4. ¿Esto funcionaba antes (en el sistema anterior o en otra versión)? Si tienen un archivo de un
>    período anterior que les haya servido, nos ayudaría mucho que lo adjunten.
>
> Mientras tanto, si lo que necesitan es el Excel: después de tocar "Exportar", en la pestaña "Datos
> Exportar" hagan clic derecho sobre la grilla y elijan "Exportar Excel". Si esa opción no les
> aparece, avísennos.

## Pendiente

**2026-11-26 — decisión del desarrollador (Roberto Gomez):** la necesidad es exportar a Excel la
información de la grilla (alternativa 1, más la 4). Se sigue con `jkmate-explore` sin esperar la
respuesta del cliente. El archivo fiscal (alternativa 3) queda fuera de alcance. Lo de abajo
queda como referencia.


- Respuesta del cliente a las preguntas 1–4 (Rosita). Define si se va por la alternativa 1/2 o la 3.
- Confirmar con soporte qué base/alias corresponde a Parque del Descanso para comparar la versión del
  formulario y de la API de grillas (Roberto Gomez).
- Si es la 3: conseguir un archivo de ejemplo aceptado por el aplicativo para validar el formato de
  `LINEA` por impuesto.
