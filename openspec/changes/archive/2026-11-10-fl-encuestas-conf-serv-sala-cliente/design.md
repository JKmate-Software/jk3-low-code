## Context

Ver `proposal.md` - Why / What Changes. El dato de Sala, Localidad y Cliente del Servicio no viaja
hoy en `PROC_GET_ENCUESTAS_CONF_SER_FUT`: hubo que relevar el modelo de datos real en DESARROLLO
(no estaba documentado en `dependencias/`) para confirmar de dónde sale cada campo:

- `SERVICIO_SEPELIO.COD_SALA` -> `SALAS_SEPELIO.COD_SALA` (campo `NOMBRE`).
- `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` -> `LOCALIDADES.COD_LOCALIDAD` (campo `NOMBRE`).
- `SERVICIO_SEPELIO.COD_CLIENTE` -> `CLIENTES.COD_CLIENTE` (campos `NOMBRE` y `TELEFONO`).

Ninguna de las tres relaciones es obligatoria en `SERVICIO_SEPELIO` (los campos `COD_*` admiten
NULL), así que el procedure tiene que seguir devolviendo la fila aunque falte sala, localidad o
cliente.

## Goals / Non-Goals

**Goals:**
- Resolver Sala/Localidad y Cliente del Servicio con joins directos por clave, sin tocar la lógica
  de filtrado (fecha de cierre, código) ni el contrato de entrada del procedure.
- Mantener el procedure devolviendo una fila por servicio, igual que hoy (no duplicar filas aunque
  falte alguna relación).

**Non-Goals:**
- No se agrega paginación ni cambios de performance a la grilla - el volumen (servicios cerrados en
  un rango de fechas) es el mismo de hoy.

**Cambio de alcance (post-verificación manual, 2026-11-10):** la decisión original de usar solo
`CLIENTES.TELEFONO` (ver Decisions) resultó insuficiente - un cliente con `TELEFONO` vacío y
`TELEFONO_MOVIL` cargado no mostraba ningún teléfono. Se revierte esa decisión: ahora se muestran
ambos, fijo y celular, cada uno en su propia línea y solo si está cargado.

## Decisions

- **LEFT JOIN en vez de INNER JOIN para Sala/Localidad/Cliente**: `COD_SALA`, `COD_LOCALIDAD_SALA_SEP`
  y `COD_CLIENTE` pueden ser NULL en `SERVICIO_SEPELIO`. Un INNER JOIN excluiría servicios válidos
  del listado (regresión sobre el requirement existente "Listado de servicios filtrado..."). Con
  LEFT JOIN, las columnas nuevas simplemente vienen NULL/vacías para esos casos, que es el
  comportamiento que ya describen los escenarios "sin localidad" / cliente sin "COD_CLIENTE" sería
  el mismo caso para la columna completa.
- **Formato de dos/tres líneas mutando el campo en el callback del webservice, no vía
  `ONPINTARCELDA` ni concatenando en el SP**: se arma el HTML
  (`<span>...</span><br><span class="text-muted">...</span>`) en `FORM_SCRIPTS.js`, dentro del
  `.map()` sobre `resultados` que ya hace `buscarEncuestasConfServFut` para `FECHA_CIERRE` (función
  `formatearFechaCierre`), agregando `formatearSalaConLocalidad`/`formatearClienteConTelefonos` que
  mutan `fila.SALA`/`fila.CLIENTE_NOMBRE` antes de `FuncionesGrillas.llenarGrilla` - replica el
  patrón `formatearSalidaConMoviles` de `funeraria_calendario_cierre`. **Corrección (2026-11-10):**
  se intentó primero vía `ONPINTARCELDA` de columna de grilla (`crear_evento_columna_grilla`), pero
  verificado en navegador el evento nunca se invoca para pintar la celda de esta grilla (el `<td>`
  queda con el valor crudo del campo, sin HTML) - el mecanismo real que usa el resto del sistema
  para este tipo de formato es mutar el campo en el dataset antes de llenar la grilla. Alternativa
  descartada: concatenar el HTML directo en el SELECT del procedure - se descarta porque mezcla
  presentación con el dataset y rompe si el día de mañana la grilla se exporta o se consume desde
  otro lado.
- **Nombres de columna nuevas en el procedure**: `SALA`, `LOCALIDAD_SALA_SEP`, `CLIENTE_NOMBRE`,
  `CLIENTE_TELEFONO`, `CLIENTE_TELEFONO_MOVIL` - siguen el patrón de nombres ya usados en la tabla
  (`COD_LOCALIDAD_SALA_SEP`) y evitan colisión con columnas existentes del procedure.
- **Teléfono fijo y celular, ambos, sin prioridad entre ellos**: `CLIENTE_TELEFONO` sale de
  `CLIENTES.TELEFONO` (fijo) y el nuevo `CLIENTE_TELEFONO_MOVIL` de `CLIENTES.TELEFONO_MOVIL`
  (celular). La celda de "Cliente del Servicio" los muestra en líneas separadas, cada una omitida
  si el campo correspondiente viene vacío - reemplaza la decisión original de usar un solo campo.

## Risks / Trade-offs

- [Riesgo] `ALTER PROCEDURE` sobre `PROC_GET_ENCUESTAS_CONF_SER_FUT`, que ya está en uso -> Mitigación:
  solo se agregan columnas de salida nuevas al final del `RETURNS`, no se quitan ni renombran las
  existentes ni se tocan los parámetros de entrada; se respalda la definición actual en
  `db-scripts/encuestas_conf_ser_fut/rollback/` antes de aplicar el cambio.
- [Riesgo] Nombre de cliente/teléfono vacíos en `CLIENTES` para registros viejos -> Mitigación: ya
  contemplado en los escenarios de la spec (se omite la segunda línea si falta el dato).
