## 1. Script de base de datos (pendiente de confirmación)

- [x] 1.1 Escribir el `CREATE OR ALTER PROCEDURE PROC_PLANES_CONTRATO_VENTASSTMP` en
      `db-scripts/visualizacion_datos_contratos_ss2/pendientes/alter-proc-planes-contrato-ventasstmp-nro-documento.sql`,
      partiendo del DDL actual (`extract_ddl`) y agregando solo lo siguiente (ver `design.md` -- Decisions 2 a 4):
      - `NRO_DOCUMENTO VARCHAR(60)` como último campo del `RETURNS`.
      - En el `SELECT` del bloque `PRINCIPALES`, la expresión
        `IIF(COALESCE(CL.TIPO_DOCUMENTO, '') <> '', CL.TIPO_DOCUMENTO || ' ', '') || CL.NRO_DOCUMENTO`
        al final, con `:NRO_DOCUMENTO` al final del `INTO`.
      - `NRO_DOCUMENTO = NULL;` junto al reseteo existente de `COD_CLIENTE`/`EDAD`/`CLIENTE`/`CATEGORIA`,
        antes del bloque `ADICIONALES_GRP`.
      - El DDL anterior completo como comentario al pie, para rollback.
      Verificación: el script existe en `pendientes/` y no se ejecuta todavía. Los parámetros de
      entrada y los 12 campos existentes del `RETURNS` quedan idénticos en nombre, tipo y orden.
- [x] 1.2 Pedirle confirmación explícita al desarrollador antes de ejecutar el script (regla de
      "Seguridad de datos" de `CLAUDE.md`).
      Verificación: confirmación registrada en la conversación o en la tarea JKmate #6182 antes de
      pasar a 1.3.
- [x] 1.3 Una vez confirmado, aplicar el script. `query_database` no admite DDL, así que el
      desarrollador lo corre manualmente. Cuando confirme que lo aplicó, releer el SP con
      `extract_ddl` y mover el archivo a
      `db-scripts/visualizacion_datos_contratos_ss2/aplicados/AAAAMMDD-alter-proc-planes-contrato-ventasstmp-nro-documento.sql`.
      Verificación: `extract_ddl` coincide con el script, el archivo está en `aplicados/` con el
      prefijo de fecha, y
      `SELECT NRO_DOCUMENTO, CLIENTE FROM PROC_PLANES_CONTRATO_VENTASSTMP(<cod>, 1, 0, 0)` devuelve
      el documento con formato tipo + número para un contrato de prueba.
      (Hecho: el desarrollador corrió el script manualmente. `extract_ddl` coincide. Contrato 652207: principales
      con "D.N.I. 663333444" y demás, ADIC IND con NULL. Movido a `aplicados/20260928-alter-proc-planes-contrato-ventasstmp-nro-documento.sql`.)

## 2. Estructura del formulario (HTMLBOX)

- [x] 2.1 Con `modificar_control` sobre el HTMLBOX `PLANES_PRINCIPALES`
      (`COD_PROCESO_SISTEMA_CONTROL` 100841693), actualizar su `TEXTO` para insertar
      `<th id="col_nro_documento" scope="col">Nro documento</th>` entre el `<th>` de "Plan" y el de
      `id="col_importe"`, sin tocar el resto del HTML.
      Verificación: la respuesta de la tool es exitosa y el `TEXTO` devuelto o releído contiene el
      `<th>` nuevo en esa posición.

## 3. JS del evento FORM_SCRIPTS

- [x] 3.1 En `eventos/100841134-FORM_SCRIPTS.js`, función `generarDatosContrato()`, agregar en
      ambas variantes de fila (rama `PRJ_COL_JDPAZ` y `else`) la celda
      `'<td>' + (resultados[i].NRO_DOCUMENTO == null ? "" : resultados[i].NRO_DOCUMENTO) + '</td>'`
      entre la celda de `DESCRIPCION` y la de `IMPORTE`. Usar jQuery y `let`, igual que el resto del
      archivo (convenciones de `jk3-javascript-conventions`).
      Verificación: las dos líneas de `append` tienen una celda más, ubicada entre `DESCRIPCION` e
      `IMPORTE`.
- [x] 3.2 Aplicar el mismo cambio en `generarDatosContratoJardines()` (hoy no se invoca; es solo
      por coherencia, su SP `PROC_PLANES_CONTRATO_VENTASS` ya devuelve `NRO_DOCUMENTO`).
      Verificación: la línea de `append` de esa función tiene la celda nueva entre `DESCRIPCION` e
      `IMPORTE`.
- [x] 3.3 Si la edición directa del `.js` falla por el mtime del VFS, escribir el archivo en el
      scratchpad y copiarlo con `cp` (ver memoria "VFS: escribir eventos .js").
      Verificación: al releer el archivo en `eventos/`, contiene los cambios de 3.1 y 3.2.

## 4. Compilación y verificación en frío

- [x] 4.1 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true`. Es obligatorio aunque se
      haya editado un evento existente.
      Verificación: la respuesta es `exitoso: true`, y al releer `form.json`/`form.html` en frío,
      buscando `tabla_planes_principales`, aparece el `<th id="col_nro_documento">` entre "Plan" e
      "Importe".

## Testing automatizado (Playwright)

- [x] 5.1 Crear `playwright/specs/visualizacion_datos_contratos_ss2.spec.js` con estos casos:
      - Con un `COD_CONFIGURACION` de prueba, el `thead` de `#tabla_planes_principales` tiene
        "Nro documento" como quinta columna, entre "Plan" e "Importe".
      - Cada `tr` del `tbody` tiene la misma cantidad de `td` que `th` visibles, y la quinta celda
        coincide con `TIPO NRO` del integrante, sin "null" ni "undefined".
      Verificación: el spec pasa contra la instancia DESARROLLO.
      (Hecho: 2/2 tests OK con el contrato por defecto 652207, titular "D.N.I. 663333444".)

## Testing con Claude in Chrome

- [x] 6.1 Si Playwright no puede fijar un contrato con integrantes sin tipo o sin número de
      documento, abrir el formulario con un contrato que tenga esos casos y comprobar la celda
      (solo número, o vacía).
      Verificación: descripción de lo observado registrada en la conversación.
      (Cubierto con el mismo spec de Playwright y no con Claude in Chrome: con
      `COD_CONFIGURACION_TEST=652250 DOCUMENTO_TITULAR_TEST=""`, un contrato con documentos vacíos, pasa 2/2:
      celdas vacías y sin "null"/"undefined". El caso "sin tipo, solo número" quedó validado solo a
      nivel SP, porque la expresión IIF/COALESCE está verificada en `extract_ddl`. No se buscó un contrato con ese dato.)

## Verificación manual

- [x] 7.1 Con `PRJ_COL_JDPAZ` activo (instancia o cliente JDPAZ), abrir el formulario y confirmar
      que "Nro documento" aparece entre "Plan" y "Valor $", que "Ciudad de prestacion servicio"
      sigue visible y que las columnas están alineadas.
      Verificación: confirmación del desarrollador, de preferencia con captura.
- [x] 7.2 Generar un reporte consumidor del SP (`crm_reporte_contrato_tmp`) para un contrato de
      prueba después de aplicar el script.
      Verificación: el desarrollador confirma que el reporte se genera sin errores y con el mismo
      contenido que antes, salvo los adicionales individuales duplicados, que se validan en 8.5.

## 8. Deduplicar adicionales individuales en PROC_PLANES_CONTRATO_VENTASSTMP (revertido en el grupo 9)

Se implementó y validó, pero se revierte: ocultaba contrataciones reales (642731) y cambiaba los reportes. Ver `design.md` -- Decision 7.

- [x] 8.1 Escribir el `CREATE OR ALTER PROCEDURE PROC_PLANES_CONTRATO_VENTASSTMP` en
      `db-scripts/visualizacion_datos_contratos_ss2/pendientes/alter-proc-planes-contrato-ventasstmp-dedup-adic-ind.sql`,
      partiendo del DDL actual (`extract_ddl`, que ya incluye `NRO_DOCUMENTO`). Solo se agrega al
      `WHERE` del bloque `ADICIONALES_IND` el `NOT EXISTS` de `design.md` -- Decision 7, y al pie va
      el DDL anterior como comentario para rollback.
      Verificación: el script existe en `pendientes/`. Frente al DDL actual, solo cambia el `WHERE`
      de `ADICIONALES_IND`: firma, `RETURNS` y los otros dos bloques quedan idénticos.
- [x] 8.2 Pedirle confirmación explícita al desarrollador antes de ejecutar el script.
      Verificación: confirmación registrada en la conversación o en la tarea JKmate #6182.
- [x] 8.3 El desarrollador corre el script manualmente (`query_database` no admite DDL). Cuando
      confirme, releer el SP con `extract_ddl` y mover el archivo a
      `aplicados/AAAAMMDD-alter-proc-planes-contrato-ventasstmp-dedup-adic-ind.sql`.
      Verificación:
      - `PROC_PLANES_CONTRATO_VENTASSTMP(650303, 0, 0, 1)` devuelve el plan 46 del orden 1 una sola vez;
      - 642696 lo devuelve con `IMPORTE = 38000`;
      - 648345 orden 1 devuelve los planes 46 y 50;
      - 639411 devuelve las mismas 3 filas que antes.
      (Hecho: el desarrollador confirmó y corrió el script manualmente. El fuente del SP contiene el
      `NOT EXISTS`. 639411: 3 filas, igual que antes. 642721: plan 46 una vez (38000; antes 2).
      642696: una fila de plan 46 por integrante (38000 y 45000). 648345: 4 integrantes con 46 y 50
      cada uno, 8 filas (antes 14). 650303: una fila por integrante. En toda la TEMP no queda ningún
      grupo repetido en la salida. Movido a
      `aplicados/20260928-alter-proc-planes-contrato-ventasstmp-dedup-adic-ind.sql`.)
- [x] 8.4 Agregar a `playwright/specs/visualizacion_datos_contratos_ss2.spec.js` un test que abra un
      contrato con copias (por defecto 650303) y verifique que `#tabla_planes_individuales` no tiene
      dos filas con el mismo nombre + plan.
      Verificación: el spec completo pasa contra DESARROLLO, corriendo solo ese archivo.
      (Hecho: 3/3 tests OK. Se usa 648463 por defecto en lugar de 650303 porque 650303 tiene los
      nombres vacíos en `PRE_CONFIG_CLIENTE`: dos integrantes distintos con el mismo plan se verían
      iguales en la tabla. Override: `COD_CONFIGURACION_DUP_TEST`.)
- [x] 8.5 (Verificación manual) Generar `crm_reporte_contrato_tmp` para 642721.
      Verificación: el desarrollador confirma que el plan 46 aparece una sola vez y que el total
      bajó en 38000 respecto de antes del script.

(7.1, 7.2 y 8.5: el desarrollador confirmó en la conversación, el 2026-09-28, que las verificó y están OK. No adjuntó captura.)

## 9. Scripts de base de datos (pendientes de confirmación, uno por uno)

- [x] 9.1 Escribir en `db-scripts/visualizacion_datos_contratos_ss2/pendientes/alter-proc-planes-contrato-ventasstmp-revertir-dedup.sql`
      el `CREATE OR ALTER` de `PROC_PLANES_CONTRATO_VENTASSTMP` partiendo del DDL actual (`extract_ddl`) y quitando
      solo el `NOT EXISTS` de `ADICIONALES_IND`. Debe quedar igual al DDL de rollback que está al pie de
      `aplicados/20260928-alter-proc-planes-contrato-ventasstmp-dedup-adic-ind.sql` (con `NRO_DOCUMENTO`).
      Verificación: el script coincide con ese DDL de rollback.
- [x] 9.2 Escribir en `db-scripts/visualizacion_datos_contratos_ss2/pendientes/create-procs-adic-ind-beneficiarios.sql`
      los `CREATE OR ALTER PROCEDURE` de `PROC_LIST_ADIC_IND_CONTRATO_TMP` y `PROC_LIST_BENEF_ADIC_IND_TMP`, según
      `design.md` -- Decisions 7, 8 y 10 (con el encabezado Nombre / Descripción / Última modificación).
      Verificación: el script existe en `pendientes/` y cada nombre tiene como máximo 31 caracteres.
- [x] 9.3 Pedir confirmación explícita del script 9.1 y, por separado, del 9.2. Verificación: una confirmación
      por script en la conversación.
- [x] 9.4 El desarrollador corre cada script manualmente. Cuando confirme cada uno, releerlo con `extract_ddl` y
      moverlo a `aplicados/AAAAMMDD-<nombre>.sql`. Verificación:
      - `PROC_PLANES_CONTRATO_VENTASSTMP(642721, 0, 0, 1)` vuelve a devolver el plan 46 dos veces;
      - `PROC_LIST_ADIC_IND_CONTRATO_TMP(642731)` devuelve el plan 46 del orden 1 una vez, con `IMPORTE = 76000` y `CANT_BENEFICIARIOS = 2`;
      - `PROC_LIST_ADIC_IND_CONTRATO_TMP(642696)` devuelve el plan 46 del orden 1 con 38000 y `CANT_BENEFICIARIOS = 0`;
      - `PROC_LIST_ADIC_IND_CONTRATO_TMP(648345)` devuelve los planes 46 y 50 por integrante;
      - `PROC_LIST_BENEF_ADIC_IND_TMP(643201, 1, 46)` devuelve "prueba" y "PEPITO".

## 10. Webservices

- [x] 10.1 Con `crear_webservice_desde_procedure` (formId 100841134), crear y linkear `PROC_LIST_ADIC_IND_CONTRATO_TMP`
      y `PROC_LIST_BENEF_ADIC_IND_TMP`. Verificación: `listar_webservices_del_formulario` muestra los dos, y
      `consultar_parametros_webservice` coincide con los parámetros de cada SP.

## 11. Estructura del formulario (una tanda, después compilar)

- [x] 11.1 `modificar_control` sobre el HTMLBOX `PLANES_ADICIONALES_INDIVIDUALES` (100841695): agregar
      `<th scope="col">Beneficiarios</th>` como última columna, sin tocar el resto del `TEXTO`.
- [x] 11.2 `crear_control` de un `MODAL` (tipo 33) con `ID` `MODAL_BENEFICIARIOS` y título "Beneficiarios" en la
      raíz del formulario, y adentro un `SELGRID` (tipo 20) con `ID` `GRD_BENEFICIARIOS` y `RESPONSIVE` `col-md-12`.
- [x] 11.3 `agregar_columna_grilla` en `GRD_BENEFICIARIOS`: `NOMBRE` "Nombre", `DOCUMENTO` "Documento",
      `CATEGORIA` "Categoría" y `MONTO_ASEGURADO` "Monto asegurado".
- [x] 11.4 `compilar_y_previsualizar` (`exitoso: true`) y releer en frío `form.json`/`form.html` buscando
      `MODAL_BENEFICIARIOS`, `GRD_BENEFICIARIOS` y el `<th>` "Beneficiarios". Verificación: los tres presentes.

## 12. JS del evento FORM_SCRIPTS

- [x] 12.1 En `generarDatosContrato()`, reemplazar la llamada a `ws_crm_mostrar_planes_indiv_tmp` por
      `PROC_LIST_ADIC_IND_CONTRATO_TMP` y agregar al final de cada fila la celda "Beneficiarios": un botón
      `onclick="verBeneficiarios(ORDEN, COD_PLAN_SERVICIO_SOCIAL)"` si `CANT_BENEFICIARIOS > 0`, o vacía si no.
      La llamada anterior queda comentada con fecha, sin firma (convención de no borrar código).
- [x] 12.2 Agregar la función `verBeneficiarios(orden, codPlan)`: llama a `PROC_LIST_BENEF_ADIC_IND_TMP` con
      `COD_CONFIGURACION: CodConfiguracion`, llena `GRD_BENEFICIARIOS` con `FuncionesGrillas.llenarGrilla` y abre
      `$("#MODAL_BENEFICIARIOS").modal("show")`. Errores con `BSAlert`. En `FORM_ONLOAD`, agregar
      `FuncionesGrillas.ocultarSeleccion("GRD_BENEFICIARIOS")`.
- [x] 12.3 `compilar_y_previsualizar` y releer los `.js` en frío. Verificación: `exitoso: true` y los archivos
      contienen los cambios (el JS de eventos no aparece en `form.html`).

## 13. Testing automatizado (Playwright)

- [x] 13.1 Actualizar `playwright/specs/visualizacion_datos_contratos_ss2.spec.js`:
      - 642731: una fila del plan 46 del titular con importe 76000 y botón; la modal lista 2 beneficiarios;
      - 650303: sin botones en "Beneficiarios";
      - el test de "sin dos filas con el mismo integrante y plan" sigue pasando con 648463.
      Verificación: el spec completo pasa contra DESARROLLO, corriendo solo ese archivo.
      (Hecho: 5/5 tests OK. Para "sin botones" se usa 648463 en lugar de 650303: 650303 no tiene cabecera en
      `CONFIG_CUOTAS_PER_TEMP`, el primer webservice del formulario falla y no se carga ninguna tabla. Es un dato
      preexistente, no depende de este change. Se corrigió el ejemplo del escenario en el spec.)

## 14. Verificación manual

- [x] ~~14.1~~ (Descartada por decisión explícita del desarrollador el 2026-09-29: los reportes no se tocan ni se
      verifican en este change. La reversión quedó verificada a nivel SP en 9.4: `PROC_PLANES_CONTRATO_VENTASSTMP(642721, 0, 0, 1)`
      vuelve a devolver el plan 46 dos veces.) Generar `crm_reporte_contrato_tmp` para 642721 después de la reversión. Verificación: el desarrollador
      confirma que el plan 46 vuelve a aparecer como antes de la deduplicación (dos filas).
- [x] 14.2 Abrir la modal de beneficiarios en el navegador. Verificación: el desarrollador confirma que se ve bien
      (título, columnas, cierre) y que al abrirla para otro plan no quedan datos del anterior.

(14.2: el desarrollador la confirmó en la conversación el 2026-09-28, sin captura.)
