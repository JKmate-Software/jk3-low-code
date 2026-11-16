**Tarea JKmate:** #6804 -- Activar en el formulario abm/articulos el botón "Duplicar"

## Why

Los operadores (pedido original de Tepic) necesitan dar de alta artículos parecidos a uno existente sin
volver a cargar a mano toda su configuración: listas de precios, alícuotas, clasificaciones,
retenciones, proveedores alternativos, etc. El duplicar nativo de la plataforma solo copia los campos
de pantalla, y el `PROC_DUPLICAR_ARTICULOS` que existe en la base de Tepic no está en DESARROLLO, no
valida nada, no devuelve el contrato `RESULTADO`/`MENSAJE_ERROR`, depende de tablas que no existen en
todas las bases (`PROVEEDORES_ARTICULOS`, `CONFIG_COMISIONES_TEPIC_*`) y falla al copiar tablas con
clave propia (`DET_LISTAS_PRECIOS_ARTICULOS`, `NIVEL_IMPUTACION`, `ORDEN_IMPRESION`).

## What Changes

- Botón nuevo **"Duplicar Artículo"** en `abm/articulos`, en una fila nueva arriba de todo, alineado a
  la derecha. Solo está disponible con un artículo guardado cargado (modo navegación); no en alta ni
  sin registro.
- Modal nueva con "Nuevo código" y "Nueva descripción" (obligatorios), y botones Cancelar/Aceptar.
- SP nuevo **`PROC_DUPLICAR_ARTICULOS`** (público, contrato `RESULTADO`/`MENSAJE_ERROR`; conserva las
  salidas `COD_ARTICULO` y `CANTIDAD`): valida el origen, el código y la descripción nuevos, y en una
  sola operación atómica crea el artículo y copia sus tablas satélite (la lista activa de Tepic).
  Funciona en todas las bases: las tablas satélite que no existen en la base se saltean, y las tablas
  con clave propia reciben una clave nueva. Reemplaza en Tepic la versión vieja, que no usa nadie.
- SP privado nuevo **`PRV_DUPLICAR_ARTICULO_TABLA`**: copia las filas de una tabla de un artículo a
  otro con SQL dinámico parametrizado (sin concatenar valores, así una comilla en la descripción no
  rompe nada).
- Webservice nuevo `PROC_DUPLICAR_ARTICULOS`, linkeado al formulario.
- Si la duplicación sale bien, el formulario abre el artículo nuevo en modo edición; si falla, muestra
  `MENSAJE_ERROR` y deja la modal abierta.
- El duplicar nativo de la plataforma (`FORM_ONBEFORDUPLICATE`) queda como está.

## Capabilities

### New Capabilities
- `articulos/duplicar-articulo`: duplicar un artículo existente con un código y una descripción nuevos,
  copiando su configuración (tablas satélite), desde el ABM de artículos.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111731-articulos/` (`abm/articulos`).
  - Controles nuevos: fila superior con el botón `BTN_DUPLICAR_ARTICULO`; modal `MODAL_DUPLICAR` con
    `txtDupCodigo`, `txtDupDescripcion`, `BTN_DUP_CANCELAR`, `BTN_DUP_ACEPTAR`.
  - Eventos: `click` nuevos de los tres botones; se modifican `FORM_SCRIPTS` (funciones nuevas) y
    `FORM_ONLOADRECORD` (habilitar/ocultar el botón según `ABMForm.estado`).
- **Tools MCP**: `crear_control`, `crear_evento_control`, `crear_webservice_desde_procedure`,
  `compilar_y_previsualizar`; edición directa de los `.js` de eventos existentes.
- **Base de datos** (`db-scripts/articulos/pendientes/`), solo objetos nuevos en DESARROLLO, sin cambios
  de esquema de tablas:
  - `PRV_DUPLICAR_ARTICULO_TABLA` (nuevo).
  - `PROC_DUPLICAR_ARTICULOS` (nuevo en DESARROLLO; en Tepic reemplaza una versión sin consumidores, con
    otra firma de salida).
  - No se traen `SIS_DUPLICAR_REGIS_TABLA_CHAR`/`SIS_DUPLICAR_REGIS_PARAM_CHAR` de Tepic ni se tocan
    `SIS_DUPLICAR_REGISTRO_*` de DESARROLLO (los usan otros procesos).
- **Dependencias** (`dependencias/dependencias.json`): webservice `PROC_DUPLICAR_ARTICULOS`.
- **Consumidores** (`JKMT_DONDE_SE_USA`): no aplica, no se modifica ningún objeto existente de
  DESARROLLO. En Tepic, `PROC_DUPLICAR_ARTICULOS` no tiene dependientes en `RDB$DEPENDENCIES`.
