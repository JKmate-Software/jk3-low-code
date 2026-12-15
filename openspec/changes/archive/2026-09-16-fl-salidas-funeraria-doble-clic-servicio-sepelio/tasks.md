## 1. Base de datos

- [x] 1.1 Escribir el script en `db-scripts/salidas_funeraria/pendientes/agregar-cod-servicio-sepelio-salidas-fun-dia.sql`
      con el `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` agregando `COD_SERVICIO_SEPELIO`
      (tomado de `SERVICIO_SEPELIO.COD_SERVICIO_SEPELIO`, mismo `S`/alias que ya usa el SELECT) al
      `RETURNS` y a ambos `SELECT`/`UNION ALL` del procedure (incluida la rama "Sin coordinación").
      No ejecutar contra la base: queda pendiente de confirmación explícita del developer.
- [x] 1.2 Escribir el mismo ajuste para `PROC_GET_SALIDAS_FUN_DIA_INST` en
      `db-scripts/salidas_funeraria/pendientes/agregar-cod-servicio-sepelio-salidas-fun-dia-inst.sql`
      (agregar `COD_SERVICIO_SEPELIO` al `RETURNS` y a ambos `SELECT`/`UNION ALL`, incluida la rama
      "Sin coordinación"). No ejecutar contra la base: queda pendiente de confirmación explícita del
      developer.
- [x] 1.3 Una vez que el developer confirme que aplicó ambos scripts manualmente (o, si el agente
      puede ejecutarlos vía `query_database` tras la confirmación, después de ejecutarlos), mover
      ambos archivos de `pendientes/` a `aplicados/` con prefijo `AAAAMMDD-` (fecha de aplicación).

## 2. Dependencias

- [x] 2.1 Mostrarle al developer la tabla de dependencia faltante detectada (`Get_Serv_Sep_Fecha`
      usado por `abm/salidasFuneraria` y por `abm/salidasFunerariaInstalacion`, no declarado en
      ninguno de los dos `dependencias.json`) y pedir confirmación explícita antes de linkear.
- [x] 2.2 Con confirmación, linkear `Get_Serv_Sep_Fecha` a `abm/salidasFuneraria` con la tool MCP
      `linkear_webservice_formulario`.
- [x] 2.3 Con confirmación, linkear `Get_Serv_Sep_Fecha` a `abm/salidasFunerariaInstalacion` con la
      tool MCP `linkear_webservice_formulario`.

## 3. abm/salidasFuneraria — doble clic sobre una fila

- [x] 3.1 En `eventos/1125813951-FORM_SCRIPTS.js`, dentro de `sfPintarFilas`, agregar
      `data-cod-servicio-sepelio="' + (fila.COD_SERVICIO_SEPELIO || "") + '"` al mismo `<div
      class="sf-fila-grid sf-fila" ...>` que ya lleva `data-tipo-salida`/`data-hora-salida`.
- [x] 3.2 Agregar en el mismo archivo las funciones `servicioSepelio(objeto)`/
      `consultarServicio(codServicioSepelio)`, copiando la lógica ya existente en
      `abm/funeraria_calendario_cierre` (`eventos/1125813940-FORM_SCRIPTS.js`): ejecutar
      `Get_Serv_Sep_Fecha` con `COD_SERVICIO_SEP`, armar el array de filtros, guardarlo en sesión
      con `WebserviceJKMT.Sesion.guardar("FILTRO_SS", ...)` y recién en su callback hacer
      `window.open("/abm/consulta_serv_sepelio", "_blank")`; en caso de error, `BSNotify` y no abrir
      la pantalla.
- [x] 3.3 Registrar, junto a los listeners existentes de `#sfNavAnterior`/`#sfNavSiguiente`, un
      listener delegado `$("#sfFilas").on("dblclick", ".sf-fila", ...)` que lea
      `data-cod-servicio-sepelio` de la fila clickeada y, si está presente, llame a
      `consultarServicio(codServicioSepelio)`; si no está presente, notificar con `BSNotify` sin
      intentar abrir la pantalla destino.
- [x] 3.4 Editar el `.js` directamente (evento ya existente, no requiere `crear_evento_*`). Luego
      llamar a `compilar_y_previsualizar` y, con una lectura en frío de `form.json`/`form.html`,
      verificar que el bundle compilado incluye el nuevo código.

## 4. abm/salidasFunerariaInstalacion — doble clic sobre una fila

- [x] 4.1 Repetir 3.1 en `eventos/1125813954-FORM_SCRIPTS.js` de
      `abm/salidasFunerariaInstalacion`.
- [x] 4.2 Repetir 3.2 en el mismo archivo.
- [x] 4.3 Repetir 3.3 en el mismo archivo.
- [x] 4.4 Repetir 3.4 (compilar_y_previsualizar + verificación en frío) para
      `abm/salidasFunerariaInstalacion`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/salidasFuneraria.spec.js`: agregar un caso que haga doble
      clic sobre una fila de `.sf-fila` y verifique que se abre una pestaña nueva hacia
      `/abm/consulta_serv_sepelio` filtrada por el servicio de esa fila.
- [x] 5.2 Actualizar `playwright/specs/salidas_funeraria_instalacion.spec.js` con el mismo caso
      para `abm/salidasFunerariaInstalacion`.
- [x] 5.3 Agregar en ambos specs un caso que cubra el error controlado (fila sin
      `COD_SERVICIO_SEPELIO` o falla de `Get_Serv_Sep_Fecha`): se notifica con `BSNotify` y no se
      abre ninguna pestaña nueva.

## 6. Verificación manual

- [x] 6.1 Con el developer: confirmar visualmente (captura o descripción explícita) que el doble
      clic sobre una fila de cada pantalla abre `abm/consulta_serv_sepelio` con los mismos datos de
      filtro que produce hoy el botón de `abm/funeraria_calendario_cierre` para el mismo servicio.
