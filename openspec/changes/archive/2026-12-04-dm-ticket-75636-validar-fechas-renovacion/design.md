## Context

`btnGrabarRenovacion` (11158736, evento `BTNGRABARRENOVACION_CLICK`, versión vigente en DESARROLLO
2026-11-06) valida solo `codConfigDesde`/`codConfigHasta` y llama a `PROC_GRABAR_ACTPREMAS_SS` con
`CON_RENOVACION: 1`. Ese SP:

1. Marca `SELECCION = 1` en las filas de la sesión que cambian importe o plan, si vienen
   `PINCLUIR_CAMBIO_PRECIO`/`PINCLUIR_CAMBIO_PLAN`.
2. Con `PCOD_CONTRATO_SS` informado, renueva por contrato (`PROC_RENOVAR_CONTRATO_SS_USU`) y no por
   configuración.
3. Recorre las configuraciones de la sesión en el rango con `SELECCION = 1`: todas si `FORZAR_CAMBIO`
   = 1, o solo las que cambian importe o plan si es 0. A cada una cuyo contrato tenga
   `COD_TIPO_VENCIMIENTO` 1 o 4 (1 si no tiene contrato) la renueva con `PROC_RENOVAR_CONFIG_USU`.

`PROC_RENOVAR_CONFIG_USU` copia a `CONFIG_CUOTA_PER_RENOVA.FECHA_RENOVACION` (NOT NULL) la
`FECHA_ULTIMA_RENOVACION` previa de la configuración: si es nula, aborta la transacción entera. Si
`FECHA_PROXIMA_RENOVACION` o el período son nulos, `INCREMENTAR_FECHA` no avanza, y a los 100 ciclos
el SP escribe en `LOG_ERRORES_WEB` y sale sin renovar. Los dos SPs son compartidos (`PROC_RENOVAR_CONFIG_USU`
se usa también en `generacion_servicios_sociales`).

Datos en plenitud-test (2026-12-04): de 84.635 configuraciones activas, 6 tienen alguno de esos
datos nulos (471917 y 628545 sin última renovación; 724051, 724066, 724071 y 724075 sin próxima
renovación).

## Goals / Non-Goals

**Goals:**
- Que la renovación masiva no se corte por un error técnico y que el usuario sepa qué
  configuraciones corregir.
- Que el formulario no cambie en nada cuando no hay configuraciones incompletas.

**Non-Goals:**
- Corregir los datos existentes (se hace aparte, con verificación en producción).
- Renovar el resto del lote excluyendo las incompletas (el desarrollador eligió bloquear).
- Validar la renovación por contrato o por categoría, y `btnGrabarCambios`.

## Decisions

### D1. SP nuevo de solo lectura en vez de validar dentro de `PROC_GRABAR_ACTPREMAS_SS`
`PROC_LIST_CONFIG_RENOV_INCOMP` reproduce el criterio de selección del paso 3 en una sola consulta
sobre `TEMP_VARIABLES_SERV_SOC` (filtrada por sesión y rango) unida a `CONFIG_CUOTAS_PERIODICAS`,
`CONTRATOS_SS` y `CLIENTES`. Los filtros de los checks se aplican como `OR` sobre `SELECCION`, en
lugar de hacer el `UPDATE` del paso 1, para no escribir nada.
- Alternativa descartada: agregar la validación al principio de `PROC_GRABAR_ACTPREMAS_SS`. Habría que
  correr `JKMT_DONDE_SE_USA`, afectaría también a "Grabar cambios" y otros consumidores, y como el
  SP devuelve una sola fila con `RESULTADO`, no permite listar las configuraciones.
- Costo: el criterio queda duplicado. Si `PROC_GRABAR_ACTPREMAS_SS` lo cambia, hay que actualizar el
  SP nuevo (queda anotado en su encabezado).

### D2. Contrato del SP
Nombre `PROC_LIST_` (listado, 29 caracteres) y parámetros con prefijo `P_` según
`firebird-conventions`. Lo llama directo el webservice, así que devuelve `RESULTADO`/`MENSAJE_ERROR`:
sin filas = nada que bloquear; parámetros inválidos (sin sesión) = una fila con `RESULTADO` 0. Sin
`WHEN ANY` (convención de la casa).

### D3. Bloquear y listar en un modal con SELGRID
Un `MODAL` nuevo (`modalRenovIncompletas`, hijo de la raíz como `modalImportarCsvConfig`) con un texto
fijo ("No se renovó ninguna configuración...") y la SELGRID (tipo 20) `GRILLA_RENOV_INCOMPLETAS`,
llenada con `FuncionesGrillas.llenarGrilla`. Columnas: `COD_CONFIGURACION`, `COD_CONTRATO_SS` y
`COD_CLIENTE` (con `jk_Numero`, según GRID-02), `NOMBRE_CLIENTE`, `FECHA_ULTIMA_RENOVACION` y `FECHA_PROXIMA_RENOVACION`
(formato de fecha; vacías si son nulas), `PERIODO_RENOVACION`, `TIEMPO_PERIODO_CUOTA_RENOV` y
`MOTIVO`. Un `BSAlert` con la lista se descartó porque con muchas configuraciones queda ilegible.

### D4. Flujo JS
`BTNGRABARRENOVACION_CLICK` mantiene sus validaciones de rango y después llama a una función nueva
en `FORM_SCRIPTS` (`validarDatosRenovacion(onOk)`). Esa función ejecuta
`WebserviceJKMT.Ejecutar("PROC_LIST_CONFIG_RENOV_INCOMP", ...)` con los mismos valores de controles
que ya se arman para `PROC_GRABAR_ACTPREMAS_SS`, mostrando `#spinner` mientras corre.
- Respuesta vacía: llama a `onOk`, que ejecuta la llamada actual a `PROC_GRABAR_ACTPREMAS_SS` sin
  cambios.
- Fila con `RESULTADO` 0: muestra `BSAlert(MENSAJE_ERROR)`.
- Filas con `RESULTADO` 1: llena la grilla y abre el modal.
- Error: `BSAlert`.

El `alert(error)` del callback de error existente se reemplaza por `BSAlert`, ya que se toca ese
código (convención JS). La versión anterior del evento queda comentada con fecha.

## Risks / Trade-offs

- [El criterio duplicado se desincroniza de `PROC_GRABAR_ACTPREMAS_SS`] → comentario en el
  encabezado del SP y escenario de spec para las configuraciones excluidas. La renovación real sigue
  dependiendo del SP original, así que en el peor caso se vuelve al error de hoy, no a un dato
  corrupto.
- [Tiempo extra con lotes grandes (19.306 filas)] → una sola consulta set-based por sesión y rango.
  Se mide en la verificación con un lote grande.
- [Plenitud recibe el formulario sin el SP] → "PROC_LIST_CONFIG_RENOV_INCOMP" no existe y no se
  puede renovar. Se despliegan juntos (proposal, Impact).
- [`TIEMPO_PERIODO_CUOTA_RENOV` es CHAR] → se compara con `TRIM(COALESCE(..., ''))`.

## Migration Plan

1. Aplicar `pendientes/proc_list_config_renov_incomp.sql` en DESARROLLO (flujo `jkmate-apply`).
2. Implementar y probar el formulario en DESARROLLO.
3. Subir el SP con ClienteFlutterMigraciones al archivar y desplegar SP + formulario en Plenitud.
4. Rollback: restaurar la versión anterior del evento (queda comentada) y `DROP PROCEDURE
   PROC_LIST_CONFIG_RENOV_INCOMP`.
