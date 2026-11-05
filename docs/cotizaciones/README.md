# Cotizaciones de desarrollo

Esta carpeta guarda cotizaciones **para enviarle al cliente**: qué entendimos del pedido, qué vamos a
hacer, qué queda fuera y cuántas horas estimamos.

## Cuándo se usa

Cuando el cliente pide un desarrollo y hay que dimensionarlo antes de comprometerse. Puede partir de
una validación de alcance ya confirmada (`docs/validaciones-cliente/`), de un change de OpenSpec, de un
ticket o tarea JKmate, o directamente del pedido. Se genera con el skill `jkmate-client-quote`.

## Qué NO es esta carpeta

- No es el lugar para el desglose técnico interno (IDs de control, SPs, webservices): eso queda en la
  conversación o en el change de OpenSpec.
- No reemplaza a la validación de alcance: si el pedido todavía tiene ambigüedades grandes, primero va
  `docs/validaciones-cliente/`.
- No incluye precios ni condiciones comerciales salvo que el desarrollador los indique.

## Cómo nombrar los archivos

`<formulario-o-tema>-<breve-descripcion>.md`, todo en minúsculas y guiones. Si el pedido vino de un
ticket de soporte JKmate, anteponer el número: `<ticket>-<formulario>-<descripcion>.md`.

## Plantilla

Usar [`plantilla.md`](plantilla.md) como base para que todas las cotizaciones tengan el mismo formato.
La cotización va como anexo de un comprobante que ya trae fecha, referencia y datos del cliente: no
los repite, no lleva saludo final y no supera los **3000 caracteres**. Se imprime como texto plano:
sin tablas (las horas van en lista).
