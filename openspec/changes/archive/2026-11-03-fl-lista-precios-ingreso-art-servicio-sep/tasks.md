## 1. BD y estructura

- [x] 1.1 Modificar `PROC_INGRESO_ARTS_SERVICIO_SEP`: agregar `COD_LISTA_PRECIO_ARTICULO INTEGER`
      nullable al final de la firma; resolver `COD_MONEDA_EFECTIVA` como
      `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA, COD_MONEDA_PLAN, MONEDA_COR)` (join a
      `LISTAS_PRECIOS_ARTICULOS`/`DET_LISTAS_PRECIOS_ARTICULOS` vía `COD_LISTA_PRECIO_ARTICULO` y
      `COD_ARTICULO`, igual que `PROC_SET_ART_LLAMADA`/`PROC_INSERT_CALL_CEN_ART`); preservar el
      `ROUND` condicionado por `TABLA_PRECOMPILADORES` sin cambios. Script en
      `db-scripts/funeraria_art/pendientes/06-proc-ingreso-arts-servicio-sep-lista-precios.sql`;
      estado previo en
      `db-scripts/funeraria_art/rollback/20261102-proc-ingreso-arts-servicio-sep-lista-precios-rollback.sql`.
- [x] 1.2 Agregar el parámetro `@COD_LISTA_PRECIO_ARTICULO` al webservice `Insertar_Art_Ind` con la
      tool MCP `agregar_parametro_webservice` (tipo `INTEGER`, nullable, mismo nombre que el parámetro
      del procedure).

## 2. JS del formulario

- [x] 2.1 Editar `agregarIndividual()` en
      `JK3-ADA/Forms/100384964-funeraria_art/eventos/100384964-FORM_SCRIPTS.js` (evento ya existente,
      edición directa): agregar `COD_LISTA_PRECIO_ARTICULO: $("#ddlLisPre").val()` al objeto de
      parámetros que se envía a `WebserviceJKMT.Ejecutar("Insertar_Art_Ind", ...)`. Sin cambios en la
      firma de la función (`COD_ARTICULO`, `PRECIO_VENTA`) ni en sus 3 puntos de llamada.

## 3. Aplicación

- [x] 3.1 Pedir confirmación explícita del desarrollador antes de ejecutar el script de BD (1.1).
      Tras aplicarlo, mover el archivo a `db-scripts/funeraria_art/aplicados/` con prefijo de fecha.
      El cambio de webservice (1.2) y de JS (2.1) van después, en ese orden (procedure/webservice
      primero, para que el JS tenga a quién enviarle el parámetro).
- [x] 3.2 Tras 1.2, llamar a `compilar_y_previsualizar` y verificar en frío (releer el JSON del
      webservice, no confiar en el estado previo) que `Insertar_Art_Ind` quedó con el parámetro nuevo.

## 4. Verificación manual

Sin cambios de controles/eventos de UI nuevos — solo un parámetro más en una llamada ya existente. No
amerita Playwright (la suite es smoke, no valida el circuito de negocio) ni Testing con Claude in
Chrome salvo que se quiera explorar el flujo antes de confirmar.

- [x] 4.1 En PLENITEST, cargar un artículo individualmente en `funeraria_art` con `#ddlLisPre`
      apuntando a una lista de precios en UF (sin plan de venta modelo asociado) y confirmar que el
      artículo queda pesificado (`COD_MONEDA`/`COTIZACION`/`MONTO` acordes a la lista), cosa que hoy no
      pasa.
- [x] 4.2 Confirmar que un alta individual sin lista de precios seleccionada (`#ddlLisPre` vacío) sigue
      sin pesificar, igual que antes de este change (ninguna regresión para ese caso).
- [x] 4.3 Si hay un caso de prueba con plan de venta modelo asociado disponible, confirmar que ese
      camino (vía `COD_PLAN_VENTA_MODELO`) sigue funcionando igual que antes.
