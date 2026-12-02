# Pase del ticket #75132 a Medellín (medellin-test)

Lleva a `medellin-test` (`C:\JAKEMATE\BASE\MEDELLIN.FDB`) lo del change
`rg-emision-v2-recibo-caja-destino-impresion`: Emisión de Comprobante V2 muestra la factura y
también el Recibo de Caja, cada uno según el destino de impresión de su talonario. El desarrollador
corre los scripts **a mano**. No son de `db-scripts/`. Armado el 2026-11-27 contra `medellin-test`.

## Qué se actualiza

| Objeto | Medellín hoy | Qué cambia |
|---|---|---|
| Formulario `abm/emisioncomprobantev2` (1126613961), evento `FORM_SCRIPTS` (1030) | versión 13366 del 2026-10-07 | se le agregan `imprimirReporteServidor`, `entregarComprobanteSegunDestino` y la nueva `mostrarReporteComprobante` |
| `FORM_ONLOAD` (1000) | igual a DESARROLLO (mismo hash) | nada |
| `PROC_GET_FORMATO_COMPROBANTE` | versión anterior a la de DESARROLLO | se le agrega la salida `MOSTRAR` |

### FORM_SCRIPTS: Medellín + el cambio, sin el resto de DESARROLLO

La versión de Medellín (13366) es la de DESARROLLO antes del change (172579) **salvo una línea**:
DESARROLLO le pasa `P_COD_USUARIO` a `PROC_ASOC_PRESUPUESTO_RECLAMO`. Ese webservice existe solo
en Medellín (no en DESARROLLO) y en Medellín tiene 3 parámetros, sin `P_COD_USUARIO`. El script
lleva la versión de DESARROLLO (172593) **sin esa línea**: el resultado es la versión de Medellín más
el cambio del ticket y nada más.

- Comparación hecha por hash en bloques sobre la base: la única diferencia está en `asociarPresupuestoAReclamo`.
- El hash de `eventos/1126613961-FORM_SCRIPTS.js` coincide con la versión 172593 de DESARROLLO
  (169093 caracteres, hash `536308547246831453`).
- El resultado tiene 169047 caracteres y hash `934593818114423645` (consulta de verificación al
  final de `02-...sql`).

### SP: versión de Medellín + MOSTRAR

No se lleva la versión de DESARROLLO entera, que además trae `COD_CONFIGURACION` (Servicios Sociales
Paviotti), otra rama `PRJ_FUTURO`, reportes por defecto para Nota de pedido/Orden de compra y el
filtro `W.ACTIVO`/`P.ACTIVO`. Se toma la versión actual de Medellín y solo se le agrega `MOSTRAR`, igual
que en DESARROLLO.

**Algo raro que encontré en el SP actual de Medellín:** los literales con tilde (`'Nota de crédito'`,
`'Nota de débito'` y los dos mensajes de error) quedaron mal codificados (`crÃ©dito`). Eso pasa
cuando se compila desde un archivo UTF-8 con la conexión en ISO8859_1. Lo más probable es que hoy una
**Nota de crédito/débito** sin formato web en el talonario no tome `ReporteFacturaGenerico` y dé "sin
reporte". El script escribe esos literales bien (en hex `_ISO8859_1 x'..'`, verificado contra
`TIPOS_COMPROBANTES` de Medellín: 7 tipos coinciden), así que eso queda corregido.

## Dependencias: están todas

- **Webservices**: los 41 que usan los eventos existen y están activos en Medellín. Los que toca el
  change (`PROC_GET_FORMATO_COMPROBANTE`, `PROC_GET_TALONARIO_X_CODIGO`/`_JK3`,
  `PROC_GRABAR_CBTE_DESDE_SEMI`, `PROC_GET_FORMATO_IMP_X_COD_JK3`, `getMovFondosModelos`,
  `PROC_INS_MOV_FONDO_MODELO`) tienen el mismo ID y el mismo SQL que DESARROLLO.
  `PROC_GET_FORMATO_COMPROBANTE` hace `SELECT *`: devuelve `MOSTRAR` sin tocar el webservice.
- **Reportes**: `reporteReciboCaja`, `reporteReciboCaja_mex` (el del talonario 180), `ReporteFacturaGenerico` y
  `CR_ComprobanteFondo` existen.
- **API**: `stimulsoft/getreportpdf` (destino `Impresora`) es del servidor web, no de la base. Ya lo
  usa Ver Comprobantes.
- **Talonarios**: en Medellín no hay talonarios fiscales (destinos: `Pantalla`, `Impresora`, NULL),
  así que `MOSTRAR` siempre es 1. Los talonarios de cobro con uso desde junio son 180, 1129, 1147,
  1172 y 1173 (`Pantalla`) y 1155 (NULL): el recibo se va a abrir en pantalla.
- Firebird 3.0.11 y charset ISO8859_1, igual que DESARROLLO.

## Pasos

0. Backup de la base de testing.
1. `01-proc-get-formato-comprobante.sql`: el SP.
2. `02-form-scripts-emisioncomprobantev2.sql`: inserta la versión nueva de `FORM_SCRIPTS`. Si
   `FORM_SCRIPTS` de Medellín ya no es la versión 13366, aborta con un mensaje y no inserta nada.
   El código va en hex para que no dependa del charset del cliente; el texto legible está en
   `FORM_SCRIPTS-medellin.js`. Pesa unos 340 KB en una sola sentencia: usar un cliente que acepte
   sentencias largas (Firebird 3 admite hasta 10 MB; IBExpert o isql 3.x lo aceptan).
3. **Compilar el formulario 1126613961 en Medellín con la herramienta de JK3.** La web ejecuta el
   compilado (`PROCESOS_SISTEMAS.JAVASCRIPT`), no la tabla de eventos. Sin este paso no cambia nada.

Archivos ASCII puros: se pueden abrir con cualquier editor sin que se rompan los acentos.

### Corrección del 2026-11-27 (paso 3)

En testing, una factura de contado (talonario 1142, `E-0001-00242829`) abrió solo la factura,
aunque el SP devolvía bien el recibo del cobro (`reporteReciboCaja_mex`, `Pantalla`, `MOSTRAR = 1`).
Causa: con **modelo de movimiento de fondos** (`selMovFondoModelo`), `continuarMovimientoFondoInterno`
le pasaba al reporte la global `movFondo.COD_MOVIMIENTO_FONDO`, que en ese camino está vacía,
en vez de su parámetro `codMovFondo`. El camino del modal de Movimientos de Fondos sí funcionaba.

4. `03-fix-recibo-con-modelo.sql`: inserta la versión corregida sobre la del paso 2 (si la última
   versión de `FORM_SCRIPTS` no es la del paso 2, aborta sin insertar). Después, **compilar el
   formulario 1126613961** otra vez. `FORM_SCRIPTS-medellin.js` ya refleja la versión corregida.
   DESARROLLO quedó igual (versión 173143).

## Verificación en testing

- Factura de **contado**: tiene que abrirse la factura **y** el Recibo de Caja, y después "El
  proceso fue realizado con éxito". Fijarse si Chrome bloquea la segunda pestaña.
- Factura en **cuenta corriente**: solo la factura, como antes.
- Talonario de factura con destino `Impresora`: tiene que salir el diálogo de impresión.
- Reimprimir desde Ver Comprobantes / Ver Movimientos de Fondos: igual que antes.

## Rollback

`00-rollback.sql`: vuelve a insertar la versión 13366 de `FORM_SCRIPTS` como versión nueva (después
hay que compilar) y deja el SP sin `MOSTRAR`.
