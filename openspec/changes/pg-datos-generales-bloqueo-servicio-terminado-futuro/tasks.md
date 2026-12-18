# Tasks

## 1. Reversión de la finalización (BD)

- [x] 1.1 Verificar que `db-scripts/consulta_serv_sepelio/rollback/PROC_REVERT_FINALIZ_SERV_SEP-rollback.sql`
      coincide con el DDL vigente (`extract_ddl`) inmediatamente antes de aplicar 1.2.
- [x] 1.2 Modificar `PROC_REVERT_FINALIZ_SERV_SEP` con
      `db-scripts/consulta_serv_sepelio/pendientes/PROC_REVERT_FINALIZ_SERV_SEP.sql`; verificar con
      `extract_ddl` que limpia `FECHA_HORA_FIN_SERV` y que el literal `'Reversión'` conserva el acento.

## 2. Bloqueo en funeraria_datos_generales

- [x] 2.1 En `eventos/1118515015-FORM_SCRIPTS.js`, agregar el estado de bloqueo y una función que, con
      `existePrecompilador("PRJ_FUTURO")` y `FECHA_HORA_FINALIZO` con valor, bloquee `ddlTipSer`,
      `ddlVendedor`, `ddlSuc`, `obsservsep` y `BTN_CONTINUAR`, y oculte `#plus` y `#minus`. Llamarla al
      final del callback de `cargarDatos()`. Verificar releyendo el archivo en frío contra el original.
- [x] 2.2 En `insertarEntidadPres()`, `agregarEntidadPrest()`, `eliminarEntidadPres()` y
      `guardarContinuar()`, cortar con `BSAlert` si el formulario está bloqueado. Verificar que no se
      llama a ningún webservice de grabación.
- [x] 2.3 Correr `compilar_y_previsualizar` (`exitoso: true`) y releer en frío el evento y `form.html`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar en `playwright/specs/funerariaDatosGenerales.spec.js` los casos: terminado con
      `PRJ_FUTURO` (bloqueado), no terminado con `PRJ_FUTURO` (editable) y terminado sin `PRJ_FUTURO`
      (editable). El spec puntual hace falta porque hay que sembrar `PCOD_SERVICIO_SEPELIO` en sesión.
- [ ] 3.2 Correr `npm test -- -g "funeraria_datos_generales"` desde el toolchain externo y verificar que
      pasa.

## 4. Verificación manual

- [ ] 4.1 Con confirmación del desarrollador: terminar un servicio de prueba, ver el formulario
      bloqueado, revertirlo y comprobar que la grilla muestra "Activo" y el formulario se puede editar.
