# Validación de ticket #75132 — Emision de Comprobantes V2 no muestra el Recibo de Caja

**Veredicto:** Pedido bien planteado y **bug confirmado** (actualizado 2026-10-27 con el video del
cliente; antes: 2026-10-23 bien planteado, y al inicio Falta información)

Cliente: FUNDACION PIA AUTONOMA CEMENTERIOS CAMPOS DE PAZ (contacto Milton Ramirez). Formulario:
**Emision de Comprobante V2** (`1126613961`, `abm/emisioncomprobantev2`), confirmado por el video.
Hasta el 2026-10-23 se analizó por error `Emision de Comprobantes JK3` (`1008010209`,
`abm/EmisiondeComprobantes`), que no es el que usa el cliente: las secciones "Señales de alerta" y
"Verificación en el sistema" de abajo describen ese formulario y quedan como antecedente.

## Video del cliente (2026-10-27)

`workspace/Emision de Comprobante sin Recibo de caja.mp4` (3:57, grabado el 26/10/2026). Milton:
"si podemos dejar que salgan los dos comprobantes al tiempo muy bien, si no uno después del otro
también, lo importante es que muestre ambos comprobantes".

Secuencia observada:
1. Abre `/abm/emisioncomprobantev2?MODULO=MOD_VENTAS`, operación Factura, perfil FACTELECTRONICA,
   talonario FACT-E, cliente RAMIREZ BARRERA MILTON GUILLERMO, condición de venta **CONTADO**,
   artículo EC001 ARREGLO FLORAL BASE DE PIE EN ROSAS por $200.000.
2. "Guardar Comprobante" abre el modal **Movimiento de Fondo** (`movimientosfondosV2`): RECIBO DE
   CAJA 0001-43378819, debe CLIENTES NACIONALES 200.000, haber CLIENTES POR CENIZARIOS Y OSARIOS
   200.000. Lo graba sin errores.
3. Se abre **una pestaña nueva** con la factura (`/stimulsoft/previsualizar?nombreReporte=ReporteFacturacionCamposDePaz&COD_TALONARIO_ENTRA=1142&NRO_COMPROBANTE_ENTRA=E-0001-00242826`):
   factura E-00001-00242826, contado, $200.000.
4. En la pestaña del formulario aparece "El proceso fue realizado con éxito". Al cerrar el mensaje el
   formulario se recarga. **El recibo de caja no aparece en ningún momento**, ni hay aviso de error.

## Pedido literal
> El emisor de comprobantes V2 cuando elabora una factura no muestra al finalizar el comprobante de
> Recibo de Caja, solo muestra el comprobante de factura. Requiero que por favor muestre ambos.

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que al finalizar una factura se muestren la factura y el Recibo de Caja. |
| **Solución implícita** | Poca: describe un comportamiento esperado, no una solución técnica. Se plantea como falla. |
| **Objetivo / necesidad** | Que al emitir una factura de contado salgan los dos comprobantes, factura y Recibo de Caja. Confirmado: "puede quedar una después de la otra, lo importante es que salgan ambos comprobantes". |
| **Contexto y motivo** | Contado. Graban el movimiento de fondos, aparece la factura, la cierran y no aparece nada más. "Esto ya pasó en algún momento y el usuario Dennis lo corrigió" (posible regresión). No tienen un número de factura: ofrecen hacer una prueba juntos. |
| **Reglas o restricciones citadas** | Ninguna. |
| **Apertura** | No. |

## Señales de alerta
- **Reporta un error, pero puede ser otra interpretación** (descartada por el cliente el
  2026-10-23: es contado, cierran la factura y el recibo no sale): el formulario ya muestra el recibo, pero
  solo cuando la factura se cobra de contado, y recién **después de cerrar la ventana de la factura**
  (se muestran en secuencia, no juntos). Si la factura fue en cuenta corriente, no hay cobro y por lo
  tanto no hay recibo que mostrar.
- **La solución pedida cambia el comportamiento para todos**: el formulario y
  `PROC_GET_FORMATO_COMPROBANTE` los comparten varios clientes (Futuro, Paraguay/Promed/Odontos,
  México, Jardines de San Juan). Cambiar cómo/cuándo se muestra el recibo los afecta a todos. Ya no
  aplica: el cliente acepta el comportamiento actual (uno después del otro). Solo hay que lograr que
  funcione en su base.

## Verificación en el sistema

Constatado en DESARROLLO (evento `FORM_SCRIPTS` 1030, última versión 2026-09-03):

- `manejarCondicionesPago`: según `MODALIDAD_PAGO` de la condición de venta:
  - **Contado** → `manejarPagoContado()` abre el modal de Movimientos de Fondos (cobro). Al grabarlo,
    `continuarMovimientoFondoGuardado()` llama `mostrarReporteComprobante(talonario, nro, COD_MOVIMIENTO_FONDO)`.
  - **Cuenta Corriente** → modal de cuotas; **otra** → `finalizarComprobante()`. Ambos llaman
    `mostrarReporteComprobante` **sin** movimiento de fondo: solo factura, por diseño.
- `mostrarReporteComprobante`: muestra la factura en un modal; **al cerrarlo** (botón Cerrar/X),
  si hay movimiento de fondo pide su formato y abre un segundo modal con el recibo. Si no encuentra
  formato, avisa "No existe un Formato de impresión asociado al talonario de movimiento de fondo".
- `PROC_GET_FORMATO_COMPROBANTE` con `COD_MOVIMIENTO_FONDO`: toma el formato del talonario del
  movimiento; si no tiene, para `Cobro` cae por defecto en `reporteReciboCaja`. O sea, en un cobro
  siempre debería devolver un reporte.
- Reportes linkeados al formulario: `reporteReciboCaja_mex` y `ReporteFacturaJardinesDeSanJuan`.

Sin verificar:
- La base del cliente (Campos de Paz): `firebird-clientes` no conectó en esta sesión. Falta ver si su
  versión del evento coincide con DESARROLLO, qué formato tiene el talonario de cobro y si el
  comprobante reclamado tiene movimiento de fondos asociado.
- Qué condición de venta usaron y si cerraron la ventana de la factura.
- Si el formulario de Movimientos de Fondos, abierto embebido (`AbreDesdeOtroForm`), falla al grabar
  o no devuelve el `COD_MOVIMIENTO_FONDO` (en ese caso aparece un aviso de error, no silencio).
- Qué llama el cliente "V2" (en DESARROLLO hay un solo formulario "Emision de Comprobantes JK3").

Constatado tras la respuesta del cliente (2026-10-23, en DESARROLLO):

- **Retorno desde Movimientos de Fondos** (`1002011621`, `FORM_SCRIPTS` modificado el 2026-10-21/22,
  D-6422): en las dos rutas de grabación (`guardadoMovimientoSemiTimer` y la grabación final), si
  `AbreDesdeOtroForm` está activo, guarda `Session("movFondo")` y llama
  `parent.window[FUNCION_DESPUES_GUARDAR](COD_MOVIMIENTO_FONDO)`. Se ve intacto. Que el cliente vea la
  factura confirma que `continuarMovimientoFondoGuardado` se ejecutó.
- **Versiones de Dennis (DMEDINA) en DESARROLLO**: enero y marzo de 2025 (montos con `toFixed(2)`
  para el movimiento de fondos, renombre de una variable en NC y parámetros
  `COD_TALONARIO_ENTRA`/`NRO_COMPROBANTE_ENTRA` del reporte de factura), más un guardado sin cambios
  el 2025-07-22. **Ninguna toca la impresión del recibo.** Si Dennis lo corrigió, lo hizo en la base
  del cliente (código o configuración del formato de impresión) y esa corrección no está en
  DESARROLLO. Si después se subió una versión desde DESARROLLO, pudo pisarla.
- Con el código de DESARROLLO, después de cerrar la factura siempre debería aparecer algo: el
  recibo, un aviso de falta de formato o un error al generar el reporte. "No muestra nada más" apunta
  a que la base del cliente corre otra versión o a que el reporte del recibo se genera vacío o con
  error. Solo se distingue reproduciéndolo en su base.

## Causa confirmada en `abm/emisioncomprobantev2` (DESARROLLO, 2026-10-27)

`FORM_SCRIPTS` (1030) del 1126613961, última versión `COD_PROCESO_SISTEMA_EVENTO` 170820
(2026-09-03, COD_MODIFICACION 152). El formulario no está montado en el VFS: leído por SQL.

- El flujo de contado llega bien al final: `continuarMovimientoFondoGuardado()` graba la factura con
  `COD_MOVIMIENTO_FONDO_ENTRA` y llama
  `mostrarReporteComprobante(talonario, nro, movFondo.COD_MOVIMIENTO_FONDO)`.
- **`mostrarReporteComprobante` ignora `codMovimientoFondo`**: pide
  `PROC_GET_FORMATO_COMPROBANTE` solo con `COD_TALONARIO`/`NRO_COMPROBANTE`, abre la factura con
  `ReporteJKMT.stimulsoft(...)` (pestaña nueva), muestra "El proceso fue realizado con éxito" y al
  cerrar llama `finalizarPantallaComprobante()` (recarga). Nunca pide el formato del movimiento de
  fondo. Es exactamente lo que se ve en el video.
- La lógica anterior (factura en modal → al cerrarla, `obtenerReporte({ COD_MOVIMIENTO_FONDO })` →
  recibo en un segundo modal, con aviso si no hay formato) **sigue en el código, pero comentada**
  (`/* ... */`) debajo de la versión nueva.
- **Cuándo se rompió:** versión 22 (2025-11-21 16:56, APELAEZ, `COD_PROCESO_SISTEMA_EVENTO`
  145840). La v21 tenía la lógica de los dos reportes activa; la v22 la reemplazó por
  `ReporteJKMT.stimulsoft` solo para la factura y comentó el resto. Ninguna versión posterior (Dennis
  en 2026-03, RGOMEZ en 2026-07/08, JGUTIERREZ en 2026-08) la restauró. Esto explica el "Dennis ya lo
  corrigió": si lo corrigió, fue en la base del cliente, y una subida posterior desde DESARROLLO lo
  pisó (sin verificar).
- `PROC_GET_FORMATO_COMPROBANTE` ya acepta `COD_MOVIMIENTO_FONDO` (lo usaba la v21 y el formulario
  JK3 1008010209): no hace falta tocar la BD.

**Corrección propuesta (solo JS, sin BD):** en `mostrarReporteComprobante` de V2, si viene
`codMovimientoFondo`, después de abrir la factura pedir `PROC_GET_FORMATO_COMPROBANTE` con
`COD_MOVIMIENTO_FONDO` y abrir el recibo también con `ReporteJKMT.stimulsoft` (otra pestaña), antes
del mensaje de éxito. Si no hay formato, sumar el aviso al mensaje (como hacía la v21). Así salen
"los dos al tiempo", que es la opción preferida por el cliente.

Riesgos a revisar en la propuesta:
- **Bloqueador de pop-ups**: la segunda pestaña se abre desde un callback asíncrono, no desde el
  clic. En el video la primera abre bien, pero el navegador puede bloquear la segunda. Probarlo; si se
  bloquea, abrir el recibo al cerrar el mensaje de éxito (un clic del usuario) o usar el modal de la v21.
- **Afecta a todos los clientes que usan V2**: en contado empezarán a ver también el recibo. Es el
  comportamiento esperado y el que tenía la v21, pero conviene mencionarlo.
- El formulario lo tiene en checkout otro desarrollador o no está tomado en esta instancia:
  coordinar antes de editar (`tomar_formulario_inspeccion` / checkout).

## Regla de visualización por talonario (Andrés, 2026-10-30)

Andrés (APELAEZ) pidió replicar la condición del Delphi `CompImpresorComprobantes.pas`
(`workspace/T-75132/`, `TImpresorComprobantes.Previsualizar` + `BuscarDestinoImpresion`) y aclaró que
aplica a todos los formularios en todos los clientes. La regla dice **si** se muestra un comprobante,
no **cuál** formato (eso sigue resolviéndolo `PROC_GET_FORMATO_COMPROBANTE`).

En el Delphi, según `TALONARIOS.DESTINO_IMPRESION` del talonario del comprobante: Pantalla → se
muestra; Impresora → se imprime (o se muestra si `VISTA_PREVIA`); fiscal Epson/Hasar y Printer →
texto plano a la impresora local; Archivo, Mail o null → no hace nada, sin aviso.

Decisiones (Roberto con Andrés, 2026-10-30):
1. **La lógica va en `PROC_GET_FORMATO_COMPROBANTE`** (cambio de BD sobre un SP compartido: script en
   `db-scripts/`, impacto vía `JKMT_DONDE_SE_USA`).
2. **Fiscal / Printer**: en web no se muestran. Solo se muestran los talonarios con destino Pantalla
   o Impresora.
3. **Cuando no corresponde mostrar, no se muestra y no se avisa.**
4. **Exentos**: Ver Comprobantes y Ver Movimientos de Fondos siempre muestran el comprobante (la
   regla aplica solo al emitir).
5. Los valores de las constantes `K_TIMP_*` no se buscan en el Delphi: se toman de los valores reales
   de `TALONARIOS.DESTINO_IMPRESION`.
6. Lo que no se replica: `COD_ACCESO_REPORTE`, `UTILIZAR_ARCHIVO_EXTERNO`, `CLASE`, copias,
   duplicados, impresora, control de impresión y la espera de presentación electrónica (DIAN/RD).

Consecuencias a resolver en la propuesta:
- La factura y el recibo se evalúan cada uno con **su** talonario (FACT-E y el talonario del RC).
- Como Ver Comprobantes / Ver Movimientos de Fondos usan el mismo SP, la exención necesita que el SP
  distinga el llamado: o devuelve un indicador (p. ej. `MOSTRAR`) que solo consultan los formularios de
  emisión, o recibe un parámetro nuevo. Lo primero no rompe a los llamadores actuales.
- **Regresión posible**: hoy los formularios web de emisión muestran la factura sin mirar
  `DESTINO_IMPRESION`; con la regla, los talonarios con destino vacío/Archivo/Mail/fiscal dejan de
  mostrarla. Medir antes cuántos talonarios en uso están así.
- Para el ticket: revisar el `DESTINO_IMPRESION` del talonario de recibos de Campos de Paz (si no es
  Pantalla/Impresora, con la regla el recibo tampoco saldría).

## Alternativas

| Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|
| **Lo pedido tal cual**: forzar que siempre se muestre factura + recibo | Nada nuevo si ya ocurre en contado; en cuenta corriente no hay recibo que mostrar | Cambio sin causa confirmada | Todos los clientes del formulario |
| **Sin desarrollo**: explicar el flujo (recibo solo en contado y al cerrar la factura) y reimprimir desde Movimientos de Fondos / consulta de comprobantes | Si es interpretación, se cierra sin tocar código | Ninguno | Solo el cliente |
| **✅ Corrección puntual (confirmada por el cliente el 2026-10-23)**: si con un comprobante concreto se confirma que es contado, hay cobro y el recibo no aparece, revisar en su base formato del talonario de cobro / versión del evento | Arregla la causa real (configuración o bug) | Bajo, acotado | Solo el cliente (o todos si es bug del evento) |
| **Orientada a la necesidad** (si confirman que quieren ambos a la vez): mostrar factura y recibo juntos (una sola ventana o PDF unido), o avisar en la factura que a continuación sale el recibo | Evita que se pierda el recibo al cerrar | Cambia la experiencia de todos los clientes; desarrollo | Todos |

## Mensaje al cliente

> Hola Milton, entendemos que necesitan que, al emitir una factura cobrada en el momento, salga
> también el Recibo de Caja para entregarlo junto con la factura.
>
> Hoy el sistema ya lo hace en las facturas de **contado**: primero muestra la factura y, **al cerrar
> esa ventana**, muestra el Recibo de Caja. En las facturas a **cuenta corriente** no se genera
> recibo, porque el cobro todavía no se hizo. Para ver qué pasó en su caso necesitamos:
>
> 1. ¿Con qué condición de venta emitieron la factura (contado o cuenta corriente)?
> 2. Después de que apareció la factura, ¿cerraron esa ventana? ¿Apareció algún mensaje?
> 3. ¿Nos pasan el número de una factura donde no salió el recibo?
> 4. ¿Les sirve que salgan una después de la otra (como hoy), o necesitan ver ambas a la vez?

### Respuesta del cliente (2026-10-23)

> 1. Contado. 2. Cuando se hizo el movimiento de fondos, solo muestra la factura, se cierra y no
> muestra nada más. 3. Factura no tengo en mente una, pero podemos hacer una prueba para que lo veas,
> esto ya pasó en algún momento y usuario Dennis lo corrigió. 4. Sí, efectivamente puede quedar una
> después de la otra, lo importante es que salgan ambos comprobantes.

## Pendiente

Revalidado el 2026-10-29: el ticket no tiene mensajes nuevos (las respuestas y el video llegaron por
fuera del historial) y `FORM_SCRIPTS` del 1126613961 sigue en la versión 170820 (COD_MODIFICACION
152): la causa confirmada sigue vigente.

- Proponer el change: corrección de `mostrarReporteComprobante` en `abm/emisioncomprobantev2` más la
  regla de visualización en `PROC_GET_FORMATO_COMPROBANTE` (ver "Regla de visualización por
  talonario"). Andrés ya está al tanto (2026-10-30).
- Medir en DESARROLLO la distribución de `TALONARIOS.DESTINO_IMPRESION` y relevar con
  `JKMT_DONDE_SE_USA` qué formularios llaman a `PROC_GET_FORMATO_COMPROBANTE`.
- Verificar en la base de Campos de Paz que su `FORM_SCRIPTS` del 1126613961 coincide con DESARROLLO
  y qué formato devuelve `PROC_GET_FORMATO_COMPROBANTE` para el movimiento del RC 0001-43378819
  (desarrollador; `firebird-clientes` sin esa base registrada).
- Corregir en el ticket el proceso asociado: figura `Emision de Comprobantes JK3` (1008010209) y el
  formulario real es `Emision de Comprobante V2` (1126613961).
- ~~Coordinar la prueba con Milton~~: la hizo y la mandó en video (2026-10-27).
- ~~Preguntarle a Dennis qué corrigió~~: ya no bloquea; la causa está en DESARROLLO.
- ~~Respuestas del cliente a las 4 preguntas~~ (respondidas el 2026-10-23).
