## 1. Relevamiento y respaldo

- [x] 1.1 Coordinar con el autor de `ap-movfondos-concepto-sin-default-y-fecha-carga` la edición de `eventos/1002011621-FORM_SCRIPTS.js` de `1002011621-movimientosfondos`, y avisarle al desarrollador 111746 que el browser 1111218 tiene la salida `CODIGO` duplicada (fuera de alcance). Verificación: confirmación de que se puede editar el archivo sin pisar su versión, y aviso enviado.
  - 2026-10-22: el desarrollador confirmó que habló con el autor y que se puede continuar, y que avisó lo de la salida `CODIGO` duplicada.
- [x] 1.2 Leer el `AGENTS.md` de `1002011621-movimientosfondos`, `1126613965-movimientosfondosV2` y `1111210266-ModificarMovimientoFondo` (ya montados). Verificación: reglas puntuales anotadas si contradicen este plan.
  - 2026-10-21: los tres `AGENTS.md` son idénticos salvo el nombre del formulario (guía genérica Low-Code). Ninguna regla contradice el plan: el JS existente se edita en `eventos/`, los browsers se linkean y se compila al final.
- [x] 1.3 Extraer el DDL actual de `PROC_BUSCAR_CUENTAS_FONDOS` con `isql -ch ISO8859_1 -x` (byte-exacto) a `db-scripts/movimientosfondos/rollback/proc_buscar_cuentas_fondos-rollback.sql`, con encabezado que indique change, ticket y charset. Verificación: el archivo existe y su cuerpo coincide con `extract_ddl` de `PROC_BUSCAR_CUENTAS_FONDOS`.
  - 2026-10-22: los scripts ya se habían aplicado, así que no se pudo extraer con `isql -x`. El rollback se armó con el DDL anterior que guardó y pasó el desarrollador. Su firma coincide con el envoltorio aplicado. El cuerpo coincide con `_JK3`, salvo el criterio de búsqueda y el comentario corregido.
- [x] 1.4 Verificar cómo leer lo tipeado antes de la lupa (Claude in Chrome contra DESARROLLO): en `abm/movimientosfondos`, tipear un texto en la columna "Cuenta" de una fila nueva de `GRILLA_CUENTAS_DEBITAR` y, al hacer clic en la lupa, comprobar si `FuncionesGrillas.fila('GRILLA_CUENTAS_DEBITAR', fila).CUENTA` devuelve ese texto o si hay que leer el input de la celda; repetir con `GRILLA_CUENTAS_ACREDITAR`, con `movimientosfondosV2` y con el control `CUENTA` de `ModificarMovimientoFondo` (`$("#CUENTA").val()`). Verificación: forma de lectura anotada por formulario en este archivo. Si en alguno no se puede leer, frenar y decidir con el desarrollador.
  - 2026-10-22: por decisión del desarrollador, Claude in Chrome se reemplaza por prueba manual. Se implementó con `FuncionesGrillas.fila(...).CUENTA` en las grillas y `$("#CUENTA").val()` en `ModificarMovimientoFondo`. Queda por confirmar en el paso 0 de `docs/testing/rg-ticket-74937-guia-prueba-manual.md`.
  - 2026-10-22: el desarrollador confirmó en la prueba manual que el texto tipeado llega al browser en los tres formularios.
- [x] 1.5 Registrar la línea base: `COUNT(*)` y lista de `COD_CUENTA` de `PROC_BUSCAR_CUENTAS_FONDOS` para `(0, 23, NULL, NULL, NULL, 1, NULL, NULL, NULL, 1)` (hoy 859 filas), `(0, 23, NULL, NULL, NULL, 1, NULL, NULL, NULL, 0)`, `(0, -1, -1, -1, -1, -1, -1, -1, NULL, 1)` y una combinación con `FILTRO_TIPO_COMPROBANTE` real de un tipo de comprobante de la empresa 23. Usar `firebird-lectura` o `query_database`. Verificación: resultados anotados en este archivo.
  - 2026-10-21, con `query_database` (`firebird-lectura` no autentica). El conjunto de `COD_CUENTA` se compara por cantidad, suma, mínimo y máximo:

    | Caso | Parámetros | Filas | SUM(COD_CUENTA) | MIN | MAX |
    |---|---|---|---|---|---|
    | A | `(0, 23, NULL, NULL, NULL, 1, NULL, NULL, NULL, 1)` | 859 | 918049773464 | 1093 | 1073742931 |
    | B | `(0, 23, NULL, NULL, NULL, 1, NULL, NULL, NULL, 0)` | 859 | 918049773464 | 1093 | 1073742931 |
    | C | `(0, -1, -1, -1, -1, -1, -1, -1, NULL, 1)` | 884 | 944893336558 | 1093 | 1073742931 |
    | D debe | `(0, 23, NULL, NULL, NULL, 1, NULL, 1073741833, NULL, 1)` | 859 | 918049773464 | 1093 | 1073742931 |
    | D haber | `(0, 23, NULL, NULL, NULL, 1, NULL, 1073741833, NULL, 0)` | 859 | 918049773464 | 1093 | 1073742931 |

    Tipo de comprobante 1073741833: el que tiene más cuentas asociadas de la empresa 23 (869).

## 2. Base de datos (scripts en `db-scripts/movimientosfondos/pendientes/`)

- [x] 2.1 Crear `PROC_BUSCAR_CUENTAS_FONDOS_JK3` con `db-scripts/movimientosfondos/pendientes/proc_buscar_cuentas_fondos_jk3.sql`. Verificación: `extract_ddl` del SP muestra el parámetro `CRITERIO_BUSQUEDA` y la condición de criterio en el `WHERE`.
  - 2026-10-22: lo aplicó a mano el desarrollador en DESARROLLO. `extract_ddl` coincide con el script (con el comentario de las condiciones comentadas ya corregido). Registrado en `aplicados/20261022-proc_buscar_cuentas_fondos_jk3.sql`.
- [x] 2.2 Convertir `PROC_BUSCAR_CUENTAS_FONDOS` en envoltorio con `db-scripts/movimientosfondos/pendientes/proc_buscar_cuentas_fondos_envoltorio.sql` (requiere 1.3 y 2.1). Verificación: `extract_ddl` muestra la llamada a `PROC_BUSCAR_CUENTAS_FONDOS_JK3(..., NULL)` con la misma firma de entrada y salida.
  - 2026-10-22: lo aplicó a mano el desarrollador en DESARROLLO. `extract_ddl` muestra el envoltorio con la firma original. Registrado en `aplicados/20261022-proc_buscar_cuentas_fondos_envoltorio.sql`; respaldo en `rollback/20261022-proc_buscar_cuentas_fondos-rollback.sql`.
- [x] 2.3 Repetir las consultas de la línea base (1.5) sobre `PROC_BUSCAR_CUENTAS_FONDOS`. Verificación: mismos conteos y mismos `COD_CUENTA`. Si difieren, aplicar el rollback y frenar.
  - 2026-10-22, con `query_database` (`firebird-desarrollo` devolvió `SECURITY_ERROR`): los casos A, B, C, D debe y D haber coinciden con la tabla de 1.5 en filas, suma, mínimo y máximo (859/859/884/859/859).
- [x] 2.4 Probar el criterio en `PROC_BUSCAR_CUENTAS_FONDOS_JK3` con los escenarios de la spec: `NULL` y `'  '` (igual a la línea base), `'176'` (incluye 1073742133 y no la de código 17, salvo por descripción), `'01371895'` (incluye 1073742133), `'itau'` (incluye 1073741825, todas con "ITAU" en la descripción). Verificación: resultados anotados.
  - 2026-10-22, con `(0, 23, NULL, NULL, NULL, 1, NULL, NULL, NULL, 1, <criterio>)`:

    | Criterio | Filas | Resultado |
    |---|---|---|
    | `NULL` | 859 | suma 918049773464, igual a la línea base |
    | `'  '` | 859 | igual a la línea base |
    | `'176'` | 1 | 1073742133 (código 176, "BANCO FAMILIAR CTA 01371895-LUQUE"); no trae la de código 17 |
    | `'01371895'` | 1 | 1073742133 |
    | `'itau'` | 12 | incluye 1073741825 ("BANCO ITAU CTA CTE"); las 12 tienen "ITAU" en la descripción |
    | `'ZZXXQQ9'` (inexistente) | 0 | sin resultados |

## 3. Browser y formularios

- [x] 3.1 Crear el browser `PROC_BUSCAR_CUENTAS_FONDOS_JK3` con `crear_browser`: `SSQL` igual al del browser 1111218 cambiando el SP por `PROC_BUSCAR_CUENTAS_FONDOS_JK3` y agregando `@CRITERIO_BUSQUEDA` como undécimo argumento; con `agregar_parametro_entrada_browser`, los 10 parámetros de entrada del 1111218 (`FILTRO_EMPRESA`, `FILTRO_USUARIO1`, `FILTRO_USUARIO2`, `FILTRO_USUARIO_CAJA`, `FILTRO_IMPUTABLE`, `FILTRO_TRANSFERIBLE`, `FILTRO_TIPO_COMPROBANTE`, `FILTRO_TIPO_CUENTA` VarChar(10), `EXIGE_CUENTA_CAJA`, `ES_CUENTA_DEBE`) más `CRITERIO_BUSQUEDA` VarChar(50); con `agregar_columna_salida_browser`, `CODIGO` ("Código", posición 1), `DESCRIPCION` ("Cuenta", posición 2) y `TIPO_CUENTA` ("Tipo Cuenta", posición 3). Verificación: `consultar_browser_por_nombre` muestra el `SSQL` y en `FORMULARIOS_BROWSERS_ENTRADAS`/`_SALIDAS` figuran las 11 entradas y las 3 salidas.
  - 2026-10-22: browser 11174116 creado con el `SSQL` sobre `_JK3`, 11 entradas (orden 1 a 11, igual que el 1111218 más `CRITERIO_BUSQUEDA` VarChar(50)) y 3 salidas (`CODIGO`, `DESCRIPCION`, `TIPO_CUENTA`), verificadas en `FORMULARIOS_BROWSERS_ENTRADAS`/`_SALIDAS`. Como el 1111218, no tiene `COD_CUENTA` como salida: el callback recibe la fila completa.
- [x] 3.2 Linkear el browser a los tres formularios (1002011621, 1126613965, 1111210266) con `linkear_browser_formulario`. Verificación: `listar_browsers_del_formulario` lo muestra en los tres y `dependencias/dependencias.json` lo incluye.
  - 2026-10-22: linkeado en los tres formularios y presente en sus `dependencias.json`. El 1111218 no figuraba como dependencia de ninguno (preexistente, fuera de alcance).
- [x] 3.3 En `eventos/1002011621-FORM_SCRIPTS.js` (`abm/movimientosfondos`), en `seleccionarCuentaDebe` y `seleccionarCuentaHaber`: agregar `params.CRITERIO_BUSQUEDA` con el texto de la celda "Cuenta" recortado (según lo relevado en 1.4) y cambiar `BrowsersJKMT.Iniciar('PROC_BUSCAR_CUENTAS_FONDOS', ...)` por `'PROC_BUSCAR_CUENTAS_FONDOS_JK3'`, sin tocar los demás parámetros ni los callbacks. Escribir el código completo partiendo de la última versión en la BD (ver 1.1) y releerlo en frío contra el original. Verificación: el diff solo toca esas dos funciones.
  - 2026-10-22: `params.CRITERIO_BUSQUEDA = String(<fila>.CUENTA || "").trim().substring(0, 50)` (recorte a 50 por decisión del desarrollador) y el browser cambiado a `_JK3`. En `PROCESOS_SISTEMAS_EVENTOS` hay 2 versiones nuevas (409 y 410). El largo creció 104 y 106 caracteres, que son solo las líneas agregadas.
- [x] 3.4 Mismo ajuste en `eventos/1126613965-FORM_SCRIPTS.js` (`abm/movimientosfondosV2`, `seleccionarCuentaDebe`/`seleccionarCuentaHaber`). Verificación: igual que 3.3.
  - 2026-10-22: mismo cambio. Versiones nuevas 2 y 3, que suman 101 y 104 caracteres.
- [x] 3.5 Mismo ajuste en `eventos/1111210266-FORM_SCRIPTS.js` (`abm/ModificarMovimientoFondo`, `buscarCuenta()`, con el texto del control `CUENTA`). Verificación: el diff solo toca `buscarCuenta()`.
  - 2026-10-22: `params.CRITERIO_BUSQUEDA = String($("#CUENTA").val() || "").trim().substring(0, 50)` y el browser cambiado a `_JK3`. Versión 466, que suma 93 caracteres.
- [x] 3.6 Correr `compilar_y_previsualizar` en los tres formularios y, con `exitoso: true`, revisar `form.html` en una lectura fresca buscando `PROC_BUSCAR_CUENTAS_FONDOS_JK3` y `CRITERIO_BUSQUEDA`. Verificación: aparecen en las funciones modificadas de los tres.
  - 2026-10-22: los tres compilaron con `exitoso: true`. `form.html` no incluye el JS de `FORM_SCRIPTS` (tampoco `buscarCuenta` ni `seleccionarCuentaDebe`), así que se verificó en la última versión de `PROCESOS_SISTEMAS_EVENTOS`. Las tres contienen `PROC_BUSCAR_CUENTAS_FONDOS_JK3` y `CRITERIO_BUSQUEDA`.
- [x] 3.7 (agregada el 2026-10-22, detectada en la prueba manual) En `abm/movimientosfondosV2`, las columnas "Cuenta" (`SELECCIONARCUENTADEBE`, orden 2 de `GRILLA_CUENTAS_DEBITAR` 112661632, y `SELECCIONARCUENTAHABER`, orden 1 de `GRILLA_CUENTAS_ACREDITAR` 112661636) tenían `LONGITUD` 0. Eso se renderizaba como `maxlength="0"` y no dejaba escribir en la celda. Con `modificar_columna_grilla` se pasaron a `LONGITUD` 100, igual que en `movimientosfondos`. Verificación: compilación con `exitoso: true`; `form.json` con `LONGITUD` 100 y `form.html` con `maxlength="100"` en las dos columnas.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): los tres formularios están en `playwright/formularios.json`, así que los cubre el smoke genérico (`playwright/specs/_smoke.spec.js`) y no hay spec nuevo que escribir. Correr `npm test -- -g "movimientosfondos"` (incluye `movimientosfondosV2`) y `npm test -- -g "ModificarMovimientoFondo"` con el toolchain externo (ver `playwright/README.md`). Verificación: verde o exit code 78 justificado.
  - 2026-10-22, contra DESARROLLO desde `Z:` (el toolchain ya estaba instalado). La 4.1 se cerró con justificación, por decisión del desarrollador:
    - `ModificarMovimientoFondo`: ✓, código de salida 0.
    - `movimientosfondos`, `movimientosfondosV2` y `RevertirMovimientosFondos` (este último no está en el change): ✗, código de salida 1. Al abrir aparece el alert "No se pudo identificar el módulo activo." de `abm/FrameTalonario_SinJS`. Lo muestra cuando `_modulo` está vacío, porque el smoke abre el formulario por URL y no desde el menú de un módulo.
    - `movimientosfondos` también mostró `Maximum call stack size exceeded`. No se verificó contra la versión anterior. El change solo agregó una línea dentro de las funciones de la lupa, que no corren al abrir. Las pruebas manuales de 4.2 cubrieron los tres formularios sin errores.
    - Deuda del smoke genérico, fuera de este change: el ritual no puede probar formularios que dependen del módulo activo (`FrameTalonario_SinJS`).
- [x] 4.2 Testing con Claude in Chrome contra DESARROLLO (2026-10-22: reemplazado por la prueba manual del desarrollador con `docs/testing/rg-ticket-74937-guia-prueba-manual.md`, pasos 0 a 4).
  - 2026-10-22: el desarrollador confirmó que `abm/movimientosfondos` y `abm/ModificarMovimientoFondo` funcionan bien. En `abm/movimientosfondosV2` no se podía escribir en la celda (corregido en 3.7).
  - 2026-10-22: el desarrollador repitió la prueba en `abm/movimientosfondosV2` y anduvo. Pasos 0 a 3 de la guía OK. Falta el paso 4 (modal desde `abm/pagoaproveedores`).
  - 2026-10-22: paso 4 OK. Se probó con el usuario JAKEMATE, el proveedor LA CONSOLIDADA S.A. DE SEGUROS (1073741942), la factura 001-002-0000320 (FAC COMPRAS CC) y el tipo/talonario ORDEN DE PAGO CC (1073742161/463). Una factura AUTOFACTURA CDE no sirve: su único Pago asociado (433) no tiene `MOD_FONDOS` ni talonarios, y el modal queda sin tipo de comprobante. Es un dato de configuración, ajeno al change. En `abm/movimientosfondos`, con tipo de comprobante y talonario de la empresa 23, tipear en la columna "Cuenta" de debe y haber y hacer clic en la lupa:
  - `176`: ofrece BANCO FAMILIAR CTA 01371895-LUQUE;
  - `01371895`: la misma cuenta;
  - `itau`: cuentas ITAU;
  - un texto inexistente: sin resultados;
  - vacío: las mismas cuentas que hoy.

  Elegir una cuenta y confirmar que se carga en la fila igual que antes. Repetir un caso en `movimientosfondosV2`, en `ModificarMovimientoFondo` (control `CUENTA`) y en el modal abierto desde `abm/pagoaproveedores`. Verificación: capturas o descripción de lo visto, por formulario.
- [x] 4.3 Regresión de consumidores (2026-10-22: manual, paso 5 de la guía): abrir `abm/pagos_pasivos_financieros` (`selCuenta`, `selCuentasFondos`) y `abm/agregar_saldos_clientes_administrativos` (`cuentaFondoDebe`, `cuentaFondoHaber`). Verificación: las listas cargan igual que antes, sin errores de consola.
- [x] 4.4 Verificación manual: el desarrollador confirma, con captura o descripción explícita, los casos de 4.2 que Claude in Chrome no haya podido ejercitar.
  - 2026-10-22 (4.3): el desarrollador probó con JAKEMATE `abm/pagos_pasivos_financieros` (pasivo del 08/12/2021, ORDEN DE PAGO CC; `selCuenta` y `selCuentasFondos`) y `abm/agregar_saldos_clientes_administrativos` (cliente 1453517, COBRO FAC CTDO; `cuentaFondoDebe` y `cuentaFondoHaber`). Las listas cargaron sin errores.
  - 2026-10-22: todos los casos de 4.2 y 4.3 los ejercitó a mano el desarrollador y confirmó que no hubo errores.
