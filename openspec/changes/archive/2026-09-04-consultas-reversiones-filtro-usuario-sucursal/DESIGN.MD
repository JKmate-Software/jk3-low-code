## Context

Ver `proposal.md` - Why/What Changes. Puntos relevantes para el diseño:

- `PROC_MOVIMIENTOS_REVERSION` ya recibe `COD_USUARIO`/`COD_SUCURSAL` como parámetros de entrada
  (el webservice y el frontend ya los mandan), pero el `WHERE` interno nunca los usa.
- `MOVIMIENTOS_FONDOS` no tiene columna propia de sucursal. La sucursal se resuelve hoy mismo
  dentro de este formulario para el dataset del filtro `sucursalAjax`, vía
  `COD_TALONARIO + NRO_COMPROBANTE -> COMPROBANTES.COD_SUCURSAL -> SUCURSALES`.
- El SP ya resuelve internamente la fila revertida (busca `COD_MOVIMIENTO_REVERTIDO = :COD_MOVIMIENTO_FONDO`
  de la reversión actual) para exponer `NRO_COMPROBANTE_REVERTIDO`/`FECHA_COMPROBANTE_REVERTIDO`, pero
  no expone el `COD_MOVIMIENTO_FONDO` de esa fila — hace falta agregarlo como output nuevo.
- Único consumidor de `PROC_MOVIMIENTOS_REVERSION` confirmado con `JKMT_DONDE_SE_USA`: el
  webservice homónimo, invocado únicamente desde `btnConsultar` de este mismo formulario. No hay
  riesgo de romper otro formulario al cambiar la firma de salida.
- `grillita` no tiene hoy ninguna columna marcada como clave primaria, por lo que
  `FuncionesGrillas.seleccionado("grillita")` no puede usarse todavía para los dos botones nuevos.
- Formulario de referencia para el patrón de ambos botones nuevos: `100841265-ver_movimientos_fondos`
  (evento `IMPRIMIR_CLICK` y función `redirigirPagina()` en `eventos/100841265-FORM_SCRIPTS.js`).

## Goals / Non-Goals

**Goals:**
- Un solo cambio de firma de `PROC_MOVIMIENTOS_REVERSION` cubre los tres requisitos de datos
  (filtro usuario, filtro sucursal, columna sucursal, `COD_MOVIMIENTO_FONDO` original) en una
  sola migración de BD, evitando iterar el mismo procedure varias veces.
- Los dos botones nuevos reusan el patrón ya validado en `ver_movimientos_fondos` en vez de
  inventar un mecanismo propio.

**Non-Goals:**
- No se toca el botón "Imprimir" existente (imprime todo el listado) ni el botón "Excel".
- No se modifica `ver_movimientos_fondos`: solo se lo lee como referencia de patrón.
- No se resuelve el mapeo completo Firebird→tipo-de-webservice para los parámetros nuevos del SP
  (fuera de alcance de este change; los parámetros nuevos son `VarChar`/`Integer`, tipos ya
  confirmados en uso, no hace falta tocar ningún tipo `Decimal` ambiguo).

## Decisions

### El filtro de usuario usa OR entre COD_USUARIO y COD_USUARIO_CREO, no un parámetro separado
Se agrega una única condición `(:COD_USUARIO IS NULL OR MF.COD_USUARIO = :COD_USUARIO OR
MF.COD_USUARIO_CREO = :COD_USUARIO)` en vez de exponer dos parámetros distintos
(`COD_USUARIO_CAJA`/`COD_USUARIO_CREO`) porque el criterio de negocio (ver Objetivos en la tarea
JKmate #5892) es "reversiones hechas por un usuario, actuando como cajero o no" — una sola
pregunta de negocio, no dos filtros independientes que el usuario del formulario tendría que
entender y combinar por separado.

**Alternativa considerada:** exponer `COD_USUARIO_CAJA` y `COD_USUARIO_CREO` como dos parámetros
de entrada separados en el SP y dos campos separados en el formulario. Descartada: la tarea pide
un único campo "Usuario" en el formulario (ver mockup del layout), y bifurcar la UI para un caso
de uso que en la práctica siempre se consulta como "¿este usuario participó de esta reversión de
alguna forma?" agrega fricción sin necesidad.

### La sucursal se resuelve con el mismo join que ya usa el filtro sucursalAjax, no una columna nueva
Se resuelve la sucursal en la consulta principal del SP vía el join
`COD_TALONARIO + NRO_COMPROBANTE -> COMPROBANTES.COD_SUCURSAL -> SUCURSALES`, igual que el
dataset que ya alimenta el filtro `sucursalAjax` de este mismo formulario, en vez de
desnormalizar y agregar una columna `COD_SUCURSAL` a `MOVIMIENTOS_FONDOS`.

**Alternativa considerada:** agregar `COD_SUCURSAL` como columna propia de `MOVIMIENTOS_FONDOS`.
Descartada por alcance: es un cambio de modelo de datos más amplio, que afecta a todo el módulo
de movimientos de fondos, no solo a esta consulta puntual — fuera del alcance de la tarea
JKmate #5892 ("Fuera de alcance: no se toca ver_movimientos_fondos").

### grillita gana una columna oculta COD_MOVIMIENTO_FONDO marcada como clave primaria
Se agrega una columna oculta `CAMPO=COD_MOVIMIENTO_FONDO` con `CLAVE_PRIMARIA` marcada en vez de
leer el valor de otra columna visible, porque `FuncionesGrillas.seleccionado("grillita")` (la
función estándar para obtener la fila seleccionada, usada también en `ver_movimientos_fondos`)
requiere que la grilla tenga una columna marcada como clave primaria para funcionar.

### "Ver movimiento original" imprime el reporte del comprobante en vez de navegar a otro formulario
Se cambia el patrón originalmente especificado (abrir `ver_movimientos_fondos` en pestaña nueva,
tomado de `redirigirPagina()`) por el mismo patrón que "Imprimir seleccion"
(`WebserviceJKMT.Ejecutar('PROC_GET_FORMATO_COMPROBANTE', ...)` + `ReporteJKMT.stimulsoft(...)`),
pasando el `COD_MOVIMIENTO_FONDO_ORIGINAL` de la fila seleccionada en vez del
`COD_MOVIMIENTO_FONDO` seleccionado.

**Motivo:** decisión del desarrollador (2026-09-04) tras revisar el formulario ya implementado —
se prioriza consistencia entre ambos botones nuevos (los dos muestran el reporte sin salir del
formulario) por sobre el criterio de aceptación original de la tarea JKmate #5892, que pedía
navegar a `ver_movimientos_fondos`.

**Alternativa descartada:** mantener la navegación a `ver_movimientos_fondos` como estaba
especificado originalmente. Descartada porque obliga al usuario a salir del formulario y hacer un
clic adicional (imprimir desde el otro formulario) para llegar al mismo resultado que
"Ver movimiento original" ahora provee en un solo clic.

## Risks / Trade-offs

- [Cambiar la firma de salida de `PROC_MOVIMIENTOS_REVERSION` (agregar `SUCURSAL` y
  `COD_MOVIMIENTO_FONDO_ORIGINAL` como nuevos outputs) es un cambio de contrato del SP] →
  Mitigación: `JKMT_DONDE_SE_USA` confirmó un único consumidor (el webservice homónimo desde este
  mismo formulario), así que el riesgo de romper otro consumidor es bajo; de todos modos se
  redacta como script en `db-scripts/consultas_reversiones/pendientes/` y no se ejecuta sin
  confirmación explícita del desarrollador.
- [Quitar la obligatoriedad de Usuario/Sucursal en el frontend sin que el SP aplicara antes el
  filtro pudo haber generado consultas que el usuario creía filtradas y no lo estaban] →
  Mitigación: no aplica una migración de datos, es un bug de lectura; no hay estado inconsistente
  que corregir, solo comportamiento de consulta hacia adelante.

## Migration Plan

1. Redactar el script SQL de `PROC_MOVIMIENTOS_REVERSION` modificado en
   `db-scripts/consultas_reversiones/pendientes/modificar_proc_movimientos_reversion.sql` y
   esperar confirmación explícita del desarrollador antes de aplicarlo (ver `db-scripts/README.md`).
   Una vez aplicado, mover el archivo a `aplicados/` con prefijo de fecha.
2. Con el SP ya aplicado en el entorno de desarrollo, actualizar los controles/eventos del
   formulario `abm/consultas_reversiones` vía tools MCP (`modificar_control`,
   `*_columna_grilla`, `crear_evento_control`) y compilar (`compilar_y_previsualizar`).
3. No hay rollback de datos (el cambio es de lectura/filtrado, no de escritura) — un rollback del
   SP es simplemente restaurar la versión anterior del procedure si hiciera falta.
