**Tarea JKmate:** #7253 -- Ticket 75685 - La Naturaleza: formulario Solicitud de renuncia de titularidad (PDF en Escaneos + mail)
**Ticket JKmate:** #75685 -- GENERAR PDF PARA CONTRATOS VIEJOS (La Naturaleza: solicitud de renuncia de titularidad)

## Why

En La Naturaleza, cuando un titular renuncia a sus derechos sobre una sepultura, la "Solicitud de
Renuncia de Titularidad" se completa a mano y no queda registrada en el sistema. El cliente aprobó
el 2026-12-10 (presupuesto P-0001-00000212) el pedido normalizado del ticket: generar esa solicitud
con su formato, guardarla junto al contrato y enviarla por mail al titular que renuncia. Análisis
previo: `docs/explorations/75685-solicitud-renuncia-titularidad-validacion.md`.

## What Changes

- Formulario nuevo **`abm/solicitud_renuncia_titular`** ("Solicitud de renuncia de titularidad"),
  en el menú Ventas:
  - se ingresa el N° de propuesta;
  - se elige uno de sus contratos vigentes (venta confirmada), sean contratos viejos o nuevos;
  - se seleccionan uno o varios titulares vigentes, cada uno con su carácter.
- Registro de cada solicitud (una por titular seleccionado) en una tabla nueva, con número propio,
  fecha y hora, usuario, contrato, propuesta, titular y carácter.
- Reporte nuevo con el formato del cliente (`workspace/75685/SOLICITUD DE RENUNCIA 1.pdf`):
  - el solicitante es el titular que renuncia;
  - incluye los datos de la sepultura, el N° de propuesta y la fecha de adquisición;
  - lista los titulares vigentes al generar la solicitud.
- El PDF se genera y se sube con el mismo mecanismo que `abm/crm_adjuntar_archivos`. Queda como
  documento del contrato en `CONTRATOS_ESCANEOS`, con un tipo de documento nuevo, y se ve en
  Consulta General de Cliente › Escaneos.
- Mail con el PDF al titular que renuncia, programado con el motor de notificaciones (plantilla
  nueva). Si el titular no tiene mail, se avisa y la solicitud se genera igual.

Fuera de alcance (según el pedido normalizado aprobado):
- la baja efectiva del titular, que es otro proceso;
- la firma digital y los links de firma;
- la impresión del contrato original en contratos antiguos;
- el envío a los demás titulares o por WhatsApp;
- las propuestas sin venta confirmada;
- la validación de deuda, que pertenece a la baja efectiva.

## Capabilities

### New Capabilities
- `solicitud_renuncia_titular/solicitud-renuncia-titularidad`: generación, registro, archivo y
  envío por mail de la Solicitud de renuncia de titularidad de una sepultura.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario:** nuevo, `abm/solicitud_renuncia_titular`, en el menú Ventas. Lo crea el
  desarrollador con `jkmate-form-catalogo` (crear formulario común) y queda montado en
  `JK3-ADA/Forms/<cod>-solicitud_renuncia_titular/`. No se agrega ningún botón en Consulta General
  de Cliente (1002011519).
- **Tools MCP:**
  - `crear_control`, `agregar_columna_grilla`, `crear_evento_formulario` y `crear_evento_control`;
  - `crear_webservice_desde_procedure`;
  - `crear_reporte`, `agregar_webservice_reporte`, `modificar_json_reporte` y
    `linkear_reporte_formulario`;
  - `compilar_y_previsualizar`.
- **Base de datos (objetos nuevos; no se modifica ninguno existente):**
  - tabla `SOLICITUDES_RENUNCIA_TITULAR` + generador `GEN_SOLICITUDES_RENUNCIA_TIT`;
  - SPs `PROC_LIST_CONTRATOS_RENUNCIA`, `PROC_LIST_TITULARES_RENUNCIA`,
    `PROC_INS_SOLICITUD_RENUNCIA`, `PROC_UPD_PDF_SOLIC_RENUNCIA`, `PROC_GET_SOLICITUD_RENUNCIA` y
    `PROC_LIST_TIT_SOLIC_RENUNCIA`;
  - `INSERT` de catálogo en `TIPOS_DOCUMENTOS_ESCANEOS` ("SOLICITUD RENUNCIA TITULARIDAD") y en
    `PLANTILLAS_NOTIFICACIONES` (evento `SOLRENUNCIATIT`).

  Scripts en `db-scripts/solicitud_renuncia_titular/pendientes/`.
- **Dependencias nuevas a declarar en `dependencias.json`:**
  - los webservices de los 6 SPs nuevos;
  - el reporte `reporteSolicitudRenunciaTitular`.
- **Uso indirecto, sin modificar:**
  - `PROC_ESCANEOS_CLIENTES` ya lista `CONTRATOS_ESCANEOS`, así que el PDF aparece en Escaneos;
  - el controlador `archivos/recibirarchivobase64` de la web API, para subir el PDF.
- **Clientes:** solo La Naturaleza usa el formulario. Los scripts se aplican en DESARROLLO; el pase
  a La Naturaleza va por el circuito habitual de migraciones.
- **Trabajo de desarrollo:** la tarea #7253 reemplaza a la #6197, que tenía la especificación técnica
  original pero quedó asociada al ticket #74635 (cancelado).
