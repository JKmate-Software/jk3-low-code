## 1. Preparación

- [x] 1.1 Tomar el formulario `abm/verCertificadosAutogestion` (COD_PROCESO_SISTEMA `1123530007`)
      para desarrollo (no solo inspección) y leer su `AGENTS.md` antes de tocar nada — verificar
      ahí el protocolo específico de este formulario para editar eventos ya existentes.
- [x] 1.2 Liberar el modo inspección previo del formulario si sigue activo
      (`liberar_inspeccion_formulario`), una vez tomado para desarrollo.

## 2. Implementación

- [x] 2.1 Editar directamente el archivo `.js` del evento `FORM_SCRIPTS` (evento ya existente, no
      requiere `crear_evento_*`) reemplazando el cuerpo de `abrirCertificadoContrato(codConfiguracion)`
      para que arme la misma URL
      (`https://ventas.ramonoviedo.com.ar:9090/cliente/contrato/contratopdf?codConfiguracion=<codConfiguracion>`)
      y la abra con `window.open(url, "_blank")`, sin manipular `IFRAME_CERTIFICADO` ni mostrar
      `MODAL_CERTIFICADO`. Verificar leyendo el archivo guardado que el cuerpo de la función quedó
      sin referencias a `$("#MODAL_CERTIFICADO")` / `$("#IFRAME_CERTIFICADO")` / `$("#CERTIFICADO_SPINNER")`.
- [x] 2.2 Editar directamente el archivo `.js` del evento `FORM_ONLOAD` (evento ya existente) para
      agregar `FuncionesGrillas.ocultarSeleccion("GRID_CONTRATOS");` antes de la llamada a
      `WebserviceJKMT.Ejecutar("PROC_GET_CONFI_CUOTA_PER_X_CLIE", ...)`. Verificar leyendo el
      archivo guardado que la línea quedó antes del `WebserviceJKMT.Ejecutar`.

## 3. Compilación y verificación

- [x] 3.1 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true`.
- [x] 3.2 Releer en frío (no confiar en el estado previo) los archivos `eventos/*-FORM_SCRIPTS.js`
      y `eventos/*-FORM_ONLOAD.js` regenerados, y buscar en `form.html` el control
      `GRID_CONTRATOS`/`ACCION_CERTIFICADO` para confirmar que el cambio quedó reflejado en la
      versión compilada.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear/actualizar `playwright/specs/ver_certificados_autogestion.spec.js` con un caso que
      haga click en el botón "Imprimir" de una fila de `GRID_CONTRATOS` y verifique (vía
      `page.waitForEvent("popup")` o equivalente) que se abre una pestaña/página nueva con la URL
      `https://ventas.ramonoviedo.com.ar:9090/cliente/contrato/contratopdf?codConfiguracion=<...>`,
      y que la modal `MODAL_CERTIFICADO` no queda visible.
- [x] 4.2 Agregar al mismo spec un caso que cargue el formulario y verifique que `GRID_CONTRATOS`
      no renderiza columna de selección (ausencia de `input[type="checkbox"][name="_CLAVE_PRIMARIA"]`
      / celda `select-checkbox` en la tabla).
