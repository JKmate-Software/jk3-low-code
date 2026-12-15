**Tarea JKmate:** #5978 -- Renombrar columna "Traslados" a "Destino Final" en grilla de salidasFuneraria

## Why

El dashboard TV del formulario `abm/salidasFuneraria` (`1125813951-salidasFuneraria`) muestra un
badge "Tipo" por cada salida, tomado literalmente de `TIPO_SALIDA` devuelto por
`PROC_GET_SALIDAS_FUN_DIA`. El cliente definió el alcance final de esta pantalla: queda exclusiva
para las salidas retiradas desde sala (lo que este SP ya arma en su primer branch del `UNION ALL`),
dejando el branch de "Instalación" para una pantalla nueva y separada (salidas de
instalación/desinstalación, fuera de este change). Además:

- La etiqueta visible para esas salidas deja de ser "Traslado" (y no llega a ser "Destino Final" como
  se había planteado en una revisión anterior de este mismo change) -- pasa a ser **"Cierre"**, por
  pedido explícito del cliente.
- La pantalla también debe mostrar, al final del listado, los servicios de hoy o futuros
  (`SERVICIO_SEPELIO.FECHA >= CURRENT_DATE`) que todavía no tienen **ninguna** coordinación cargada
  (ni sala ni destino) -- una segunda categoría "Sin coordinación", además de "Cierre". Si falta solo una de las dos
  coordinaciones, el servicio ya se muestra hoy con normalidad y no entra en esta categoría.
- Las salidas próximas a partir (30 minutos o menos hasta `HORA_SALIDA`) deben resaltarse con un
  parpadeo sutil en rojo, para que el operador de sala las note sin tener que leer la hora de cada
  fila.
- Hoy la pantalla siempre consulta el día actual (`PFECHA` existe en la firma del SP pero el JS lo
  llama sin parámetros). El cliente pidió poder navegar a otros días para consultarlos.

## What Changes

- Modificar `PROC_GET_SALIDAS_FUN_DIA`:
  - Eliminar por completo el segundo branch del `UNION ALL` (salidas de instalación) -- el SP pasa a
    devolver únicamente el branch de salidas retiradas desde sala, sin cambios en su `WHERE` actual
    (`SE.COD_CREMACION IS NULL AND SE.COD_INHUMACION IS NULL AND CAST(S.FECHA_HORA_SALIDA_SALA AS
    DATE) = COALESCE(:PFECHA, CURRENT_DATE)`).
  - Cambiar el literal de ese branch de `'Traslado'` a `'Cierre'`.
  - Agregar un branch nuevo "Sin coordinación" (el SP queda con dos branches en total: Cierre +
    Sin coordinación): filas de `SERVICIO_SEPELIO` con
    `FECHA >= CURRENT_DATE`, `COD_SALA IS NULL` y `COD_ENTIDAD_DESTINO IS NULL` (ambas coordinaciones
    faltantes), independiente de `:PFECHA` -- siempre visible sin importar qué día se esté
    consultando.
  - Actualizar el `ORDER BY` a dos grupos: `'Cierre'` primero, `'Sin coordinación'` al final.
- Modificar `eventos/1125813951-FORM_SCRIPTS.js`:
  - `sfCargarSalidas` pasa a enviar `PFECHA` (la fecha actualmente navegada) en vez de llamar al
    webservice sin parámetros.
  - Agregar navegación de fecha (día anterior/siguiente, con vuelta a "hoy") que dispare una nueva
    carga con el `PFECHA` correspondiente.
  - Agregar lógica de resaltado: cada 30-60s recalcular, sin refetch, qué filas están a 30 minutos o
    menos de su `HORA_SALIDA` y aplicarles una clase CSS de parpadeo.
  - `sfBadgeClase`: el fallback (hoy `sf-badge--traslado`) sigue cubriendo el nuevo texto "Cierre" sin
    cambios de nombre de clase.
- Agregar un `@keyframes` de parpadeo rojo sutil al bloque de estilos embebido del formulario (vive en
  un control existente, no en `form.html` directo).
- Agregar un control nuevo de navegación de fecha en el dashboard (día anterior/siguiente + fecha
  mostrada).

## Capabilities

### New Capabilities
- `salidas_funeraria/categoria-salida-destino-final`: `PROC_GET_SALIDAS_FUN_DIA` deja de devolver el
  branch de Instalación, devuelve `'Cierre'` (no `'Destino Final'`) para las salidas retiradas desde
  sala, y agrega la categoría `'Sin coordinación'` para servicios de hoy/futuros sin ninguna
  coordinación cargada.

### Modified Capabilities
- `salidas_funeraria/listado-salidas-dia-agrupado-responsive`: el orden agrupado pasa a dos grupos
  (`Cierre`, `Sin coordinación`) en vez de (`Destino Final`, `Instalación`).

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1125813951-salidasFuneraria` (`abm/salidasFuneraria`).
  - Se agrega un control nuevo (navegación de fecha) -- requiere `crear_control`.
  - Se modifica el control que contiene el bloque `<style>` embebido -- requiere `modificar_control`
    para el `@keyframes` de parpadeo.
  - Se edita directamente `eventos/1125813951-FORM_SCRIPTS.js` (evento ya existente).
- **Cambios de BD**: sí -- `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` (se quita un branch
  completo del `UNION ALL`, se agrega uno nuevo, cambia el literal y el `ORDER BY`). Sin cambios de
  esquema.
- **Dependencias nuevas a declarar**: ninguna -- `PROC_GET_SALIDAS_FUN_DIA` ya está declarado.
- **Consumidores del SP modificado**: un solo consumidor, `abm/salidasFuneraria` / evento
  `FORM_SCRIPTS` (relevado en la revisión anterior de este change con
  `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN => 'PROC_GET_SALIDAS_FUN_DIA')`). Riesgo **MEDIO-ALTO**: ahora
  cambia la firma de comportamiento (deja de devolver instalación) y no solo el literal de texto --
  vale re-confirmar que ningún otro consumidor apareció desde entonces.
- **Capacidades sin spec propio todavía**: el parpadeo y la navegación de fecha son comportamiento
  nuevo sin capability/spec file existente -- quedan señalados para crearse con
  `/openspec-continue-change` después de esta actualización, no los invento acá.
