## 1. Prerequisitos a confirmar en el entorno Honduras

- [x] 1.1 Confirmar los valores reales de `D_PREFIJO`/`D_SUFIJO`/`D_SEPARADOR_MILES`/
      `D_SEPARADOR_DECIMAL`/`D_CANT_DECIMALES`/`D_NEGATIVO_ENTRE_PARENTESIS` en la instalación de
      Honduras (consulta a `CONFIGURACION_GENERAL` vía `query_database` o al desarrollador
      responsable del entorno); si están mal configurados, corregirlos ahí antes de continuar —
      verificar leyendo el valor resultante.
      > 2026-09-24 (DESARROLLO, por indicación del desarrollador): las `D_*` no están en
      > `CONFIGURACION_GENERAL`; las carga `inicializarFormatoMoneda()` (apiJKMT.js) desde
      > `PROC_GET_FORMATO__MONEDA`. Runtime: `D_PREFIJO="$ "`, `D_SUFIJO=""`, `D_SEPARADOR_MILES="."`,
      > `D_SEPARADOR_DECIMAL=","`, `D_CANT_DECIMALES=2`, `D_NEGATIVO_ENTRE_PARENTESIS=0`. Valores de
      > Honduras quedan para 5.2.
- [x] 1.2 Confirmar si `formatearNumeroinicio()` existe como global del framework en el entorno
      real (no está en el repositorio) — inspeccionar el objeto global cargado en runtime del
      formulario (por ejemplo desde la consola del navegador con el formulario abierto) y dejar
      registrado el resultado; determina si el paso 3.3 reemplaza dos usos o solo confirma que ya
      no se usa ninguno.
      > 2026-09-24: existe (confirmado por el desarrollador y en runtime, apiJKMT.js), pero no
      > usa `D_*` (`SeparadordeMiles()` con `toLocaleString('es-AR')`) → igual se deja de invocar.
- [x] 1.3 Confirmar el `COD_PROCESO_SISTEMA` real de `abm/consultageneralcliente` en la instancia
      Honduras conectada (puede diferir del `1002011519` visto en DESARROLLO) con
      `obtener_estado_formulario` o `search_objects`, y usarlo en las tasks siguientes.
      > 2026-09-24: confirmado por el desarrollador, `1002011519`.

## 2. Cambios estructurales del formulario (tools MCP)

- [x] 2.1 `modificar_columna_grilla` en GRILLA4 (`CONTROL_GRID_10020275_1` `SALDO`,
      `CONTROL_GRID_10020275_6` `IMPORTE`, `CONTROL_GRID_10020275_11` `IMPORTE_CONTRATO`):
      asignar `CLASS=jk_Moneda` — verificar releyendo cada columna con
      `obtener_estado_formulario`/lectura puntual del `ID` tras `compilar_y_previsualizar`.
- [x] 2.2 `modificar_columna_grilla` en GrillaContado (`CONTROL_GRID_10020289_3` `TOTAL`):
      asignar `CLASS=jk_Moneda`.
- [x] 2.3 `modificar_columna_grilla` en GrillaPagos (`CONTROL_GRID_10020305_5`
      `TOTAL_MOVIMIENTO`, `CONTROL_GRID_10020305_6` `TOTAL`): asignar `CLASS=jk_Moneda` en ambas.
- [x] 2.4 `modificar_columna_grilla` en GRILLA_PAGOS_CLI (`CONTROL_GRID_1117411083_3` `TOTAL`):
      asignar `CLASS=jk_Moneda`.
- [x] 2.5 `modificar_columna_grilla` en GRILLACUOTAS (`CONTROL_GRID_100841851_4` `MONTO`):
      asignar `CLASS=jk_Moneda`.
- [x] 2.6 `modificar_columna_grilla` en Cremaciones/`CONTROL_FORM_100841875`
      (`CONTROL_GRID_100841875_10` `TOTAL_FACTURADO`): asignar `CLASS=jk_Moneda`.
- [x] 2.7 `modificar_columna_grilla` en GRID_SALDO_FAVOR (`CONTROL_GRID_100391214_4` `SALDO`):
      asignar `CLASS=jk_Moneda`.
- [x] 2.8 `modificar_control` sobre `#SALDO`: cambiar de `INPUT INT` a texto de solo lectura y
      asignarle `CLASS=jk_Moneda`.
- [x] 2.9 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar en frío (releer
      `form.json`/`form.html` buscando cada `ID` puntual de 2.1–2.8, no listar el árbol completo)
      que las 10 columnas y el control `#SALDO` quedaron con `CLASS=jk_Moneda` y que `#SALDO` ya no
      es `input type="number"`.
      > 2026-09-24: la tool acepta la propiedad como `CLASE` (con `CLASS` devuelve éxito pero no
      > persiste). Efecto colateral: `modificar_columna_grilla` reescribió `POSICION`=`ORDEN`; se
      > restauró la `POSICION` original de cada columna (orden visual verificado idéntico). `ORDEN`
      > no se tocó. `#SALDO` → `COD_TIPO_CONTROL=1` + `CLASE=jk_Moneda`; solo lectura vía JS (3.6).
      > Además, en GRILLA4 y GrillaContado (casi todas las columnas con `POSICION=1`) el `<thead>`
      > estático quedó desalineado de `GRID_COLUMNAS` tras el UPDATE (empate resuelto por orden físico);
      > con OK del desarrollador se asignó `POSICION=ORDEN` a todas sus columnas (orden visual idéntico,
      > `ORDEN` intacto). Verificado: 0 grillas con `<thead>` ≠ `GRID_COLUMNAS`.

## 3. Ajustes de JS de eventos (`eventos/1002011519-FORM_SCRIPTS.js`)

- [x] 3.1 En `cargarCredCuoperPar()`: comentar (con fecha y desarrollador, no borrar) las llamadas
      a `formatearTexto()` sobre `SALDO`, `IMPORTE` e `IMPORTE_CONTRATO`, dejando el valor numérico
      crudo para la grilla — verificar releyendo el `.js` editado y confirmando que las columnas
      afectadas ya no pasan por `formatearTexto()`.
- [x] 3.2 En `cargarCremacionesPropuesta()`: comentar la llamada a `formatearTexto()` sobre
      `TOTAL_FACTURADO`, dejando el valor numérico crudo.
- [x] 3.3 En `cargarGRILLACUOTAS()`: comentar el wrapper `<span>` sobre `MONTO`, dejando el valor
      numérico crudo.
- [x] 3.4 En `cargarPagosClientes()`: comentar la llamada a `formatearNumeroinicio()` sobre
      `TOTAL`, dejando el valor numérico crudo (condicionado al resultado de 1.2 — si la función no
      existe en el entorno, esta línea ya está rota hoy y el comentario documenta también ese
      hallazgo).
- [x] 3.5 Reescribir `validarSaldoFavorCliente()`: reemplazar
      `"$" + formatearNumeroinicio(resultados[0].SALDO)` por un formateo basado en
      `D_PREFIJO`/`D_SEPARADOR_MILES`/`D_SEPARADOR_DECIMAL`/`D_CANT_DECIMALES` (usando los valores
      confirmados en 1.1), en las dos ramas `BSAlert`/`BSNotify`, y agregar la guarda
      `resultados && resultados.length > 0` antes de leer `resultados[0].SALDO` — verificar
      releyendo la función editada.
- [x] 3.6 Ajustar `cargarSaldoCliente()` para el nuevo tipo de control de `#SALDO` (texto de solo
      lectura en vez de `input type="number"`) manteniendo la carga de `resultados[0].SUM` —
      verificar releyendo la función editada.
      > 2026-09-24: `readonly` por JS, guarda de resultado vacío y `toFixed(D_CANT_DECIMALES)` para que
      > el override de `$.fn.val` muestre decimales. Runtime DESARROLLO (cliente 187797): alert
      > `$ 12.000,00`, `#SALDO` `readonly` con `jk_Moneda`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear/actualizar `playwright/specs/consultageneralcliente.spec.js`: caso "cliente con
      saldo a favor muestra alert formateado sin `$` hardcodeado" (AC-01), caso "cliente sin filas
      en `PROC_GET_SALDOS_A_FAVOR_PARAM` no muestra alert ni error en consola" (AC-02), caso
      "campo `#SALDO` muestra importe formateado" (AC-04), caso "columnas monetarias de al menos
      dos de las 7 grillas muestran importe formateado y alineado a la derecha" (AC-05), caso
      "importe en cero se muestra como `0.00`, no vacío" (AC-06), caso "columna `CANTIDAD` sigue
      mostrando enteros sin formato de moneda" (AC-08), caso "orden por columna monetaria es
      numérico" (AC-09), caso "buscador de `GRILLA_PAGOS_CLI` sigue filtrando" (AC-10).
      > 2026-09-24: casos escritos en `describe('consultageneralcliente - formato de moneda (#6098)')`
      > contra DESARROLLO (clientes 187797 / 187030), más la rama `BSNotify` de AC-01. Última corrida:
      > 9/9 OK (`-g "formato de moneda"`). AC-09 queda como falla esperada (`test.fail()`) por bug de
      > framework (`0` → `&nbsp;` en `cFuncionesGrillas.js` rompe el orden `num-fmt` de DataTables);
      > quitar el `test.fail` cuando se corrija el framework.

## 5. Verificación manual

- [x] 5.1 Con un cliente que tenga saldo negativo en alguna de las 7 grillas, confirmar visualmente
      que se muestra según `D_NEGATIVO_ENTRE_PARENTESIS` (AC-07) — no cubierto por Playwright por
      depender de datos reales con saldo negativo en la instancia; requiere confirmación del
      desarrollador (captura o descripción explícita de lo visto).
      > 2026-09-24: **dado por cumplido SIN PROBAR**, por decisión explícita del desarrollador (RG).
      > Ni en DESARROLLO ni en producción hay importes negativos que lleguen a las grillas del
      > formulario (`MOVIMIENTOS_FONDOS` sin negativos; los negativos de `COMPROBANTES`/
      > `CUOTAS_PERIODICAS` los filtran o netean `LIST_COMP_CONTADO_O_TRABAJO`,
      > `CLIENTE_DETALLE_CP_PAR` e `INGRESOS_CONCEPTOS_POR_CLI`). El formato de negativos lo resuelve
      > el framework (`#formatearBaseGlobal` en `cFuncionesGrillas.js` según
      > `D_NEGATIVO_ENTRE_PARENTESIS`); AC-07 queda sin evidencia visual.
- [x] 5.2 Confirmar visualmente en la instancia Honduras que el símbolo de moneda mostrado en el
      alert, en `#SALDO` y en las grillas corresponde al configurado para ese entorno (no al peso)
      — requiere confirmación del desarrollador con acceso a esa instancia.
      > 2026-09-24: confirmado por el desarrollador (RG): probado en DESARROLLO y en la instancia del
      > cliente; el saldo a favor y la solapa "Pagos Clientes" se muestran con el formato correcto.
