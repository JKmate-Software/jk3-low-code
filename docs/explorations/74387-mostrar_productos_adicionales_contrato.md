# Ticket 74387 — Mostrar productos adicionales en Contratos Agregados

## Contexto del ticket

> Necesitamos que se muestren datos actualizados del contrato en el form contratos agregados,
> cuando se realiza un agregado de producto adicional a la persona que ya es adherente no
> muestra los montos actualizados ni especifica que no fue un agregado de adherentes sino de
> productos adicionales, por ejemplo de adicionales de cremación.

El ticket #74387 no se encontró cargado en JKmate (detalle e historial vinieron vacíos); esta
exploración se hizo directamente sobre el texto del reclamo.

## Formulario afectado

`100841137-modificarcontratos` (ABM Modificar Contratos).

## Diagnóstico

El formulario tiene dos flujos de alta distintos sobre un mismo contrato, con webservices y
paneles propios:

| Flujo | Panel / control | Webservice de alta | Origen de datos disponibles |
|---|---|---|---|
| Alta de **adherente** | `panelBeneficiarios` (100841716) → grid `GRILLABENEFICIARIOS` (100841717) | `ws_crm_agregar_beneficiario` / `ws_crm_agregar_beneficiario_vss` | — |
| Alta de **producto/plan adicional** (ej. cremación) | `panelPlanesInd` "Planes adicionales por persona" (100841737) / `panelPlanesGrupal` "Planes adicionales grupales" (100841755) | `ws_crm_agregar_plan_grupal_a_contrato`, alimentado por `getPlanesAdicIndDisp` / `ws_crm_listar_planes_grupales_adicionales_disponib` | `PLAN_SERVICIOS_SOCIALES.ES_ADICIONAL` (flag que distingue adherente vs. adicional) y `PLAN_SERVICIOS_SOCIALES.DESCRIPCION` (nombre del producto, ej. "Cremación"), enlazados vía `CONFIG_CUOTA_PER_CLIENTES.COD_PLAN_SERVICIO` |

Elementos de UI que participan en ambos flujos pero están nombrados/ubicados pensando solo en
adherentes:

- `span#montocotizacion` ("Su cotización: …") — total consolidado del contrato.
- HTMLBOX `divMensajeBeneficiarios` (100846316), dentro de `panelBeneficiarios` — cartel de
  confirmación posterior al alta.

Todo indica que ese mismo total y ese mismo cartel se reutilizan para cualquier alta sin
diferenciar qué flujo la disparó. Consecuencia directa, y que coincide exactamente con lo
reportado en el ticket:

1. Al agregar un producto adicional a alguien que ya es adherente, el monto mostrado no se
   recalcula (queda con el valor previo al alta).
2. El mensaje de confirmación no aclara que lo agregado fue un producto adicional y no un nuevo
   adherente.

`obtener_estado_formulario` solo expone metadata de controles y dos eventos de formulario
(`FORM_ONLOAD`); la lógica real que arma el mensaje y decide si refresca el total vive en el
código cliente del formulario (archivo del pedido), que no se llegó a inspeccionar en esta
exploración.

## Solución propuesta

1. **Refresco de montos**: tras un alta exitosa de producto adicional (grupal o individual),
   volver a invocar el webservice que trae los datos actualizados del contrato
   (`ws_crm_mostrar_datos_contrato_tmp` / `ws_crm_mostrar_datos_contrato_ss`, según corresponda) y
   refrescar `span#montocotizacion` — el mismo refresco que ya debería dispararse tras un alta de
   adherente.
2. **Mensaje diferenciado**: separar o parametrizar el cartel de confirmación para que indique
   explícitamente el tipo de alta:
   - "Se agregó el adherente `<nombre>`" cuando el alta es sobre `GRILLABENEFICIARIOS`.
   - "Se agregó el producto adicional `<descripción del plan>`" (ej. "Cremación") cuando el alta
     proviene de `panelPlanesInd` / `panelPlanesGrupal`, usando `PLAN_SERVICIOS_SOCIALES.DESCRIPCION`
     como fuente del texto en vez de un string genérico fijo.
3. Confirmar con el código fuente si el webservice de alta de plan adicional ya devuelve la
   descripción del plan en su respuesta (evitando una llamada extra) o si hace falta pedirla.

## Próximos pasos

- Inspeccionar el código cliente (pedido) del formulario 100841137 para confirmar el/los
  evento(s) exactos que disparan el mensaje y el refresco de monto, y si hoy comparten función
  con el de "agregar beneficiario".
- Si se confirma el diagnóstico, crear change de OpenSpec (`ticket-74387-<slug>`) con
  proposal/design/specs/tasks.
- Evaluar cargar una tarea de desarrollo (`crear-tarea-dev`) una vez definido el alcance.
