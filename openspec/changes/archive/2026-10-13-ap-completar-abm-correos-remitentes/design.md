# Design

## Context

`abm/correos_remitentes` (`111741708`) usa la plantilla ABM 1 sobre `CORREOS_REMITENTES`, y hoy está
vacío: no tiene controles, eventos ni dependencias. En esta plantilla, el ABM de referencia
`abm/plantillas_notificaciones` (`1000010210`) enlaza cada control a su columna con la propiedad
`CAMPO`, y la plantilla resuelve el alta, la modificación y la clave del registro.

La tabla tiene 18 columnas. La PK `COD_CORREO` la asigna el trigger `CRE_CORREOS_REMITENTES`
(`BEFORE INSERT`, `GEN_CORREOS_REMITENTES` + `CONTROLAR_GENERADOR`). `DESCRIPCION` es `NOT NULL`.
Hay 5 registros en DESARROLLO.

## Goals / Non-Goals

**Goals:**
- Un control por columna editable, con el tipo de control acorde al tipo de dato.
- Contraseñas enmascaradas en pantalla.

**Non-Goals:**
- Cifrar las contraseñas en la base o cambiar cómo las lee `PROC_GET_CORREO_REMITENTE`.
- Validar coherencia entre opciones (p. ej. puerto vs. SSL/TLS) o probar la conexión SMTP.
- Eventos JS: no hacen falta para un ABM plano.

## Decisions

### Agrupación en tres PANEL, sin solapas
Se usan tres `PANEL` (`col-md-12`) en la raíz: **Datos generales**, **Servidor SMTP** y
**Autenticación**, con la observación en el panel de datos generales.
*Alternativa*: `TABCONTAINER`/`TABPANEL`, como `plantillas_notificaciones`. Se descarta porque son
pocos campos: se ven todos sin clics extra y el smoke genérico de Playwright llega a todos los
controles sin un spec puntual.

### Mapeo campo → control

Para todos los controles: `CAMPO` igual a `ID` igual a la columna. El ancho va por `RESPONSIVE`
(`columnasBootstrap`). La longitud máxima (`LONGITUD`) es la de la columna.

| Panel | Columna | Título | tipoControl | Ancho | Extra |
|---|---|---|---|---|---|
| Datos generales | `DESCRIPCION` | Descripción | `TEXT` | `col-md-6` | `REQUERIDO: 1`, `LONGITUD: 100` |
| Datos generales | `EMAIL_ORIGEN` | Email de origen | `TEXT` | `col-md-4` | `LONGITUD: 150` |
| Datos generales | `ACTIVO` | Activo | `CHECK` | `col-md-2` | |
| Datos generales | `ENVIO_SMTP_HABILITADO` | Envío SMTP habilitado | `CHECK` | `col-md-3` | |
| Datos generales | `MOSTRAR_MSJ_ERROR_EMAIL` | Mostrar mensaje de error de email | `CHECK` | `col-md-3` | |
| Datos generales | `FILAS_PAGINACION` | Filas por paginación | `INPUT INT` | `col-md-3` | |
| Datos generales | `OBSERVACION` | Observación | `TEXTAREA` | `col-md-12` | |
| Servidor SMTP | `SMTP_HOST` | Servidor SMTP | `TEXT` | `col-md-4` | `LONGITUD: 150` |
| Servidor SMTP | `SMTP_PORT` | Puerto | `INPUT INT` | `col-md-2` | |
| Servidor SMTP | `SMTP_USUARIO` | Usuario SMTP | `TEXT` | `col-md-3` | `LONGITUD: 100` |
| Servidor SMTP | `SMTP_USUARIO_PASSWORD` | Contraseña SMTP | `INPUT PASSWORD` | `col-md-3` | `LONGITUD: 100` |
| Servidor SMTP | `SMTP_ENCRIP_SSL_TSL` | Protocolo de encriptación | `TEXT` | `col-md-2` | `LONGITUD: 10`, `PLACEHOLDER: "TLSv1"` |
| Servidor SMTP | `REQUIERE_SSL` | Requiere SSL | `CHECK` | `col-md-2` | |
| Servidor SMTP | `REQUIERE_TSL` | Requiere TLS | `CHECK` | `col-md-2` | |
| Autenticación | `SMTP_REQUIERE_AUTENT` | Requiere autenticación | `CHECK` | `col-md-3` | |
| Autenticación | `SMTP_USUARIO_AUTENT` | Usuario de autenticación | `TEXT` | `col-md-4` | `LONGITUD: 150` |
| Autenticación | `SMTP_PASSWORD_AUTENT` | Contraseña de autenticación | `INPUT PASSWORD` | `col-md-4` | `LONGITUD: 100` |

### `SMTP_ENCRIP_SSL_TSL` como texto libre
No hay dominio cargado (`PROC_GET_DOMINIO('SMTP_ENCRIP_SSL_TSL')` vuelve vacío), y los 5 registros
usan `TLSv1`. Un `SELECT` con opciones fijas inventaría una lista que no está modelada en ningún
lado, así que queda `TEXT` con `LONGITUD: 10` y el placeholder del valor habitual.

### Sin control para `COD_CORREO`
La clave la genera el trigger y la maneja la plantilla ABM. Un `INPUT TEXT` editable permitiría
pisarla. En `plantillas_notificaciones`, mostrar el código obligó a sumar un `STATIC` más un
`FORM_ONLOADRECORD`; acá no se pide mostrarlo, así que no se agrega.

## Risks / Trade-offs

- [Contraseñas en texto plano en la tabla; el enmascarado es solo visual (el valor viaja al
  navegador)] → Situación previa y fuera de alcance; queda señalada en `proposal.md` (Impact). Al
  probar no se escriben contraseñas reales: se usan registros de prueba con valores ficticios.
- [Que la plantilla ABM no resuelva la clave sin un control de `COD_CORREO` y la edición inserte un
  registro nuevo] → Lo cubre el escenario "Modificación de un remitente" en la verificación de la
  task 3.2. Si falla, se reabre el diseño (no se parchea sobre la marcha).
- [`CHECK` sobre un `NULL` existente] → Se lee como destildado y graba `0` al guardar. Es aceptable:
  `NULL` y `0` significan lo mismo para estos indicadores.
