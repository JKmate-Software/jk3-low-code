**Tarea JKmate:** #6713 -- Agregar columnas Sala/Localidad y datos de cliente en grilla de encuestas de conformidad

## Why

La grilla `gridEncuestasConfServ` de `abm/encuestas_conf_ser_fut` (usada por FUTURO S.A. para
ubicar servicios de sepelio cerrados antes de hacer el seguimiento de la encuesta de conformidad)
no muestra ni la Sala/Localidad donde se prestó el servicio ni los datos de contacto del cliente
del servicio. Para hacer el seguimiento telefónico de la encuesta, el usuario hoy tiene que abrir
cada servicio individualmente para ver quién es el cliente y cómo contactarlo, en vez de verlo de
un vistazo en el listado.

## What Changes

- Extender `PROC_GET_ENCUESTAS_CONF_SER_FUT` para que devuelva, además de las columnas actuales,
  el nombre de la Sala (`SALAS_SEPELIO.NOMBRE`), el nombre de la Localidad de esa sala
  (`LOCALIDADES.NOMBRE` vía `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`), y el nombre y teléfono del
  cliente del servicio (`CLIENTES.NOMBRE` / `CLIENTES.TELEFONO` vía `SERVICIO_SEPELIO.COD_CLIENTE`).
- Agregar a `gridEncuestasConfServ` una columna "Sala" cuya celda muestra la Sala y, debajo, la
  Localidad en texto atenuado (solo si hay Localidad cargada).
- Agregar a `gridEncuestasConfServ` una columna "Cliente del Servicio" cuya celda muestra el nombre
  del cliente y, debajo, su teléfono.
- No se modifican los filtros de búsqueda ni las columnas/acciones existentes (Código, Fallecido,
  Fecha de Cierre, botón Servicio).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `encuestas_conf_ser_fut/consulta-servicios-sepelio`: el requirement "Columnas del listado" pasa
  a incluir Sala/Localidad y Cliente del Servicio (nombre + teléfono) entre los datos que cada fila
  de `gridEncuestasConfServ` debe mostrar.

## Impact

- **Formulario:** `JK3-ADA/Forms/1125813956-encuestasConfSerFut/` (`abm/encuestas_conf_ser_fut`) --
  grilla `gridEncuestasConfServ` (`COD_PROCESO_SISTEMA_CONTROL` 11258284).
- **Tools MCP:** `agregar_columna_grilla` (x2, Sala y Cliente del Servicio) +
  `crear_evento_columna_grilla`/edición de `.js` existente para el `ONPINTARCELDA` que arma el
  HTML de dos líneas en cada celda nueva, siguiendo el patrón de
  `formatearEntidadOrigenConLocalidad` provisto por el desarrollador. Protocolo de compilación
  (`compilar_y_previsualizar`) obligatorio después de los cambios de estructura.
- **Cambios de BD:** `ALTER PROCEDURE PROC_GET_ENCUESTAS_CONF_SER_FUT` (agrega columnas de salida;
  no cambia parámetros de entrada ni quita columnas existentes). Script completo en
  `db-scripts/encuestas_conf_ser_fut/pendientes/`, con el estado previo del procedure respaldado en
  `rollback/` antes de aplicar (es un `ALTER` sobre un objeto existente).
- **Dependencias nuevas a declarar:** ninguna -- `PROC_GET_ENCUESTAS_CONF_SER_FUT` ya está linkeado
  en `dependencias/dependencias.json`; solo cambia su definición, no se agrega un webservice nuevo.
- **Consumidores existentes (`JKMT_DONDE_SE_USA`):** único consumidor es `abm/encuestasConfSerFut`
  (evento `FORM_SCRIPTS`) -- el mismo formulario de este change. Riesgo BAJO: el cambio solo agrega
  campos de resultado, no quita ni renombra los existentes ni toca los parámetros de entrada.
