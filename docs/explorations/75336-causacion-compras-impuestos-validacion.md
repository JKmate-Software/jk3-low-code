# Validación de ticket #75336 — Causación en circuito de compras error de impuestos

**Veredicto:** Falta información

**Cliente:** Fundación Pía Autónoma Cementerios Campos de Paz (contacto: Milton Ramirez) · **Proceso:**
Factura proveedor (`111161068`) · **Agenda:** reunión 2026-11-13 14:30 (soporte pidió "una reunión
para ver lo que pasa"), reagendada el 2026-11-18 para **2026-11-26 11:30**.

## Pedido literal
> En el momento de realizar una factura de proveedores, se presentan tres novedades; no refresca la
> pagina al finalizar una causación para crear una nueva, no muestra la ventana emergente confirmando
> los impuestos correspondientes aplicados a la factura y no aplica el impuesto Rete IVA.

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Revisar tres fallas al causar una factura de proveedor: (1) no se limpia la pantalla al terminar, (2) no aparece la ventana que confirma los impuestos aplicados, (3) no se aplica Rete IVA. |
| **Solución implícita** | No pide una solución: reporta un error. Supone que el comportamiento anterior era otro ("no refresca", "no muestra"), pero no dice desde cuándo. |
| **Objetivo / necesidad** | Causar facturas de proveedor en serie con las retenciones correctas (en especial Rete IVA) y poder verificarlas antes de cerrar cada una. |
| **Contexto y motivo** | Sin datos: no indica factura/proveedor de ejemplo, desde cuándo pasa, si es con todos los proveedores ni si hubo cambios recientes (versión, configuración de impuestos, terceros). Sin adjuntos. |
| **Reglas o restricciones citadas** | Implícita: que la factura debería llevar Rete IVA. No dice por qué (régimen del proveedor, tipo de concepto, base mínima). |
| **Apertura** | No. |

## Señales de alerta

- **Reporta un error, pero puede ser otra interpretación**: en Colombia el Rete IVA depende de la
  configuración (comprador agente retenedor, régimen del proveedor responsable de IVA, concepto con
  IVA, base mínima). Que no se aplique puede ser configuración del proveedor/concepto y no un fallo del
  formulario. Hay que recalcularlo con una factura concreta.
- **Tres síntomas que pueden ser una sola causa (señal nueva, deducida)**: la ventana de confirmación
  de impuestos y el refresco de la pantalla ocurren uno detrás del otro al guardar. Si algo falla en
  ese paso (un error de JS o del webservice que calcula/muestra las retenciones), se cortan los dos, y
  el Rete IVA tampoco se ve. Antes de tratar tres bugs, reproducir con la consola abierta.
- **Toca datos con impacto contable**: las facturas ya causadas sin Rete IVA quedaron con la retención
  y el asiento mal. Además de corregir, hay que decidir qué hacer con lo ya causado (nota, reversión,
  ajuste manual).
- **La solución puede cambiar el comportamiento para todos**: "Factura proveedor" es un alias de
  `abm/ordenescompra` (`1002011537`, "ordenes de compra") con `MODALIDAD=FACTURACIONPROVEEDORES`. Un
  cambio en sus eventos afecta también a Órdenes de compra y a otros clientes que comparten el
  formulario.

## Verificación en el sistema

- Constatado en DESARROLLO: `111161068` "Factura proveedor" es alias de `1002011537` (`abm/ordenescompra`,
  "ordenes de compra"), con `PARAMETROS_ALIAS = MODALIDAD=FACTURACIONPROVEEDORES`.
- El formulario `1002011537` **no está montado** en `JK3-ADA/Forms/` de esta instancia: no se leyó su
  `AGENTS.md` ni los eventos de guardado/ventana de impuestos.
- No hay base de testing de Campos de Paz en `firebird-clientes`: no se pudo ver la factura, la
  configuración del proveedor ni la de Rete IVA del cliente.
- Sin verificar: si hubo pase de versión reciente del formulario o de los SP de retenciones en el
  cliente (sería la explicación más simple de "antes andaba").

## Alternativas

| Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|
| Lo pedido tal cual: corregir los tres puntos en el formulario | Si es un bug real del guardado, los tres | Tocar a ciegas un formulario compartido con Órdenes de compra; si la causa es configuración, el cambio no sirve o fuerza Rete IVA donde no corresponde | Todos los clientes con Factura proveedor / Órdenes de compra |
| Sin desarrollo: revisar configuración de Rete IVA (comprador agente retenedor, régimen del proveedor, concepto, base mínima) | El punto 3 si es configuración | Ninguno; si es eso, solo soporte | Solo el cliente |
| **Recomendada**: reproducir en la reunión con una factura concreta (consola del navegador abierta), separar error de pantalla vs. configuración, y recién ahí decidir desarrollo o soporte | Identifica si es una causa única; da la factura para recalcular el Rete IVA esperado | Requiere que el cliente comparta pantalla y un caso | — |

## Mensaje al cliente

> Hola Milton. Entendemos que al causar facturas de proveedor necesitan que cada factura quede con sus
> retenciones correctas, incluido el Rete IVA, poder verlas en la ventana de confirmación y que la
> pantalla quede lista para cargar la siguiente.
>
> Los tres puntos que mencionan probablemente estén relacionados: la ventana de impuestos y la
> limpieza de la pantalla ocurren en el mismo momento al guardar, así que queremos verlo en vivo en la
> reunión de hoy antes de tocar nada. Para aprovecharla, ¿nos podrían tener a mano lo siguiente?
>
> 1. Una factura de proveedor reciente donde debería haberse aplicado Rete IVA y no se aplicó
>    (proveedor, número y fecha).
> 2. ¿Desde cuándo lo notan? ¿Antes la ventana de impuestos y el Rete IVA funcionaban bien?
> 3. ¿Pasa con todos los proveedores o solo con algunos (por ejemplo, según su régimen de IVA)?
> 4. ¿Ya causaron facturas sin el Rete IVA que haya que corregir?
>
> Muchas gracias.

## Pendiente

- Revisión 2026-11-26: el ticket no tiene novedades del cliente desde la apertura ni notas de la
  reunión del 13/11; solo se reagendó para el 2026-11-26 11:30. El borrador de mensaje no se publicó.
  Re-constatado en DESARROLLO: `111161068` (`abm/facturaproveedor`) sigue siendo alias de `1002011537`
  con `MODALIDAD=FACTURACIONPROVEEDORES`; `1002011537` sigue sin montar.
- Respuestas del cliente (en la reunión 2026-11-26 11:30, Roberto Gomez): factura de ejemplo, desde
  cuándo, alcance por proveedor, facturas ya causadas a corregir.
- En la reunión: reproducir con la consola del navegador abierta y capturar el error (si lo hay) al
  guardar.
- Con la factura: recalcular el Rete IVA esperado (base, tarifa, régimen del proveedor y del
  comprador) y compararlo con lo aplicado.
- Si apunta a desarrollo: montar `1002011537` (Órdenes de compra) en la instancia y seguir con
  `jkmate-explore`, teniendo en cuenta que el formulario es compartido.
