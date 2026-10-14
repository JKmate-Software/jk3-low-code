# Cotización de desarrollo — Solicitud de renuncia de titularidad

**Fecha:** 2026-09-29 | **Referencia:** Ticket #74635

## Pedido recibido

> NECESITAMOS QUE EN JM3, MODULO VENTAS, CONSULTA GRAL POR CLIENTE, EN LA SOLAPA ESCANEOS, SE NOS
> PERMITA TAMBIEN QUE EN LOS CONTRATOS MAS VIEJOS PODAMOS VER EL PDF E IMPRIMIR EL MISMO, A FIN DE QUE
> SI HAY CAMBIO DE TITULARES LOS MISMOS PUEDAN FIRMAR LA ACTUALIZACION DEL CONTRATO. [...] TAMBIEN
> INCORPORAR UN FORMULARIO PARA GESTIONAR LA BAJA DE UN TITULAR EN CASO DE SER NECESARIO (NOSOTROS
> TENEMOS UN FORMATO).

## Lo que entendimos

En la entrevista con René se aclaró el pedido. Lo que necesitan es poder generar la **Solicitud de
Renuncia de Titularidad**, con el formato que nos enviaron, cuando uno o más titulares de una sepultura
quieren renunciar a sus derechos.

Hoy el sistema no tiene este documento. Se completa a mano y no queda registrado en ningún lado.

La solicitud es un paso previo a la baja del titular: primero se genera y se registra la solicitud, y
la baja efectiva se hace después en otro proceso, que exigirá que la solicitud exista. Cada documento
generado tiene que quedar guardado junto con el contrato, para poder reimprimirlo cuando haga falta, y
tiene que enviarse por mail al titular que renuncia.

## Qué vamos a hacer

1. **Registro de solicitudes:** cada solicitud generada queda registrada con su número, la fecha, el
   usuario que la generó, el contrato y el titular que renuncia.
2. **Formulario "Solicitud de renuncia de titularidad"** (en el menú de Ventas): el operador ingresa el
   número de propuesta, elige la sepultura (solo si la venta está confirmada) y ve la lista de titulares
   vigentes con su carácter. Puede seleccionar uno o varios.
3. **Documento de solicitud** con el formato de La Naturaleza. Los datos del solicitante son los del
   titular que renuncia, e incluye los datos de la sepultura, el número de propuesta, la fecha de
   adquisición y los titulares que quedan.
4. **Generación y archivo del PDF:** se genera una solicitud por cada titular seleccionado. El PDF queda
   guardado como documento del contrato y se puede ver e imprimir desde Consulta General por Cliente ›
   Escaneos.
5. **Envío por mail** del PDF al titular que renuncia. Si el titular no tiene mail cargado, el sistema
   avisa, pero la solicitud se genera igual.

## Fuera de alcance

- La baja efectiva del titular: es otro proceso, que va a exigir que exista la solicitud.
- La firma digital de la solicitud y el envío de links de firma por mail o WhatsApp.
- La impresión del contrato original en contratos antiguos.
- El envío por mail a los demás titulares, o por WhatsApp.
- Generar solicitudes para propuestas cuya venta todavía no está confirmada.

## Estimación de horas

| # | Trabajo | Horas |
|---|---|---|
| 1 | Registro de solicitudes | 1 |
| 2 | Formulario de solicitud de renuncia | 3 – 4 |
| 3 | Documento de solicitud con el formato del cliente | 2,5 – 3 |
| 4 | Generación y archivo del PDF | 2 – 3 |
| 5 | Envío por mail al titular que renuncia | 1,5 |
| — | Pruebas y puesta en producción | 2 |
| | **Total estimado** | **12 – 14,5** |

## Supuestos de la estimación

- El formato del documento es el que nos enviaron ("SOLICITUD DE RENUNCIA.pdf"), sin cambios de
  diseño posteriores.
- Se genera una solicitud por titular.
- El mail tiene un texto fijo, que acordamos antes de desarrollarlo, y usa el sistema de notificaciones
  que ya está configurado para su empresa.
- Se usa el mail que tiene cargado cada titular en su ficha de cliente.
- El espacio de almacenamiento de documentos escaneados ya está disponible y es el mismo que usan hoy.
- Los rangos de horas dependen de si se pueden reutilizar búsquedas y mecanismos de generación de PDF
  que ya existen en el sistema.

---

Quedamos a disposición para cualquier consulta. Con su conformidad, programamos el desarrollo.
