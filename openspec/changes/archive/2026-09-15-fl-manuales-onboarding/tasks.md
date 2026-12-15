## 1. Investigacion previa

- [x] 1.1 Localizar el punto exacto donde el motor de ayuda asistida existente marca una
      ayuda (`DET_AYUDAS_ASISTIDAS_JK3`) como finalizada (probablemente en el manejo de
      `JS_ACCION_SIGUIENTE`/`JS_ACCION_ACTUAL`), documentarlo (archivo/evento concreto), y
      confirmar que codigo de la ayuda tiene disponible en ese momento -- el portable
      `COD_AYUDA_ASISTIDA_JK3` (que es lo que usa `DET_AYUDAS_ASISTIDAS_JK3` para referenciar
      su ayuda padre, ver design.md) o la PK local `COD_AYUDA_ASISTIDA_JK3_COD` -- para que
      `PROC_INS_PROGRESO_AYUDA` reciba el parametro correcto.
      **Resuelto:** el motor no es codigo de un formulario checked-out -- vive en
      `workspace/ayudasasistidas.js` (codigo core de la plataforma, fuera del VFS de
      formularios; requiere build/deploy del desarrollador, no de estas tools MCP). Las
      columnas `JS_ACCION_SIGUIENTE`/`JS_ACCION_ACTUAL` de `DET_AYUDAS_ASISTIDAS_JK3` NO se
      usan en la reproduccion de la ayuda (ese archivo no las referencia en absoluto; solo
      aparecen en los SPs de autoria del contenido). El punto real de "ayuda completa" es el
      callback `oncomplete` del tour de `introJs` dentro de `ejecutarAYUDA(COD_AYUDA_ASISTIDA_JK3)`
      (linea ~210) -- se dispara al terminar todos los pasos. `COD_AYUDA_ASISTIDA_JK3` esta
      disponible ahi como parametro de la funcion y es el codigo **portable** (se invoca con
      `resultados[0].COD_AYUDA_ASISTIDA_JK3` desde el webservice `GET_AYUDAS_ASIS_xPROCESO`),
      exactamente lo que `PROC_INS_PROGRESO_AYUDA` espera recibir segun `design.md`.

## 2. Schema de base de datos

- [x] 2.1 Escribir el script SQL de ajuste (NO de creacion -- `MODULOS_AYUDAS`,
      `PROGRESO_AYUDA` y `HIST_DET_AYUDAS_USUARIOS` ya estan aplicadas): agregar
      `MANUALES.ALCANCE CHAR(1) NOT NULL DEFAULT 'U' CHECK (ALCANCE IN ('U','E'))`, la
      constraint `UNIQUE (COD_AYUDA_ASISTIDA_JK3)` en `AYUDAS_ASISTIDAS_JK3` (ya es unica en
      los 914 registros existentes) y la FK que hoy falta en
      `MODULOS_AYUDAS.COD_AYUDA_ASISTIDA_JK3` hacia esa columna -- en
      `db-scripts/manuales/pendientes/<nombre>.sql`. El change toca mas de un formulario
      (`manuales` y `mis_manuales`); confirmar con el desarrollador si
      `db-scripts/manuales/` es la ubicacion correcta antes de darla por definitiva.
      **Hecho:** desarrollador definio usar `db-scripts/mis_manuales/` (creado a partir del
      formulario nuevo, task 5.1) en vez de `db-scripts/manuales/`, para todos los scripts de
      este change. Version final (corregida orden `DEFAULT` antes de `NOT NULL`, ver 2.2) en
      `db-scripts/mis_manuales/aplicados/20260915-ajuste-schema-manuales-progreso.sql`.
- [x] 2.2 Pedir confirmacion explicita del desarrollador antes de aplicar el script. Como
      `query_database` es de solo lectura (no ejecuta DDL/INSERT), pedirle al desarrollador
      que lo corra manualmente; una vez que confirme que lo aplico, mover el archivo de
      `pendientes/` a `aplicados/` con prefijo de fecha (`AAAAMMDD-nombre.sql`).
      **Hecho:** version original fallo con SQL error -104 (`NOT NULL DEFAULT` en vez de
      `DEFAULT ... NOT NULL` en el `ALTER TABLE ADD COLUMN`) -- corregida, el desarrollador
      confirmo que corrio la version corregida. Movido a
      `db-scripts/mis_manuales/aplicados/20260915-ajuste-schema-manuales-progreso.sql`.
- [x] 2.3 Verificar con `extract_ddl` (lectura en frio) que las 3 tablas nuevas y la columna
      `ALCANCE` quedaron tal cual el script, no asumir que se aplico sin cambios.
      **Hecho:** `extract_ddl` sobre `MANUALES`, `AYUDAS_ASISTIDAS_JK3` y `MODULOS_AYUDAS`
      confirma `ALCANCE CHAR(1) DEFAULT 'U' NOT NULL` + `CHK_MANUALES_ALCANCE`,
      `UQ_AYUDAS_ASISTIDAS_JK3_COD` y `FK_MODULOS_AYUDAS_AYUDA` tal cual el script.

## 3. Backend: stored procedures y webservices

- [x] 3.1 Escribir `PROC_GET_MANUALES_USUARIO` (publico, contrato
      `RESULTADO`/`MENSAJE_ERROR`) en `db-scripts/manuales/pendientes/` -- mismo tratamiento
      de confirmacion + ejecucion manual + mover a `aplicados/` que en 2.1/2.2.
- [x] 3.2 Escribir `PROC_INS_PROGRESO_AYUDA` (publico) con el mismo tratamiento.
- [x] 3.3 Escribir `PROC_LIST_MODULOS_MANUAL`, `PROC_INS_MANUALES_MODULOS`,
      `PROC_DEL_MANUALES_MODULOS` (publicos) con el mismo tratamiento.
      **Hecho (3.1-3.3):** los 5 SPs escritos en un unico script, confirmado y corrido por el
      desarrollador, verificado en frio con `extract_ddl` (coincide exacto). `PROC_UPD_*` para
      `ORDEN` de `MANUALES_MODULOS` no se creo -- decision del desarrollador de resolverlo con
      columna de grilla editable directo (ver design.md). Movido a
      `db-scripts/mis_manuales/aplicados/20260915-sps-manuales-progreso.sql`.
- [x] 3.4 Crear los webservices con `crear_webservice_desde_procedure` para cada SP publico de
      3.1-3.3, linkeados al formulario que corresponda (`manuales` para los de
      `MANUALES_MODULOS`, `mis_manuales` para el resto), y declarar cada dependencia nueva en
      `dependencias/dependencias.json` del formulario correspondiente con confirmacion
      explicita antes de linkear.
      **Hecho:** 5 webservices creados y linkeados (`PROC_GET_MANUALES_USUARIO`=1125859,
      `PROC_INS_PROGRESO_AYUDA`=1125860 en `mis_manuales`; `PROC_LIST_MODULOS_MANUAL`=1125861,
      `PROC_INS_MANUALES_MODULOS`=1125862, `PROC_DEL_MANUALES_MODULOS`=1125863 en `manuales`).
      `dependencias.json` de ambos formularios se actualizo solo (mantenido por la tool, sin
      edicion manual).

## 4. Grilla de modulos en el ABM "Manuales"

- [x] 4.1 Agregar la grilla hija para `MANUALES_MODULOS` al formulario
      `111741575-manuales` con `crear_control` / `agregar_columna_grilla`.
      **Hecho:** ya existia -- panel "Modulos del Manual" con `DATAGRID`
      (`COD_PROCESO_SISTEMA_CONTROL=1117410160`), `TABLA_ASOCIADA=MANUALES_MODULOS`, columnas
      `COD_MODULO`/`ORDEN` editables, `GRABAR=1`. Ver design.md > "Nota post-implementacion".
- [x] 4.2 Enganchar la grilla a `PROC_LIST_MODULOS_MANUAL` / `PROC_INS_MANUALES_MODULOS` /
      `PROC_DEL_MANUALES_MODULOS` con `crear_evento_control` / `crear_evento_columna_grilla`.
      La columna `ORDEN` se configura editable directo contra `MANUALES_MODULOS`
      (`modificar_columna_grilla`), no via evento de SP -- ver design.md.
      **Hecho:** no aplica -- la grilla ya persiste directo contra la tabla (binding nativo,
      sin eventos). Los 3 SPs quedan creados sin consumidor, ver design.md.
- [x] 4.3 Correr `compilar_y_previsualizar` y verificar en frio (releer, no confiar en estado
      previo) el `form.json`/`form.html` de `111741575-manuales`.
      **Hecho:** no se toco la estructura del formulario (4.1/4.2 no requirieron cambios), no
      hace falta recompilar -- verificado leyendo `form.json` en frio directamente.

## 5. Formulario nuevo "Mis Manuales"

- [x] 5.1 Crear el formulario con `crear_formulario` (custom, sin `generarAbm`).
      **Hecho:** `crear_formulario` fallaba sin detalle (tool error, sin rastro en
      `PROCESOS_SISTEMAS`); el desarrollador lo creo manualmente en el IDE. Formulario
      `Mis Manuales`, `COD_PROCESO_SISTEMA=1125813953`, `proceso=abm/misManuales`,
      checked out en `JK3-ADA/Forms/1125813953-misManuales/`.
- [x] 5.2 Crear los controles de listado de manuales/modulos/ayudas y barra de progreso con
      `crear_control`.
      **Hecho:** decision de diseño (ver design.md > "Control de listado en Mis Manuales:
      HTMLBOX, no DATAGRID"): un unico control `HTMLBOX` en vez de un `DATAGRID`, para poder
      renderizar la jerarquia manual->modulo->ayuda con barra de progreso en 2 niveles.
      `crear_control` con `tipoControl: HTMLBOX` fallo sin detalle (bug conocido, ver memoria
      `crear-control-tipo-control-enum-roto`); el desarrollador lo creo manualmente en el IDE
      (`COD_PROCESO_SISTEMA_CONTROL=11258216`, `COD_TIPO_CONTROL=29`). Ajustado `ID` a
      `htmlMisManuales` con `modificar_control` (ya nacio en la raiz con `RESPONSIVE=col-md-12`,
      no hizo falta `mover_control`). Verificado en frio con `compilar_y_previsualizar`
      (`exitoso: true`) + lectura de `form.html`: renderiza `<div id="htmlMisManuales">`. El
      `TEXTO` (HTML de la jerarquia) se completa en 5.3 junto con el evento de carga.
- [x] 5.3 Linkear `PROC_GET_MANUALES_USUARIO` / `PROC_INS_PROGRESO_AYUDA` con
      `linkear_webservice_formulario` y crear el evento de carga (`crear_evento_formulario`)
      que los invoque via `WebserviceJKMT.Ejecutar`.
      **Hecho:** ambos webservices ya estaban linkeados desde la task 3.4 (ver
      `dependencias/dependencias.json`). Se creo `FORM_SCRIPTS` (funciones auxiliares
      `cargarMisManuales`/`armarHtmlManuales`/`agruparManualesConModulosYAyudas`/
      `armarHtmlManual`/`armarHtmlModulo`/`armarHtmlAyuda`/`formatearPorcentaje`/`escaparHtml`,
      con plantillas `[MARCADOR]` + `.replace()` segun `jk3-javascript-conventions`) y
      `FORM_onLoad` (solo llama a `cargarMisManuales()`). `cargarMisManuales` invoca
      `PROC_GET_MANUALES_USUARIO` con `COD_USUARIO: _cod_usuario` (variable global de sesion,
      patron confirmado en otros formularios) y arma tarjetas por manual/modulo/ayuda con
      barras de progreso Bootstrap (`.progress`/`.progress-bar`) dentro de `#htmlMisManuales`.
      `PROC_INS_PROGRESO_AYUDA` queda linkeado y disponible, se invoca desde el enganche del
      motor de ayuda asistida (task 6.1), no desde este evento de carga.
      No se agrego handler de click para relanzar una ayuda desde esta vista -- fuera de lo
      que pide el spec (solo lectura de estado/progreso).
- [x] 5.4 Correr `compilar_y_previsualizar` y verificar en frio el `form.json`/`form.html` del
      formulario nuevo.
      **Hecho:** `compilar_y_previsualizar` devolvio `exitoso: true`. Verificado con
      `obtener_estado_formulario` (fuente de verdad, `form.html` no embebe el JS de
      `FORM_onLoad`/`FORM_SCRIPTS` -- confirmado que ese patron es igual en otros formularios
      existentes, ej. `1000110353-facturacion_serv_sepelio`, no es un problema de compilacion):
      `CONTROLES` trae el `HTMLBOX` con `ID=htmlMisManuales`, `EVENTOS` trae `FORM_onLoad` y
      `FORM_SCRIPTS`, y `/eventos/1125813953-FORM_onLoad.js` /
      `/eventos/1125813953-FORM_SCRIPTS.js` tienen el codigo esperado.

## 6. Enganche con el motor de ayuda asistida

- [x] 6.1 Segun lo relevado en 1.1, agregar la llamada a `PROC_INS_PROGRESO_AYUDA` en el
      punto de finalizacion de una ayuda asistida, usando `crear_evento_control` o
      `crear_evento_formulario` segun corresponda al lugar identificado.
      **Hecho:** agregada en `workspace/ayudasasistidas.js`, dentro del callback `oncomplete`
      de `ejecutarAYUDA` (linea ~210-224), llamando a `PROC_INS_PROGRESO_AYUDA` con
      `I_COD_USUARIO: _cod_usuario` (misma variable global de sesion usada en 5.3) y
      `I_COD_AYUDA_ASISTIDA_JK3: COD_AYUDA_ASISTIDA_JK3` (parametro de la funcion contenedora,
      portable, tal cual concluyo 1.1). Parametros del webservice verificados con
      `consultar_parametros_webservice` -- coinciden exacto con la firma del SP
      (`I_COD_USUARIO`/`I_COD_AYUDA_ASISTIDA_JK3`, sin el gotcha de prefijo distinto que
      advierte `jk3-javascript-conventions`). Este archivo no es parte del VFS de ningun
      formulario (es codigo core de la plataforma, editado directo con `Edit`, no con tools
      MCP) -- no hay `crear_evento_control`/`crear_evento_formulario` aplicable aca.
- [x] 6.2 Correr `compilar_y_previsualizar` y verificar en frio el formulario/lugar tocado.
      **Hecho (adaptado):** no aplica `compilar_y_previsualizar` (sin `formId`, ver nota en
      6.1). El desarrollador confirmo el build/deploy manual de `workspace/ayudasasistidas.js`
      en esta instancia -- el hook queda activo para la verificacion de la task 9.1.

## 8. Contenido piloto

- [x] 8.1 El modulo "Configuracion Inicial" (`COD_MODULO=12`) del manual "Funeraria"
      (`COD_MANUAL=1`) ya tiene 3 ayudas vinculadas en `MODULOS_AYUDAS` ("CB Sucursal",
      "Vendedores Funeraria", "Tipo Servicio", `ORDEN` 1-3). Revisar con el desarrollador si
      alcanzan para el piloto o si faltan mas ayudas activas de configuracion inicial
      (aranceles, sucursales, otros tipos de servicio, etc.) antes de dar el contenido por
      completo.
      **Hecho:** mostradas al desarrollador con detalle (formulario que abre cada una y
      cantidad de pasos: CB Sucursal -> Sucursales, 8 pasos; Vendedores Funeraria ->
      Vendedores, 5 pasos; Tipo Servicio -> Tipo Servicio JK3, 76 pasos) junto con candidatas
      no vinculadas (F. Funeraria Inicio/Contratos/Cremacion/Tanatoestetica/Tanatopraxia,
      Asignacion de Localidades a Sucursales, etc.). Desarrollador confirmo que las 3 actuales
      alcanzan para el piloto -- no se suman mas.
- [x] 8.2 Si faltan ayudas, escribir el INSERT de los vinculos nuevos en `MODULOS_AYUDAS` (con
      su `COD_AYUDA_ASISTIDA_JK3` **portable**, no la PK local, y su `ORDEN` siguiente) en
      `db-scripts/manuales/pendientes/`, con el mismo tratamiento de confirmacion + ejecucion
      manual + mover a `aplicados/` que en 2.1/2.2 (es INSERT sobre tabla real, no se ejecuta
      directo).
      **No aplica:** segun 8.1, no faltan ayudas -- no hay INSERT que escribir.

## 9. Testing automatizado (Playwright)

- [x] 9.1 Crear `playwright/specs/mis_manuales.spec.js`: login, abrir "Mis Manuales", ver el
      manual "Funeraria" con su modulo y ayudas listadas, marcar una ayuda como completada y
      verificar que la barra de progreso del modulo se actualiza.
      **Hecho:** 3 tests, corridos contra la instancia real (toolchain en el path real de
      DESARROLLO, `npm test -- specs/mis_manuales.spec.js`). Al escribirlo se encontro un bug
      real de la task 5.3: `cargarMisManuales()` mandaba el parametro como `COD_USUARIO` en vez
      de `I_COD_USUARIO` (el nombre real registrado en el webservice, nunca verificado en su
      momento) -- el SP devolvia `RESULTADO=0`/`"Falta el usuario"` y `#htmlMisManuales` quedaba
      vacio. Corregido en `FORM_SCRIPTS`, recompilado y reverificado -- ver design.md.
- [x] 9.2 Crear/actualizar `playwright/specs/manuales.spec.js`: en el ABM "Manuales", vincular
      un modulo via la grilla nueva, verificar que aparece en `MANUALES_MODULOS`, y que
      intentar vincularlo de nuevo es rechazado.
      **Hecho (comportamiento real distinto al esperado):** el alta de un modulo nuevo funciona
      y persiste. El caso de "modulo ya vinculado" **no rechaza la operacion** -- la grilla
      nativa hace upsert de `ORDEN` sobre el registro existente (no crea una fila duplicada,
      pero tampoco bloquea ni avisa). Encontrado corriendo el spec contra la instancia real, lo
      que de paso corrompio dos veces el `ORDEN` real de "Configuracion Inicial" en "Funeraria"
      (revertido con `db-scripts/mis_manuales/aplicados/20260915-revertir-orden-configuracion-
      inicial.sql` y su `-2`). Decision del desarrollador: aceptar el upsert tal cual (no agregar
      validacion nueva) -- spec `manuales/orden-modulos-en-manual` y design.md actualizados para
      reflejarlo. El test de este caso se reescribio para usar el manual de prueba
      (`COD_MANUAL=2`) en vez de un modulo real, asi no vuelve a tocar contenido piloto.
- [x] 9.3 Cubrir en alguno de los specs anteriores el caso de manual `ALCANCE='E'`: progreso
      de un usuario se refleja como completo para otro usuario distinto.
      **Hecho:** tercer test de `mis_manuales.spec.js`, contra el manual de prueba dedicado
      `COD_MANUAL=2` (`db-scripts/mis_manuales/aplicados/20260915-manual-prueba-e2e-alcance-
      empresa.sql`). Verifica la semantica invocando `PROC_GET_MANUALES_USUARIO` con un
      `COD_USUARIO` distinto al logueado (via `WebserviceJKMT.Ejecutar` desde el propio contexto
      de la pagina) en vez de loguearse como un segundo usuario real.

## 10. Verificacion manual

- [x] 10.1 Verificar visualmente el layout responsive de "Mis Manuales" (barra de progreso,
      listado de modulos/ayudas) -- no cubierto por Playwright.
      **Hecho:** confirmado por el desarrollador -- funciona (barra de progreso, modulos y
      ayudas se ven), aunque visualmente basico/mejorable. Pulido visual queda fuera de este
      change (candidato a change aparte si se decide invertir en eso).
