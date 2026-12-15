**Tarea JKmate:** #6358 -- Corregir PROC_DATOS_COMPROBANTE_JK3 - prioridad comprobante vs cliente sin mezclar datos

## Why

`PROC_DATOS_COMPROBANTE_JK3` siempre arma los datos de facturación (nombre/razón social, CUIT,
nro. de documento, dirección, localidad, teléfono) leyendo la tabla `CLIENTES` vía `COD_CLIENTE`,
ignorando por completo los campos propios que tiene `COMPROBANTES` (`CLIENTE`, `CUIT`, `CUIT2`,
`DNI`, `NRO_DOCUMENTO`, `DIRECCION`, `LOCALIDAD`, `EMAIL`, `TELEFONO`, etc.). Esos campos existen
justamente para poder facturar a nombre de una persona que no está cargada como cliente en el
sistema, pero `COD_CLIENTE` sigue apuntando a otro cliente (por ejemplo uno "genérico"), por lo que
hoy el comprobante puede terminar mostrando datos de facturación que no corresponden a la persona
real facturada.

## What Changes

- En `PROC_DATOS_COMPROBANTE_JK3`, para el bloque de datos de facturación (nombre/razón social,
  nro. de documento, CUIT, dirección, localidad, teléfono, email), priorizar los datos propios del
  comprobante (`COMPROBANTES`) por sobre los del cliente (`CLIENTES` vía `COD_CLIENTE`) cuando el
  comprobante los tenga cargados.
- La decisión de origen se toma en bloque: si el comprobante tiene sus datos propios cargados, se
  usan TODOS desde `COMPROBANTES`; si no, se usan TODOS desde `CLIENTES` (vía `COD_CLIENTE`) tal
  como hoy. Nunca se combinan campos de ambas fuentes dentro del mismo comprobante.
- Firma del procedure (parámetros de entrada y columnas de salida) no cambia.

## Capabilities

### New Capabilities
- `comprobantes/prioridad-datos-facturacion-comprobante`: regla de precedencia entre los datos de
  facturación propios del comprobante y los del cliente referenciado, para no mezclar fuentes.

### Modified Capabilities
(ninguna — no hay spec existente para este procedure)

## Impact

- **Procedure modificado**: `PROC_DATOS_COMPROBANTE_JK3` (Firebird). Misma firma (parámetros de
  entrada `PCOD_TALONARIO_ENT`, `PNRO_COMPROBANTE_ENT`; mismas columnas de salida) — solo cambia la
  lógica interna del bloque que arma `CLIENTE`, `CUIT_CLIENTE`, `NRO_DOCUMENTO`,
  `DIRECCION_CLIENTE`, `LOCALIDAD_CLIENTE`, `TELEFONO_CLIENTE`.
- **Sin cambios de esquema** (no se agregan/quitan/renombran tablas, columnas ni constraints).
- **Consumidores detectados vía `JKMT_DONDE_SE_USA('PROC_DATOS_COMPROBANTE_JK3', NULL, NULL, NULL)`**
  (búsqueda de texto sobre JS de eventos — evidencia fuerte, no dependencia estructural garantizada):
  - `WEBSERVICE getDatosComprobantesJK3` -- riesgo **MEDIO**: misma firma, solo cambia de dónde
    sale cada dato de facturación cuando el comprobante tiene datos propios cargados.
  - `REPORTE cuponesPlenitud` -- riesgo **MEDIO**: idem, el reporte recibirá los mismos campos
    pero con el dato de facturación correcto cuando el comprobante tenga datos propios.
  - Ninguno de los dos está montado en esta instancia (`JK3-ADA/Reportes` y `JK3-ADA/Forms` no
    tienen checkout local relacionado), así que no se pudo inspeccionar su JS directamente — la
    verificación de que ambos solo leen estos campos por nombre (sin asumir siempre-cliente) queda
    para la fase de implementación/pruebas.
- **No hay un formulario Low-Code dueño de este cambio** (la tarea no trae `COD_PROCESO_SISTEMA` /
  `PROCESO` asociado): el procedure es consumido por un webservice y un reporte, no por un form
  montado. La carpeta `db-scripts/<NombreFormulario>/` de este change queda **pendiente de definir
  con el desarrollador** (ver tasks.md) en vez de asumida.
- **Dependencias**: ninguna nueva a declarar en `dependencias.json` (no se toca ningún formulario).
