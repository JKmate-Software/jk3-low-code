## Context

Ver proposal.md (Why) y `docs/explorations/75132-emision-comprobantes-recibo-caja-validacion.md`.

Estado actual relevante:
- `PROC_GET_FORMATO_COMPROBANTE` ya devuelve `DESTINO_IMPRESION`, pero lo lee del talonario **solo si
  tiene formato web** con `REPORTE_JK3` (JOIN con `FORMATOS_IMPRESION`); si no, cae en NULL y lo
  convierte en `'Pantalla'`. Para `Archivo`/`Impresora` agrega a `JSON_PARAMETROS` los datos que
  necesita `stimulsoft/getreportpdf` (`_nombreReporte_`, `folder`, `codUsuario`).
- Lo consumen unos 42 formularios (`JKMT_DONDE_SE_USA`), con `SELECT *` desde el webservice del
  mismo nombre.
- Ver Comprobantes (`1002011702`, `procesarDestinoReporte`) ya despacha por `DESTINO_IMPRESION`:
  `Archivo` → `MostrarReporte` (PDF en ventana nueva), `Impresora` → `ImprimirReporte` (PDF en
  iframe oculto + `print()`), otro → `ReporteJKMT.stimulsoft`.
- En V2, `mostrarReporteComprobante` llama al SP solo con la factura, abre siempre
  `ReporteJKMT.stimulsoft` y no usa `codMovimientoFondo`. Ya existe `MostrarReporte(Reporte,
  parametros)` en V2 (genera el PDF y lo abre en ventana). En `TALONARIOS`, en DESARROLLO:
  688 `Pantalla`, 43 `Impresora`, 7 `Archivo`, 49 NULL; los valores fiscales que usa V2 son
  `Impresora Fiscal(Epson)` / `Impresora Fiscal(Hasar)` (`getImpresoraXTalonario`).

## Goals / Non-Goals

**Goals:**
- Una sola fuente de la regla "se muestra al emitir" (el SP), reutilizable por cualquier formulario.
- Cero cambio de comportamiento para los consumidores que no lean `MOSTRAR`.
- V2 entrega factura y recibo con el mismo despacho por destino que Ver Comprobantes.

**Non-Goals:**
- Adaptar los otros formularios de emisión (change aparte).
- Mostrar factura y recibo en un único PDF o ventana.
- Configurar talonarios de clientes.

## Decisions

1. **Columna de salida `MOSTRAR` en vez de parámetro de entrada.** Agregar un campo de resultado es
   riesgo BAJO para todos los consumidores y deja exentos por construcción a los formularios de
   consulta/reimpresión (no lo leen). Alternativa descartada: parámetro `ES_EMISION` (o un default
   que oculte): cambia el comportamiento de todos los llamadores a la vez, y como el SP solo puede
   avisar con `RESULTADO = 0` + mensaje, contradiría el "no se muestra, sin aviso".
2. **`MOSTRAR` se calcula con una lectura propia de `TALONARIOS.DESTINO_IMPRESION`
   (`DESTINO_TALONARIO`), sin tocar la salida `DESTINO_IMPRESION`.** Si se reutilizara la lectura
   con JOIN, un talonario fiscal sin formato web daría NULL → `MOSTRAR = 1`. Cambiar la salida
   `DESTINO_IMPRESION` para que refleje siempre el talonario alteraría el despacho de Ver
   Comprobantes en talonarios sin formato web: descartado.
3. **Lista positiva (`Pantalla`, `Impresora`, `Archivo`, NULL → 1; cualquier otro → 0).** Cubre los
   destinos fiscales y el `Printer` del Delphi sin depender de las constantes `K_TIMP_*`. NULL se
   mantiene como `Pantalla` (decisión del desarrollador, 2026-10-30).
4. **`MOSTRAR` se calcula antes del chequeo de "sin reporte".** Así una salida con `RESULTADO = 0`
   también trae `MOSTRAR` correcto, y V2 puede descartar en silencio un comprobante fiscal aunque no
   tenga reporte.
5. **V2: helper único por comprobante.** `mostrarReporteComprobante` arma una lista de pedidos
   (factura y, si hay `codMovimientoFondo`, recibo), llama al SP para cada uno con
   `WebserviceJKMT.Ejecutar` y una función nueva `entregarComprobanteSegunDestino(fila)` despacha:
   `MOSTRAR = 0` → nada; `RESULTADO = 0` → acumula `MENSAJE_ERROR` en el mensaje; `Pantalla` →
   `ReporteJKMT.stimulsoft`; `Archivo` → `MostrarReporte` existente; `Impresora` → función nueva
   `imprimirReporteServidor(parametros)` (misma mecánica que `ImprimirReporte` de Ver Comprobantes).
   Recién después muestra `mostrarMensajeExitoConfirma(mensaje, finalizarPantallaComprobante)`.
   El bloque comentado de la v21 queda como está (no se borra código).
6. **Factura primero, recibo después, ambos antes del mensaje** ("los dos al tiempo", preferencia
   del cliente).

## Risks / Trade-offs

- [El navegador bloquea la segunda pestaña: el recibo se abre desde un callback, no desde un clic] →
  Probar en Chrome con la configuración por defecto. Si se bloquea, abrir el recibo al cerrar el
  mensaje de éxito (clic del usuario) antes de `finalizarPantallaComprobante`.
- [Cambio visible para todos los clientes con V2: en contado aparece también el recibo; talonarios
  `Impresora`/`Archivo` dejan de abrirse en pantalla] → Es el comportamiento acordado; mencionarlo
  al publicar.
- [`MOSTRAR` existe pero los demás formularios de emisión lo ignoran hasta el change siguiente] →
  Inconsistencia temporal aceptada; queda registrada como pendiente.
- [Otro desarrollador cambia `PROC_GET_FORMATO_COMPROBANTE` antes de aplicar el script] → Revalidar
  el DDL contra el respaldo justo antes de aplicar (task 1.1).
- [La base de Campos de Paz puede tener otra versión del evento o del SP] → Verificación manual del
  desarrollador antes de publicar en el cliente.

## Migration Plan

1. Aplicar el script del SP en DESARROLLO (con confirmación). 2. Editar `FORM_SCRIPTS` de V2,
compilar y probar. 3. Publicar en clientes por el circuito habitual (SP + formulario juntos: V2 sin
el SP nuevo leería `MOSTRAR` como `undefined`, así que el JS trata `undefined` como 1).
Rollback: `db-scripts/comprobantes/rollback/proc-get-formato-comprobante-mostrar-rollback.sql` y
volver a la versión anterior del evento en `PROCESOS_SISTEMAS_EVENTOS`.
