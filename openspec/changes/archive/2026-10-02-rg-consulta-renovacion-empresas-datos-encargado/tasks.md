## 1. Preparación

- [x] 1.1 Obtener el DDL actual de `PROC_GET_VENC_RENOV_CONT_SS` con `extract_ddl` (procedure) y
  guardarlo en
  `db-scripts/consulta_renovacion_empresas/pendientes/original_proc_get_venc_renov_cont_ss.sql` como
  rollback. Verificación: el archivo existe y declara las 17 columnas de salida actuales, de
  `ABREVIATURA_PLAN` a `DESCUENTO_ACUMULADO`.

## 2. Base de datos (SP)

- [x] 2.1 Escribir el script en
  `db-scripts/consulta_renovacion_empresas/pendientes/alter_proc_get_venc_renov_cont_ss.sql`,
  partiendo del DDL de la 1.1. El script:
  - agrega al final de `RETURNS`, en este orden: `NOMBRE_ENCARGADO VARCHAR(71)`,
    `TELEFONOS_ENCARGADO VARCHAR(103)`, `CORREOS_ENCARGADO VARCHAR(306)`,
    `FECHA_ULT_RENOVACION TIMESTAMP` y `JEFE_VENDEDOR VARCHAR(50)`;
  - suma `E.COD_EMPLEADO_RESPONSABLE`, `E.TELEFONO`, `E.FAX`, `E.EMAIL`, `E.EMAIL2` y `E.EMAIL3` al
    `FOR` principal;
  - calcula por contrato `FECHA_ULT_RENOVACION` y `JEFE_VENDEDOR` con subselects (Decisiones 2 a 4
    de `design.md`);
  - resetea las variables nuevas a `NULL` en cada iteración (Decisión 5);
  - actualiza el encabezado (Nombre/Descripción/Última modificación) con referencia al ticket
    #74522.

  **No ejecutarlo:** queda pendiente hasta que el desarrollador lo confirme explícitamente (flujo de
  `db-scripts/README.md`). Verificación: un diff contra el original muestra los parámetros y las 17
  columnas actuales sin cambios.
- [x] 2.2 Cuando el desarrollador confirme que el script quedó aplicado, ejecutar
  `SELECT * FROM PROC_GET_VENC_RENOV_CONT_SS('<desde>', '<hasta>')` en DESARROLLO, con un rango que
  incluya contratos reales (por ejemplo, 13264 o 13310, que tienen `TELEFONO`, `FAX` y `EMAIL`
  cargados). Verificación:
  - las 5 columnas nuevas aparecen al final del resultado;
  - la cantidad de filas es igual a la de la versión anterior con el mismo rango;
  - `TELEFONOS_ENCARGADO` y `CORREOS_ENCARGADO` no tienen ` / ` sobrante;
  - `JEFE_VENDEDOR` de un contrato cuyo vendedor está en el equipo 2 da "ORLANDO SUAREZ";
  - el único contrato con renovación registrada trae su `FECHA_HORA_REALIZO` máxima en todas sus
    filas.

## 3. Formulario `abm/consulta_renovacion_empresas`

- [x] 3.1 Llamar a `agregar_columna_grilla` 5 veces sobre `GRILLA_RENOVACIONES_EMPRESAS` (control
  111749826). Todas visibles y de solo lectura:
  - `NOMBRE_ENCARGADO`, "Nombre encargado", orden 16
  - `TELEFONOS_ENCARGADO`, "Teléfonos encargado", orden 17
  - `CORREOS_ENCARGADO`, "Correos encargado", orden 18
  - `FECHA_ULT_RENOVACION`, "Última renovación", orden 19
  - `JEFE_VENDEDOR`, "Jefe vendedor", orden 20

  Verificación: cada llamada responde OK con el ID de la columna creada.
- [x] 3.2 Editar `eventos/111741561-111749824-BTNBUSCAR_CLICK.js` (evento existente). Dentro del
  `forEach` del callback, agregar el formateo de `item.FECHA_ULT_RENOVACION` (`TIMESTAMP`): si es
  `null`, `""`; si no, `moment(...).format("DD/MM/YYYY")`, igual que `FECHA_PROXIMA_RENOVACION`.
  Verificación: el `.js` se guarda sin errores de sintaxis y el diff solo toca esas líneas.
- [x] 3.3 Ejecutar `compilar_y_previsualizar` (formId 111741561) y esperar `exitoso: true`. Después,
  con una lectura nueva de los archivos, buscar los 5 `CAMPO` nuevos de
  `GRILLA_RENOVACIONES_EMPRESAS` en `form.json` y confirmar sus encabezados en `form.html`.
  Verificación: las 5 columnas aparecen con el título y el orden esperados.
- [x] 3.4 (Opcional, solo con confirmación explícita) El webservice `PROC_GET_VENC_RENOV_CONT_SS` se
  usa en `BTNBUSCAR_CLICK` pero no está declarado en `dependencias/dependencias.json`. Mostrarle al
  desarrollador una tabla con el faltante y, si lo aprueba, linkearlo con
  `linkear_webservice_formulario`. Verificación: el webservice aparece en `dependencias.json`, o
  queda registrado que el desarrollador no quiso linkearlo.
- [x] 3.5 Reubicar las columnas nuevas entre "Cantidad solicitudes" y "Total plan" (Decisión 8 de
  `design.md`). Con `modificar_columna_grilla` sobre `GRILLA_RENOVACIONES_EMPRESAS` (control
  111749826), cambiar solo la propiedad `POSICION`:
  - columna 16 (`NOMBRE_ENCARGADO`) → `POSICION` 15
  - columna 17 (`TELEFONOS_ENCARGADO`) → 16
  - columna 18 (`CORREOS_ENCARGADO`) → 17
  - columna 19 (`FECHA_ULT_RENOVACION`) → 18
  - columna 20 (`JEFE_VENDEDOR`) → 19
  - columna 14 (`TOTAL_PLAN`) → 20

  Después, ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`. Verificación: en una lectura
  nueva de `form.json`, ordenando las columnas por `POSICION`, el orden es: `ABREVIATURA_PLAN` … 
  `CANTIDAD_SOLICITUDES` (posiciones 1 a 14, sin cambios), las 5 nuevas (15 a 19) y `TOTAL_PLAN` (20).

## 4. Testing automatizado (Playwright)

- [x] 4.1 `consulta_renovacion_empresas` (111741561) ya está en `playwright/formularios.json`, así
  que lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`) y no hay spec puntual que
  escribir. Correr `npm test -- -g "consulta_renovacion_empresas"` desde `playwright/`, con el
  toolchain aparte y nunca con `npm install` en el disco montado. Verificación: el smoke da verde.
  Esto solo confirma que el formulario abre y que los controles responden; no valida los datos.

## 5. Testing con Claude in Chrome

> Las tareas 5.1 y 6.1 quedan reemplazadas por 7.6 (las columnas cambian con el ajuste de la
> sección 7); no ejecutarlas sobre la versión con campos concatenados.

- [x] 5.1 Abrir `abm/consulta_renovacion_empresas` en DESARROLLO y buscar con un rango de
  `FECHA_PROXIMA_RENOVACION` que incluya contratos reales con teléfonos y correos (13264, 13310 o
  similares) y, si es posible, el contrato con renovación registrada y uno con jefe de equipo.
  **En DESARROLLO ningún contrato tiene `COD_EMPLEADO_RESPONSABLE`**, así que "Nombre encargado" va a
  salir vacío. Hay que avisarlo y validarlo en Plenitud o con un dato de prueba que confirme el
  desarrollador. Verificación:
  - teléfonos, correos y jefe se ven en la grilla;
  - "Última renovación" sale en `DD/MM/YYYY` o vacía, nunca "Invalid date";
  - el buscador filtra por correo.

## 6. Verificación manual

- [x] 6.1 Hacer una búsqueda con resultados, exportar con `btnExportar` y abrir "Datos
  renovaciones.xlsx". Verificación: el archivo tiene las columnas `NOMBRE_ENCARGADO`,
  `TELEFONOS_ENCARGADO`, `CORREOS_ENCARGADO`, `FECHA_ULT_RENOVACION` y `JEFE_VENDEDOR` con los mismos
  valores que la grilla. El desarrollador lo confirma, preferentemente con una captura del Excel.

## 7. Ajuste por pedido del cliente (campos separados y `GESTOR_DE_CARTERA`)

- [x] 7.1 Obtener con `extract_ddl` el DDL hoy aplicado de `PROC_GET_VENC_RENOV_CONT_SS` y guardarlo en
  `db-scripts/consulta_renovacion_empresas/pendientes/rollback_v1_proc_get_venc_renov_cont_ss.sql`
  como rollback del ajuste. Verificación: el archivo declara las 17 columnas originales más
  `NOMBRE_ENCARGADO`, `TELEFONOS_ENCARGADO`, `CORREOS_ENCARGADO`, `FECHA_ULT_RENOVACION` y
  `JEFE_VENDEDOR`.
- [x] 7.2 Escribir
  `db-scripts/consulta_renovacion_empresas/pendientes/alter_proc_get_venc_renov_cont_ss_v2.sql`,
  partiendo del DDL de la 7.1 (Decisiones 2, 6 y 9 de `design.md`). El script:
  - deja al final de `RETURNS`, en este orden: `GESTOR_DE_CARTERA VARCHAR(71)`,
    `TELEFONO_ENCARGADO VARCHAR(50)`, `FAX_ENCARGADO VARCHAR(50)`, `EMAIL_ENCARGADO VARCHAR(100)`,
    `EMAIL2_ENCARGADO VARCHAR(100)`, `EMAIL3_ENCARGADO VARCHAR(100)`, `FECHA_ULT_RENOVACION TIMESTAMP`
    y `JEFE_VENDEDOR VARCHAR(50)`, quitando `NOMBRE_ENCARGADO`, `TELEFONOS_ENCARGADO` y
    `CORREOS_ENCARGADO`;
  - elimina la lógica de concatenación: cada campo de `ENTIDADES` va directo a su columna, y un valor
    vacío (`TRIM(...) = ''`) se devuelve como `NULL`;
  - evita arrastre entre contratos: `TELEFONO_ENCARGADO`, `FAX_ENCARGADO` y `EMAIL*_ENCARGADO` se
    cargan en cada fila del `FOR SELECT ... INTO` principal (incluso en `NULL`), y
    `GESTOR_DE_CARTERA`, `FECHA_ULT_RENOVACION` y `JEFE_VENDEDOR` se resetean a `NULL` al inicio de
    cada iteración;
  - actualiza el encabezado (Última modificación) con referencia al ticket #74522.

  **No ejecutarlo:** queda pendiente hasta que el desarrollador lo confirme explícitamente.
  Verificación: un diff contra la 7.1 muestra los parámetros y las 17 columnas originales sin cambios.
- [x] 7.3 Cuando el desarrollador confirme que el script quedó aplicado, ejecutar
  `SELECT * FROM PROC_GET_VENC_RENOV_CONT_SS('<desde>', '<hasta>')` con el mismo rango usado en la
  2.2 (contratos 13264 / 13310). Verificación:
  - las 8 columnas aparecen al final, en el orden de la 7.2;
  - la cantidad de filas es igual a la de la versión anterior;
  - `TELEFONO_ENCARGADO`, `FAX_ENCARGADO` y `EMAIL*_ENCARGADO` traen cada uno su valor de `ENTIDADES`,
    sin ` / `, y `NULL` cuando el origen está vacío;
  - `FECHA_ULT_RENOVACION` y `JEFE_VENDEDOR` dan los mismos valores que en la 2.2.
- [x] 7.4 Ajustar `GRILLA_RENOVACIONES_EMPRESAS` (control 111749826), todas visibles y de solo
  lectura (Decisiones 8 y 9). **No depende de la 7.3:** se puede hacer antes de aplicar el script v2;
  hasta entonces, las columnas cuyo `CAMPO` el SP todavía no devuelve se ven vacías.
  - con `modificar_columna_grilla`: orden 16 → `GESTOR_DE_CARTERA` / "Gestor de cartera"; orden 17 →
    `TELEFONO_ENCARGADO` / "Teléfono"; orden 18 → `EMAIL_ENCARGADO` / "Email";
  - con `agregar_columna_grilla`: `FAX_ENCARGADO` / "Fax", `EMAIL2_ENCARGADO` / "Email 2",
    `EMAIL3_ENCARGADO` / "Email 3";
  - si `modificar_columna_grilla` no permite cambiar `CAMPO`: eliminar las columnas de orden 16 a 18
    con `eliminar_columna_grilla` y crear las 6 columnas de contacto con `agregar_columna_grilla`;
  - reubicar con `modificar_columna_grilla` (solo `POSICION`): `GESTOR_DE_CARTERA` 15,
    `TELEFONO_ENCARGADO` 16, `FAX_ENCARGADO` 17, `EMAIL_ENCARGADO` 18, `EMAIL2_ENCARGADO` 19,
    `EMAIL3_ENCARGADO` 20, `FECHA_ULT_RENOVACION` 21, `JEFE_VENDEDOR` 22, `TOTAL_PLAN` 23.

  Verificación: cada llamada responde OK.
- [x] 7.5 Ejecutar `compilar_y_previsualizar` (formId 111741561) y esperar `exitoso: true`. Con una
  lectura nueva de `form.json`, ordenando por `POSICION`: posiciones 1 a 14 sin cambios, las 8 nuevas
  en 15 a 22 y `TOTAL_PLAN` en 23; ninguna columna con `CAMPO` `NOMBRE_ENCARGADO`,
  `TELEFONOS_ENCARGADO` o `CORREOS_ENCARGADO`. Confirmar los encabezados en `form.html`.
- [x] 7.6 Re-test (reemplaza 5.1 y 6.1): correr el smoke Playwright (`npm test -- -g
  "consulta_renovacion_empresas"`); con Claude in Chrome buscar en DESARROLLO con el rango de la 7.3 y
  verificar que teléfono, fax y correos se ven en columnas separadas, "Última renovación" en
  `DD/MM/YYYY` o vacía, y que el buscador filtra por correo ("Gestor de cartera" saldrá vacío en
  DESARROLLO: validarlo en Plenitud o con dato de prueba confirmado por el desarrollador). Exportar
  con `btnExportar` y confirmar que "Datos renovaciones.xlsx" trae las 8 columnas con los mismos
  valores que la grilla.
