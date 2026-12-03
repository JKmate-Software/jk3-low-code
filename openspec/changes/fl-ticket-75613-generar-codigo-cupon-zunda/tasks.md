# Tasks

Formulario: `JK3-ADA/Forms/1125813949-linksCuponesPagoZunda/` (leer su `AGENTS.md` antes de tocarlo).

## 1. Base de datos

- [ ] 1.1 Aplicar `db-scripts/linksCuponesPagoZunda/pendientes/generar-codigo-cupon.sql` en DESARROLLO
      (crea `PROC_GET_CONF_COD_VALID_ZUNDA` y `PROC_GEN_COD_VALID_CUPON_ZUNDA`), con la confirmación
      y el registro en `aplicados/` de jkmate-apply (verificar: los dos SP aparecen en `RDB$PROCEDURES`)
- [ ] 1.2 Probar los SP por `firebird-desarrollo` con una configuración con código, una inexistente
      (999999999) y `NULL`. `SELECT * FROM PROC_GET_CONF_COD_VALID_ZUNDA(...)` y
      `PROC_GEN_COD_VALID_CUPON_ZUNDA` sobre la configuración con código: los dos tienen que devolver
      `RESULTADO` = 0 con su mensaje, sin modificar datos. La generación exitosa se prueba en el grupo 4,
      desde el formulario.

## 2. Webservices

- [ ] 2.1 `crear_webservice_desde_procedure` con `PROC_GET_CONF_COD_VALID_ZUNDA` y con
      `PROC_GEN_COD_VALID_CUPON_ZUNDA`, linkeados al formulario 1125813949 (verificar con
      `consultar_parametros_webservice` que el parámetro se registró como `P_COD_CONFIGURACION`, y que
      los dos figuran en `dependencias/dependencias.json`)

## 3. Controles y eventos

- [ ] 3.1 Antes de crear, confirmar por `firebird-desarrollo` que no existen controles (activos o
      inactivos) del proceso 1125813949 con los ID `divGenerarCodigo`, `txtNroSolicitud`,
      `btnBuscarSolicitud`, `btnGenerarCodigo` ni `htmlResultadoSolicitud` (verificar: el SELECT no
      devuelve filas)
- [ ] 3.2 `crear_control` en la raíz: DIV `divGenerarCodigo`, título "Generar código de cupón", `col-md-12`
      (verificar: aparece en `form.json` tras compilar)
- [ ] 3.3 `crear_control` dentro de `divGenerarCodigo`: INPUT INT (24) `txtNroSolicitud` "Nro. solicitud"
      `col-md-4`; BUTTON (25) `btnBuscarSolicitud` "Buscar" `col-md-2`; BUTTON (25) `btnGenerarCodigo`
      "Generar código" `col-md-2`; HTMLBOX (29) `htmlResultadoSolicitud` `col-md-12`, con `TEXTO` vacío
      (verificar: los cuatro aparecen en `form.json` con su `COD_PROCESO_SIST_CONTROL_PADRE` = DIV)
- [ ] 3.4 Renumerar `ORDEN` con `modificar_control`: en la raíz, `divGenerarCodigo` 1, `selCliente` 2,
      `selCodConfig` 3, `btnBuscar` 4, `GRID_CUPONES` 5; dentro del DIV, `txtNroSolicitud` 1,
      `btnBuscarSolicitud` 2, `btnGenerarCodigo` 3, `htmlResultadoSolicitud` 4 (verificar en `form.json`)
- [ ] 3.5 Escribir el código completo de `eventos/1125813949-FORM_SCRIPTS.js` (hoy `//`) con
      `codSolicitudBuscada`, `limpiarResultadoSolicitud()`, `buscarSolicitudCupon()` y
      `generarCodigoCupon()` según design.md (decisiones 4-6, 8), con `BSAlert` en los tres caminos de
      fallo. Mensaje de éxito: "Código generado. El link aparecerá en el listado cuando se emita la
      cuota." Releer el archivo en frío y confirmar que quedó completo.
- [ ] 3.6 Escribir `eventos/1125813949-FORM_ONLOAD.js` (hoy `//`) para deshabilitar `btnGenerarCodigo` al
      abrir (`$("#btnGenerarCodigo").prop("disabled", true)`). Releer en frío.
- [ ] 3.7 `crear_evento_control`: click (2) de `btnBuscarSolicitud` -> `buscarSolicitudCupon();`, click (2)
      de `btnGenerarCodigo` -> `generarCodigoCupon();`, keyup (14) de `txtNroSolicitud` ->
      `limpiarResultadoSolicitud();` (tipos confirmados en `relaciones_controles` de
      `skills/esquema-eventos.json` para 24 y 25) (verificar: los tres eventos figuran en `form.json`)
- [ ] 3.8 `compilar_y_previsualizar` (esperar `exitoso: true`). Con lectura en frío, buscar en `form.json`
      los ID nuevos (tipo, `RESPONSIVE`, padre, orden, eventos), y en `form.html` que `txtNroSolicitud`
      sea `<input>`, los botones `<button>` y el HTMLBOX un contenedor con su ID, sin estilos en línea

## 4. Verificación funcional

- [ ] 4.1 Testing automatizado (Playwright): el formulario está en `playwright/formularios.json`
      (`linksCuponesPagoZunda`) y lo cubre el smoke genérico. Correr
      `npm test -- -g "linksCuponesPagoZunda"` y verificar que pasa (sin spec nuevo: el flujo de
      generación modifica datos y no corresponde al smoke).
- [ ] 4.2 Testing con Claude in Chrome sobre la instancia de DESARROLLO:
      - número vacío -> aviso;
      - número inexistente -> `MENSAJE_ERROR`;
      - configuración con código -> "ya tiene código" y botón deshabilitado;
      - configuración sin código -> titular y botón habilitado; editar el número -> botón
        deshabilitado y resultado limpio;
      - buscar de nuevo y generar -> mensaje de éxito, estado "ya tiene código" y UUID de 36
        caracteres en la base.

      Antes de generar, el desarrollador elige la configuración de prueba (se cambia un dato de
      DESARROLLO). Se anota acá cuál se usó.
- [ ] 4.3 Verificación manual (desarrollador, con captura): la sección nueva se ve arriba del listado
      existente, bien alineada, y el listado (`btnBuscar` / `GRID_CUPONES`) sigue funcionando igual.

## Workflow follow-up

- Archivar con jkmate-archive (sync de specs, mensaje de cierre en tarea #7111 y ticket #75613,
  migración de los dos SP).
- Pase a Zunda: los dos SP, los dos webservices y el formulario, en paquete (con sus dependencias).
