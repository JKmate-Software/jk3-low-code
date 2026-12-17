**Tarea JKmate:** #7312 -- Ceros en nro. factura
**Ticket JKmate:** #75774 -- ERROR EN NUMERACION DE FACTURAS DE PROVEEDOR

## Why

En Plenitud, el número de la factura de proveedor dejó de completarse con ceros a la izquierda cuando
lleva letras (ej. `FEVE221` debería quedar `0FEVE221`). Es una regresión del change archivado
`2026-12-02-ap-ordenescompra-autocompletar-nro-comprobante`: la función común
`completarCerosNroComprobante` solo completa valores numéricos, y el blur que tenía `PRJ_PLENITUD`
completaba cualquier valor. Confirmado el 17/12/2026 en la web de producción de Plenitud: los números
solo con dígitos se completan, los alfanuméricos no. Los proveedores de Plenitud usan números con letras
de forma habitual (`0FEVE209`, `FE247191`, `0FE68599`, `RC151116`), así que un número sin ceros queda
distinto de los históricos y fuera de la búsqueda y del control de duplicados.

## What Changes

- En `abm/ordenescompra` (1002011537), cuando la base tiene `PRJ_PLENITUD`, el completado con ceros al
  perder el foco de `NRO_COMPROBANTE_EMPRESA_NROTALONARIO`, `NRO_COMPROBANTE_PUNTO_NROTALONARIO` y
  `NRO_COMPROBANTE_VALOR_NROTALONARIO` vuelve a aceptar valores alfanuméricos (largo 1-4-8).
- Vale en todas las modalidades del formulario en Plenitud (factura, NC, ND, orden de compra, nota de
  pedido y sin modalidad), como el blur de `PRJ_PLENITUD` anterior al 02/12.
- **No** se vuelve a truncar: un valor más largo que el destino queda igual (decisión del change del
  02/12, que se mantiene).
- El resto de las ramas (Honduras, Santa Rosa, Paraguay, Ecuador y el resto) no cambian: siguen
  completando solo valores numéricos.

Fuera de alcance:
- Corregir facturas ya cargadas sin ceros en producción de Plenitud desde el despliegue. Se deja una
  revisión post-despliegue (tasks, sección 5); si aparecen, la corrección de datos se coordina aparte
  con el cliente.

## Capabilities

### New Capabilities
<!-- ninguna -->

### Modified Capabilities
- `ordenescompra/autocompletar-numero-comprobante`: el requisito "Valores que no se completan" deja de
  incluir los alfanuméricos en Plenitud, y se agrega el completado de números alfanuméricos para esa
  rama.

## Impact

- **Código/formulario afectado:**
  `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js`, funciones
  `obtenerLargosNroComprobante()` y `completarCerosNroComprobante()`. Alcanza a los alias de Plenitud
  que abren este formulario: "Factura proveedor" (`abm/facturaproveedor`, 111161068), "Nota de
  crédito", "Nota de debito", "Nota de pedido" y "ordenes de compra". El formulario es compartido por
  varios clientes; fuera de `PRJ_PLENITUD` el comportamiento no cambia.
- **Tools MCP:** ninguna de estructura. Edición del `.js` del evento SCRIPTS existente +
  `compilar_y_previsualizar`.
- **Base de datos:** sin cambios de esquema. Sin scripts en `db-scripts/`.
- **Dependencias:** ninguna nueva.
- **Coordinación:** el `FORM_SCRIPTS.js` de DESARROLLO incluye el change abierto
  `amo-ticket-75203-cai-honduras-factura-proveedor` (CAI Honduras, solo falta su prueba 3.2). Enviar el
  formulario a la central publica también ese código; revisarlo antes del envío (tasks, 5.1).
