**Ticket JKmate:** #74124 -- Reporte cubo Empresa Flores

## Why

El panel cubo "Extintos" de Empresa Flores omite servicios dentro del período consultado: de 259
códigos de servicio correlativos esperados en un rango de fechas, 13 no aparecían en el reporte. Se
confirmó (corriendo diagnósticos contra la BD real de Flores) que el stored procedure
`CUBO_INHUMADOS_SEV_SEP` filtra exclusivamente por `EXTINTOS.FECHA_FALLECIMIENTO`, un campo de la
tabla maestra de personas que puede quedar desactualizado cuando el registro de `EXTINTOS` ya existía
antes del servicio (típico en coberturas de planes pre-pagados "ANTICIPAR..."). De los 13 casos, 12
tenían `FECHA_FALLECIMIENTO` con valores claramente incorrectos (años sueltos como 2009, 1993, 1977;
un caso con `FECHA_NACIMIENTO = FECHA_FALLECIMIENTO`), mientras que `SERVICIO_SEPELIO.FECHA` sí
reflejaba correctamente la fecha real del servicio. El servicio #13 (`ANULADO=1`) está correctamente
excluido y no es parte de este problema.

## What Changes

- Agregar dos parámetros opcionales nuevos al procedure `CUBO_INHUMADOS_SEV_SEP`:
  `FECHA_DESDE_SERVICIO DATE` y `FECHA_HASTA_SERVICIO DATE` (con `DEFAULT NULL`, para no romper el
  llamado posicional actual de 3 argumentos).
- Cambiar el filtro de fecha de la rama `ES_INHUMACION = 0` (la que usa el panel "Extintos") de un
  único criterio obligatorio (`E.FECHA_FALLECIMIENTO BETWEEN ...`) a dos criterios independientes y no
  excluyentes: el existente por fecha de fallecimiento (`EXTINTOS.FECHA_FALLECIMIENTO`) y uno nuevo
  por fecha de servicio (`SERVICIO_SEPELIO.FECHA`). Un servicio matchea si CUALQUIERA
  de los dos rangos, cuando viene completo, lo incluye -- se puede filtrar por uno, por el otro, o por
  ambos a la vez. Un rango se considera completo/incompleto exactamente igual que hoy
  `FECHA_DESDE`/`FECHA_HASTA` (un `BETWEEN` contra un límite `NULL` no matchea, sin lanzar error).
- La rama `ES_INHUMACION = 1` no requiere cambios: ya filtra por `S.FECHA_HORA_INHUMACION` (fecha de
  servicio), no por `EXTINTOS.FECHA_FALLECIMIENTO`.
- **Fuera de alcance de este change** (no ejecutable desde este repo/instancia): actualizar el
  `CONSULTA_SQL` de la fila de `DATASET_PANELES` del panel "Extintos" en la instancia de Flores para
  pasar los nuevos parámetros, y agregar los inputs de fecha de servicio a la UI del panel. El SP
  vive en la base de datos de la instancia de Empresa Flores, no en `DESARROLLO`; este change entrega
  el script SQL del procedure modificado para que el desarrollador lo aplique manualmente.

### Preguntas abiertas -- confirmadas por el desarrollador (2026-09-01)

1. Semántica OR confirmada: un servicio matchea si cualquiera de los dos rangos completos aplica.
2. Nombres `FECHA_DESDE_SERVICIO` / `FECHA_HASTA_SERVICIO` confirmados para los parámetros nuevos.
3. El procedure queda con 5 parámetros en total: `FECHA_DESDE`, `FECHA_HASTA`,
   `FECHA_DESDE_SERVICIO`, `FECHA_HASTA_SERVICIO`, `ES_INHUMACION` (este último ya existente, se sigue
   enviando en `0` desde el llamado actual del panel). Cuando el par nuevo no viene completo, se
   comporta exactamente igual que hoy `FECHA_DESDE`/`FECHA_HASTA` en `NULL` -- no se agrega ningún
   guard `IS NOT NULL` explícito, se reutiliza el mismo `BETWEEN` que ya tolera límites `NULL` sin
   matchear ni lanzar error.
4. Ubicación del script confirmada: `db-scripts/cubos_paneles/pendientes/`.

El desarrollador aportó además el DDL real vigente del procedure y la query de llamado actual del
panel (`SELECT ... FROM CUBO_INHUMADOS_SEV_SEP(:FECHA_DESDE, :FECHA_HASTA, 0)`), usados para escribir
el script de `db-scripts/cubos_paneles/pendientes/agregar-filtro-fecha-servicio-cubo-extintos.sql`.

## Capabilities

### New Capabilities

- `cubos_paneles/filtro-fecha-servicio-panel-extintos`: filtro de fecha de servicio, independiente y
  no excluyente del filtro por fecha de fallecimiento, para el procedure que alimenta el panel cubo
  "Extintos".

### Modified Capabilities

(ninguna -- el formulario `cubos_paneles` no tiene specs archivadas previas para este procedure/panel
puntual; se trata como capability nueva.)

## Impact

- **Código/formulario afectado**: **corrección post-aplicación (2026-09-01)** -- sí hubo un cambio
  en `JK3-ADA/Forms/100841153-cubos_paneles/eventos/100841153-FORM_SCRIPTS.js`: al probar el panel
  ya con los nuevos parámetros, se detectó un bug preexistente (genérico, no propio de este change)
  en `consultarCuboPanel()` que mandaba el literal `"Invalid date"` en vez de `undefined` para
  cualquier campo `Fecha`/`FecLetra` vacío. Corregido y compilado/previsualizado -- ver
  `design.md` (Post-implementation finding) y `tasks.md` (sección 6). **Corrección de alcance
  (2026-09-01):** el fix siguiente sobre esta misma función (enviar `'0001-01-01'` en vez de omitir
  la clave, tareas 6.5-6.9) sigue pendiente de implementación, y ahora sí requiere un cambio
  adicional en `CUBO_INHUMADOS_SEV_SEP` para normalizar ese centinela -- ver `design.md` (Tercer
  hallazgo).
- **Tools MCP**: ninguna para el procedure; el fix de JS se aplicó editando directo el `.js` de un
  evento ya existente (permitido sin tool MCP, ver `AGENTS.md` del formulario).
- **Cambios de BD**: sí -- `CREATE OR ALTER PROCEDURE CUBO_INHUMADOS_SEV_SEP` con dos parámetros
  nuevos y el WHERE de la rama `ES_INHUMACION=0` reescrito a lógica OR. El script se documenta en
  `db-scripts/cubos_paneles/pendientes/` (ver pregunta abierta #4) para aplicación manual del
  desarrollador contra la instancia de Flores -- este repo no tiene acceso a esa base. El
  desarrollador confirmó (2026-09-01) haber aplicado ya este script y el de
  `PARAMETROS_PANELES` (`agregar-parametros-fecha-servicio-cubo-extintos.sql`) contra Flores.
  **Corrección de alcance (2026-09-01):** contra lo dicho en un hallazgo previo ("no hace falta
  ningún cambio en `CUBO_INHUMADOS_SEV_SEP`"), el desarrollador pidió un tercer script, aún
  pendiente, para que el procedure normalice el valor centinela `'0001-01-01'` (enviado por el JS
  del formulario para cualquier fecha vacía) a `NULL` en los cuatro parámetros de fecha, antes de
  aplicar el WHERE ya existente -- ver `design.md` (Tercer hallazgo) y `tasks.md` (sección 6,
  tareas 6.5-6.9).
- **Dependencias nuevas a declarar**: ninguna en `dependencias/dependencias.json` de `cubos_paneles`
  (el procedure y el panel "Extintos" no están linkeados a esta instancia).
- **Corrección de alcance**: la actualización de `PARAMETROS_PANELES` y la UI del panel *sí* eran
  ejecutables desde este repo (mecanismo genérico data-driven, no un `CONSULTA_SQL`/control por
  panel) -- ver `tasks.md` sección 5.
