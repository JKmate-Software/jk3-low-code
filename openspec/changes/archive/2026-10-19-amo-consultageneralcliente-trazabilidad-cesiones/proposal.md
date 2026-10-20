**Tarea JKmate:** #6354 -- Consulta general de clientes: grilla de trazabilidad de cesiones de derechos (Tepic)
**Ticket JKmate:** #71796 -- Trazabilidad Cesión de derechos

## Why

Tepic (Jardines de San Juan - Dutesa) necesita saber, desde la consulta general de clientes, si un contrato
llegó al cliente por una cesión de derechos, quién era el titular anterior y en qué fecha se cedió. Hoy
`abm/consultageneralcliente` solo muestra los contratos vigentes del cliente (`GRILLAHOJA2`, webservice
`contratosClientesPar` → `PROC_CONTRATOS_CLIENTES_PAR`) y no deja rastro de las cesiones, aunque el dato ya
existe en `HIST_CONTRATOS_CLIENTES` + `MOTIVOS_CAMBIOS_TITULARES`. Presupuesto de 4 hs aprobado por Dutesa el
02/03/2026.

## What Changes

- Panel nuevo "Cesiones de derechos" en la solapa "Datos Generales" de `abm/consultageneralcliente`, entre
  el panel `10020273` "Propuesta, Parcelas" (que contiene `GRILLAHOJA2`) y el panel `10020274`
  "Mantenimientos, Afiliaciones, Creditos", con una grilla nueva `GRILLA_CESIONES` (SELGRID).
- `GRILLA_CESIONES` muestra la cadena completa de cesiones de derechos de cada contrato en el que el cliente
  consultado fue cedente o receptor: contrato, nro. de trámite, fecha de cesión, cedente, receptor, rol del
  cliente consultado en cada eslabón (`Cedente` / `Receptor` / `-`) y motivo.
- Una cesión es un trámite cuyas filas de `HIST_CONTRATOS_CLIENTES` tienen un motivo con
  `MOTIVOS_CAMBIOS_TITULARES.ES_TRANFERENCIA_CONTRATO = 1` (criterio del equipo de desarrollo; hoy CESION
  VOLUNTARIA y JUICIO INTESTAMENTARIO). No se usa `CAMBIOS_TITULARES.ES_CAMBIO_TITULAR`.
- Dos stored procedures nuevos: `PRV_GET_CESIONES_X_CONTRATO(COD_CONTRATO)` (privado, arma la cadena de un
  contrato) y `PROC_GET_CESIONES_X_CLIENTE(COD_CLIENTE)` (público, devuelve las cadenas de los contratos en
  los que el cliente fue cedente o receptor, con su rol). Parten de `HIST_CONTRATOS_CLIENTES`, no de
  `CONTRATOS_CLIENTES`, para que el cedente vea también los contratos que ya cedió.
- Webservice nuevo `PROC_GET_CESIONES_X_CLIENTE` sobre el SP público, linkeado al formulario.
- La grilla se carga junto con los contratos al consultar un cliente y se vacía al cambiar de cliente.
- Ampliación pedida por el desarrollador durante la prueba en Tepic: al iniciar cualquier búsqueda nueva se
  vacían todas las grillas y los datos del cliente anterior (antes solo se vaciaban `GRILLAHOJA2` y `GRILLA4`,
  y el panel "Datos Cliente" seguía mostrando al cliente anterior).
- No se toca `PROC_CONTRATOS_CLIENTES_PAR` ni `contratosClientesPar` (los comparten 6 formularios).

## Capabilities

### New Capabilities
- `consultageneralcliente/trazabilidad-cesiones-derechos`: consulta, por cliente, de la cadena de cesiones
  de derechos de los contratos en los que participó como cedente o receptor.

### Modified Capabilities

(ninguna — `estado-titular-fallecido` y el resto de las capabilities del formulario no cambian; `GRILLAHOJA2`
queda igual)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011519-consultageneralcliente`
  (`abm/consultageneralcliente`, `COD_PROCESO_SISTEMA` 1002011519). Edición directa del evento existente
  `eventos/1002011519-FORM_SCRIPTS.js`: función nueva `cargarCesionesCliente()`, invocada desde
  `MostrarTablas()` junto a `cargarContratosClientes()`, y registro de `GRILLA_CESIONES` en
  `limpiarGrillas()`.
- **Tools MCP para el cambio estructural**: `crear_control` (panel tipo 11 y grilla SELGRID tipo 20,
  `RESPONSIVE: col-md-12`), `modificar_control` (`ORDEN` de los paneles), `agregar_columna_grilla` /
  `modificar_columna_grilla` (7 columnas), `crear_webservice_desde_procedure` (crea y linkea el webservice),
  `compilar_y_previsualizar`.
- **Cambios de BD**: dos stored procedures nuevos, `PRV_GET_CESIONES_X_CONTRATO` y
  `PROC_GET_CESIONES_X_CLIENTE`, sin tocar objetos existentes, en un solo script:
  `db-scripts/consultageneralcliente/pendientes/proc-get-cesiones-x-cliente.sql`, pendiente de confirmación
  explícita del desarrollador antes de ejecutarse. Sin cambios de esquema.
- **Dependencias nuevas a declarar en dependencias.json**: webservice `PROC_GET_CESIONES_X_CLIENTE` (lo
  declara el linkeo de `crear_webservice_desde_procedure`).
- **Consumidores existentes afectados**: ninguno. No se modifica ningún SP, webservice, browser ni reporte
  existente, así que no aplica `JKMT_DONDE_SE_USA`.
- **Datos**: DESARROLLO no tiene trámites de cesión (`MOTIVOS_CAMBIOS_TITULARES` vacía). El criterio se
  verificó contra la base de Tepic (2026-10-19): 94 trámites con motivo de transferencia (91 con
  `ES_CAMBIO_TITULAR = 1` y 3 con 0); 12 trámites con `ES_CAMBIO_TITULAR = 1` y motivo sin transferencia
  quedan afuera. Casos de referencia: trámites 190, 191, 293 y 294. La prueba con datos reales tiene que
  hacerse en Tepic o con datos de prueba en DESARROLLO.
