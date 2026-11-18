**Tarea JKmate:** #6233 -- Corrección Monetaria: abrir e imprimir el asiento de ajuste generado

## Why

El formulario `abm/correcion_monetaria` reemplaza al Delphi `TFormGenerarAsientosAjuste`, pero hoy, tras
generar el asiento de ajuste por inflación (R.E.I.), solo muestra un mensaje ("Se genero el anexo"): no abre
el asiento generado ni permite imprimirlo, cosa que el Delphi sí hacía. Además el evento del botón GENERAR
usa `alert()` (prohibido) para los errores de webservice.

## What Changes

- Tras un GENERAR exitoso, guardar el `COD_ASIENTO` devuelto por `PROC_INDEXAR_MES` en un hidden nuevo y
  abrir el asiento en un modal (iframe a `abm/ingreso_asientos` en modo consulta).
- Nuevo botón IMPRIMIR, deshabilitado hasta que haya un asiento generado en la sesión, que imprime el
  reporte `crAsientosContablesModulos` filtrado solo por ese asiento.
- Al cambiar empresa, ejercicio o fecha se limpia el asiento guardado y se deshabilita IMPRIMIR.
- Corregir el evento GENERAR: errores de webservice con `BSAlert` en vez de `alert()`, y mensaje de éxito
  "Se generó el asiento de ajuste." en vez de "anexo".

## Capabilities

### New Capabilities
- `correcion_monetaria/abrir-imprimir-asiento`: apertura en modal e impresión del asiento de ajuste por
  inflación recién generado desde el formulario Corrección Monetaria, y manejo de errores del GENERAR.

### Modified Capabilities
- (ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100384993-correcion_monetaria` (`abm/correcion_monetaria`,
  COD_PROCESO_SISTEMA 100384993).
  - Evento existente a modificar: `eventos/100384993-10038878-CONTROL_FORM_10038878_CLICK.js` (botón GENERAR).
  - Controles nuevos: hidden `COD_ASIENTO_GENERADO`, modal `MODALASIENTO` con htmlbox `Contenedor_Pagina`,
    botón IMPRIMIR.
  - Eventos nuevos: `SCRIPT` del formulario (funciones), click de IMPRIMIR, change de `ddlEmp`, `ddlEje` y
    `txtFecDes`.
- **Tools MCP:** `tomar_formulario_inspeccion`, `crear_control`, `crear_evento_formulario`,
  `crear_evento_control`, `linkear_reporte_formulario`, `linkear_webservice_formulario` (sujeto a
  confirmación, ver abajo), `compilar_y_previsualizar`, `liberar_inspeccion_formulario`.
- **Base de datos:** sin cambios de esquema. Se usan sin modificar `PROC_INDEXAR_MES` (vía webservice
  `Insertar_Indexar_Mes`) y `PROC_GET_ASIE_CONT_X_FILTRO` (dataset del reporte). No se modifica ningún
  SP/webservice/browser/reporte existente, por lo que no aplica análisis de consumidores.
- **Dependencias a declarar en `dependencias.json`:**
  - Reporte `crAsientosContablesModulos` (COD_REPORTE_WEB 11112136) — hoy no linkeado.
  - Webservice `Insertar_Indexar_Mes` — **ya se usa** en el evento GENERAR pero **no está linkeado** al
    formulario (verificado con `listar_webservices_del_formulario`). Dependencia faltante detectada con
    indicio concreto: se linkea solo tras mostrar la tabla al desarrollador y obtener confirmación explícita.
- **Formulario abierto en el modal:** `abm/ingreso_asientos` (solo se lo invoca por URL en `estado=3`,
  `modoabm=1`; no se modifica).
- **Fuera de alcance:** `abm/ajustes_monetarios` (100841231), el combo de ejercicios y la validación de
  ejercicio cerrado.
