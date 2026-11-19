- Tarea JakeMate: Formulario Control de Retiro de Obito: encabezado auto, canvas para marcar el cuerpo, grilla de indumentaria y firma (COD_DESARROLLADOR 1008410 - FLEHMANN, prioridad 3, 5hs estimadas, sin ticket asociado)

## Why

El control de retiro del fallecido ("Control de Retiro de Obito") hoy se hace en papel: el chofer/acompañante anota a mano los datos del servicio, marca a dibujo sobre una silueta impresa las marcas/lesiones del cuerpo, describe accesorios y vestimenta en texto libre, y hace firmar al familiar responsable. No queda registro digital de este control, no se puede consultar después y depende de que el papel físico se conserve. Ya existe un formulario Low-Code creado en blanco (`observacionesRetiroExtinto`, codProceso 1125813958) para digitalizarlo.

## What Changes

- Encabezado de solo lectura en el formulario, autocompletado a partir de `COD_SERVICIO_SEPELIO` (parámetro de entrada del formulario): número de servicio, fecha, hora, fallecido, ciudad, chofer, acompañante.
- Control de dibujo/marcado (lienzo) sobre una imagen de silueta de cuerpo humano, implementado con un control `HTMLBOX`/`JSBOX` + Canvas HTML5 (no hay control nativo de dibujo en el catálogo de JK3 - ver design.md), para señalar marcas/lesiones directamente sobre la imagen.
- Campo de observaciones de texto que persiste en `SERVICIO_SEPELIO.OBSERV_CUERPO_RETIRO` (columna propia de este control - no en `OBSERV_RETIRA`, que pertenece al circuito de logística de retiro/despacho y no debe modificarse desde acá).
- Grilla de indumentaria/accesorios, reusando el circuito ya existente de `abm/indumentaria` (`1000110356-indumentaria`: SELGRID + webservices `getIndumentariaXServSepelio`/`grabarDevolSemiFormIndum`/`grabarServSepIndumentaria`/`getProximoCodGenerador`, sin SPs nuevos), en reemplazo de los dos campos de texto libre del papel ("Accesorios" y "Vestimenta puesta").
- Captura de firma digital (lienzo, mismo mecanismo de Canvas que el dibujo del cuerpo) y campo de aclaración del familiar responsable.
- **BREAKING**: ninguno (formulario nuevo, sin consumidores previos).
- Cambio de esquema: `SERVICIO_SEPELIO` necesita 2 columnas BLOB binarias nuevas para persistir las imágenes resultantes (diagrama del cuerpo marcado y firma) y 1 columna `VARCHAR` para la aclaración del firmante - no existen hoy (verificado en DESARROLLO, ver Impact).

## Capabilities

### New Capabilities
- `observaciones_retiro_extinto/registro-control-retiro-obito`: encabezado autocompletado del servicio, lienzo de marcado del cuerpo, observaciones y firma del familiar responsable al retirar el fallecido.
- `observaciones_retiro_extinto/registro-indumentaria-retiro`: alta/consulta de accesorios y vestimenta recibidos del fallecido al momento del retiro, en reemplazo del campo de texto libre del papel.

### Modified Capabilities
(ninguna - formulario nuevo, no hay capabilities existentes cuyo comportamiento cambie)

## Impact

- **Formulario**: `JK3-ADA/Forms/1125813958-observacionesRetiroExtinto/` (creado en blanco) - se agregan todos los controles de este change.
- **Tools MCP de estructura**: `crear_control` (encabezado, HTMLBOX/JSBOX de dibujo, textarea de observaciones, grilla, HTMLBOX/JSBOX de firma, input de aclaración), `agregar_columna_grilla` (columnas de la grilla de indumentaria, iguales a las de `abm/indumentaria`), `crear_evento_formulario`/`crear_evento_control`/`crear_evento_columna_grilla` (autocarga del encabezado, lógica de dibujo/firma en Canvas, alta/baja/guardado de indumentaria adaptando el JS ya existente de `abm/indumentaria`, guardado final del encabezado).
- **Base de datos**: `SERVICIO_SEPELIO` necesita `IMAGEN_MARCAS_CUERPO` y `IMAGEN_FIRMA_RETIRA` (BLOB binarias nuevas) y `ACLARACION_RETIRA` (`VARCHAR` nueva) - sin estas columnas no hay dónde persistir el resultado del lienzo, la firma ni la aclaración. Además, 2 procedures nuevos: `PROC_GET_ENCAB_RETIRO_SEPELIO` (encabezado) y `PROC_UPD_RETIRO_SEPELIO` (guardado final). Scripts completos en `db-scripts/observacionesRetiroExtinto/pendientes/` (ver tasks.md), requieren confirmación explícita del desarrollador antes de aplicarse (regla de "Seguridad de datos" del repo). La grilla de indumentaria no necesita ningún objeto de BD nuevo: reusa `PROC_GET_INDUMENTA_X_SSE`, `PROC_GRABAR_DEVOL_SEMI_INDUM` y `PROC_GRAB_SERV_SEP_IND_REAL`, ya existentes y usados hoy por `abm/indumentaria`.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`** (hoy vacío): los 2 webservices nuevos (sobre `PROC_GET_ENCAB_RETIRO_SEPELIO` y `PROC_UPD_RETIRO_SEPELIO`) más los 4 webservices ya existentes que se reusan de `abm/indumentaria` (`getIndumentariaXServSepelio`, `grabarDevolSemiFormIndum`, `grabarServSepIndumentaria`, `getProximoCodGenerador`), todos linkeados a este formulario.
- **Sin impacto** en facturación ni en otras pantallas de `SERVICIO_SEPELIO` (fuera de alcance).
