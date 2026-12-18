**Tarea JKmate:** #7293 -- Rediseñar reporte de cotización CRM como "Propuesta personalizada" (Jardín de la Paz - Asunción)
**Ticket JKmate:** #75525 -- Formato reporte de cotización CRM

## Why

Jardín de la Paz (Asunción) pidió que el PDF de cotización que recibe el prospecto deje de ser el resumen actual (Solicitante/Vendedor, características y "Resumen de Cotización" en dos páginas, con textos que se cortan a la derecha) y pase a un documento comercial de "Propuesta personalizada", según el docx adjunto al ticket. El PDF lo genera hoy `crm_cotizacion_valle_angeles` desde `abm/widget_envio_cotizacion_crm`, un reporte que también usa Valle de Ángeles, así que el diseño nuevo no puede reemplazarlo.

## What Changes

- Reporte Stimulsoft nuevo `crm_cotizacion_propuesta`, armado a partir de la v6 de `crm_cotizacion_valle_angeles` de la base de Jardín de la Paz (`COD_REPORTE_WEB_COD` 872), con el formato del docx:
  - encabezado "PROPUESTA PERSONALIZADA" con `COT-<año>-<COD_COTIZACION_MOV>`, destinatario, fecha de emisión y "Precio garantizado hasta" (fecha de la cotización + 14 días, inclusive);
  - plan con frase comercial fija y recuadro "SU CUOTA MENSUAL" con "Menos de Gs. X por día" (cuota / 30, redondeado hacia arriba a la centena) y la cantidad de cuotas;
  - "Todo lo que incluye su plan": el HTML de `PLANES_MOV.CARACTERISTICAS` tal como está cargado, en una sola columna;
  - "Su inversión": precio, descuento, precio de venta, reconocimiento y anticipo (solo si son mayores a 0), forma de pago, vencimiento de la 1.a cuota (`FECHA_PRIMER_PAGO`) y de la 2.a (según el detalle de la condición de venta); la 2.a se omite en contado o con la condición mal configurada;
  - pie con foto del asesor (`USUARIOS.FOTO_USUARIO`; logo si no tiene), nombre, email, WhatsApp y QR a WhatsApp (solo si el vendedor tiene `VENDEDOR.TELEFONO_MOVIL`); junto al nombre, el texto fijo "Asesor Previsor · Casa Central Asunción".
- SP nuevo `PROC_GET_COTIZ_PROPUESTA` y su webservice, como dataset adicional del reporte nuevo, con los datos que hoy no existen: número de cotización, validez, monto diario, vencimientos, móvil y link de WhatsApp, foto del asesor. `PROC_GET_COTIZACION_MOV` y `PROC_GET_COTIZ_REPORTE_PRODUCTO` no se tocan.
- Macro nueva `CRMREPCOTZ` (nombre del reporte de cotización a usar). El link de WhatsApp usa `VENDEDOR.TELEFONO_MOVIL` tal cual: el número tiene que estar cargado completo, con código de país.
- `verPDF()` de `abm/widget_envio_cotizacion_crm` usa el reporte de la macro `CRMREPCOTZ` y, si está vacía, sigue usando `crm_cotizacion_valle_angeles`. Los clientes sin la macro cargada no ven cambios.

## Capabilities

### New Capabilities
- `widget_envio_cotizacion_crm/propuesta-personalizada-cotizacion`: PDF de cotización con formato de propuesta comercial, elegido por configuración, con validez del precio, monto diario, vencimientos de cuotas y datos de contacto del asesor.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario afectado:** `abm/widget_envio_cotizacion_crm` (`COD_PROCESO_SISTEMA` 111741598): evento `FORM_SCRIPTS`, función `verPDF()`. Hoy no está montado en `JK3-ADA/Forms/`; en la central figura con "SOLICITUD APROBADA" y hay que tomarlo con `jkmate-form-checkout`.
- **Tools MCP:** `tomar_formulario_vcs`; edición del `.js` de `FORM_SCRIPTS` (evento existente) y `compilar_y_previsualizar`; `crear_reporte` y `modificar_json_reporte` para `crm_cotizacion_propuesta`; `crear_webservice_desde_procedure` (`PROC_GET_COTIZ_PROPUESTA`); `agregar_webservice_reporte` para sus 6 datasets; `linkear_reporte_formulario`.
- **Cambios de BD (DESARROLLO, vía `db-scripts/widget_envio_cotizacion_crm/pendientes/`):**
  - `01-macro-crmrepcotz.sql`: INSERT idempotente de la macro `CRMREPCOTZ`, vacía en DESARROLLO.
  - `02-proc-get-cotiz-propuesta.sql`: `CREATE OR ALTER PROCEDURE PROC_GET_COTIZ_PROPUESTA`, objeto nuevo.
  - Sin cambios de esquema (no hay tablas ni columnas nuevas).
- **Dependencias nuevas a declarar en `dependencias.json`:** reporte `crm_cotizacion_propuesta`. El formulario no llama al webservice `PROC_GET_COTIZ_PROPUESTA`: lo usa el reporte.
- **Consumidores de objetos existentes (`JKMT_DONDE_SE_USA`):**
  - `crm_cotizacion_valle_angeles`: único consumidor `abm/widget_envio_cotizacion_crm` (FORM_SCRIPTS). Riesgo BAJO: el reporte no se modifica y sigue siendo el valor por defecto de `verPDF()`.
  - No se modifican SPs, webservices ni browsers existentes.
- **Despliegue en Jardín de la Paz (fuera de `db-scripts/`, a cargo del desarrollador):**
  - cargar `CRMREPCOTZ = crm_cotizacion_propuesta`;
  - el cliente completa `VENDEDOR.TELEFONO_MOVIL` con código de país (hoy está en formato local, por
    ejemplo `0981308915`); mientras no lo haga, el QR abre un número inválido;
  - subir el reporte nuevo, el SP y su webservice junto con el formulario.
  - La versión de `FORM_SCRIPTS` que se despliega incluye la rama `crm_multicotiz_ss` que ya existe en DESARROLLO y no en Paraguay (ver design.md).
