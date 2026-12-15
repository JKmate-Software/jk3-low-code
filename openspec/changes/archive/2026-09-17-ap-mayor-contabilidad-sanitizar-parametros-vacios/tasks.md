## 1. Verificación previa (antes de tocar el código)

- [x] 1.1 Releer `JK3-ADA/Forms/100841194-mayor_contabilidad/AGENTS.md` y confirmar que las reglas
      del formulario siguen siendo las asumidas en `design.md` (evento `FORM_SCRIPTS` de ámbito
      formulario editable como `.js`, protocolo de compilación obligatorio).
- [x] 1.2 Confirmar en `eventos/100841194-FORM_SCRIPTS.js` que `llenarParametros()` sigue teniendo
      exactamente tres consumidores (`getDatos()` ≈906, `consultarDatos()` ≈925, `mostrarReporte()`
      ≈1030). Si apareció un cuarto, revisar si el saneo en el `return` lo cubre antes de seguir.
- [x] 1.3 Verificar contra el código —no asumir— que los `delete` de claves de encabezado de
      `consultarDatos()` (≈930-938: `DESC_REPORTE`, `MOSTRAR_OPCIONES`, `POR_CODIGO`,
      `FECHA_IMPRESION`, `RAZON_SOCIAL`, `CUIT_EMP`, `NOMBRE_FANTASIA`, `NUM_HOJA`,
      `COD_USUARIO_ENTRADA`) no se solapan ni entran en conflicto con el saneo.
- [x] 1.4 Capturar la línea base de comportamiento: con el código SIN modificar, registrar qué
      parámetros viaja hoy cada alias con los filtros opcionales en blanco (por ejemplo, logueando
      el objeto antes de `WebserviceJKMT.Ejecutar`, o leyendo el request en la pestaña Network
      del navegador). Esta línea base es contra lo que se compara en el grupo 4 — sin ella, la
      verificación de no-regresión no es concluyente.

## 2. Implementación

- [x] 2.1 Agregar la función `limpiarParametrosVacios(p)` en
      `JK3-ADA/Forms/100841194-mayor_contabilidad/eventos/100841194-FORM_SCRIPTS.js`, junto a las
      demás funciones auxiliares del evento (`FORM_SCRIPTS` es el ámbito donde van las funciones
      del formulario, según `jk3-javascript-conventions`). Debe borrar con comparación estricta
      **solo** `''`, `null` y `undefined` — nunca por *falsy*, para no eliminar los flags `0`/`1`.
      Usar `let` en el `for..in` (prohibidas las variables implícitas) y respetar el límite de 120
      caracteres por línea.
- [x] 2.2 Modificar el `return` de `llenarParametros()` (≈ línea 898) para que devuelva
      `limpiarParametrosVacios(parametros)`.
- [x] 2.3 Confirmar que NO se tocó ningún otro archivo: `api/cWebserviceJKMT.js` queda intacto
      (código de plataforma compartido), `llenarparametrosAdic()` queda sin sanear, y los ~11
      llamados sueltos a `WebserviceJKMT.Ejecutar` fuera de `llenarParametros()` quedan como están.
- [x] 2.4 Confirmar que no hay cambios estructurales: ningún control, columna de grilla ni evento
      nuevo, por lo tanto ninguna tool MCP `crear_control` / `modificar_control` /
      `crear_evento_*` / `*_columna_grilla` en este change.
- [x] 2.5 Confirmar que no hay cambios de BD: sin DDL ni `INSERT`, por lo tanto sin script en
      `db-scripts/mayor_contabilidad/pendientes/`. Si durante la implementación apareciera la
      necesidad de tocar `PROC_ENCAB_REPORT_CONTABLE` o cualquier otro objeto de base, **parar**:
      eso queda fuera del alcance de este change (ver `design.md`, Decisión 5) y requiere
      confirmación explícita del desarrollador.
- [x] 2.6 Confirmar que `dependencias/dependencias.json` no necesita cambios (el change no incorpora
      webservices, browsers ni reportes nuevos).

## 3. Compilación y verificación en frío

- [x] 3.1 Llamar a `compilar_y_previsualizar` para el formulario `100841194` y esperar la respuesta
      con `exitoso: true` antes de continuar.
- [x] 3.2 Releer en frío `eventos/100841194-FORM_SCRIPTS.js` (no reutilizar la copia previa) y
      confirmar que `limpiarParametrosVacios` está presente y que `llenarParametros()` la invoca en
      su `return`.

## 4. Verificación de comportamiento por alias

Cada ítem cubre un valor de `FORM_ALIAS_HIDDEN`. Para cada uno: ejecutar **consulta** (grilla) e
**impresión** (reporte) con todos los filtros opcionales en blanco, y comparar el resultado contra la
línea base de la tarea 1.4. Registrar el webservice de datos involucrado y si hubo diferencia.

- [x] 4.1 `estados_resultados` sin `NIVEL_JERARQUIA` seleccionado — **caso reportado**. Verificar que
      `PROC_ENCAB_REPORT_CONTABLE` ya no recibe `NIVEL_JERARQUIA = ''` y que el reporte
      (`listadoEstadosResultados`, o `reporteEstadoResultadoAgrupCC` con `radioAgrupado` tildado) se
      emite sin error. Consulta contra `PROC_LIST_ESTADOS_RESULTADOS` /
      `PROC_GET_ESTADOS_RESUL_CC_X_NIV`.
- [x] 4.2 `balance_comprobacion` → `PROC_BALANCE_COMPROBACION_JK3`, reporte
      `reporteBalanceComprobacion`.
- [x] 4.3 `mayordetalleterceros` → `PROC_LIST_MAYOR_TERCEROS_JK3`, reporte
      `reporteListMayorTerceros`.
- [x] 4.4 `mayormodulodetalle` → `PROC_MAYOR_MODULOS_DET_JK3`, reporte `SR_mayordetallado`.
- [x] 4.5 `balance_suma_saldos` → `wsGetBalanceSumaSaldoJK3`, reporte `reportBalanceSumaSaldo` (o
      `reportBalanceSumaSaldoVU` con el precompilador `PRJ_VALLE_UNIDOS`).
- [x] 4.6 `listado_centros_costos_asientos` → reporte `reporteListadoCC`.
- [x] 4.7 `control_contable_modulos` → `PROC_LIST_CONTROL_MOV_CONTABLE`.
- [x] 4.8 `control_contable` → `PROC_LIST_CONTROL_ASI_CONTABLE`.
- [x] 4.9 `listado_balance_prueba_terceros` → `wsListBalancePruebaTerceroJK3`, reporte
      `reporteListadoBalancePruebaTerceros`.
- [x] 4.10 `balance_prueba_tercero_contabilidad` → `LIST_BALANCE_PRUEBA_3RO_CONTAB`.
- [x] 4.11 Alias por defecto (libro mayor, rama `else`) → `ListarReporteLibroMayor`, reportes
      `sr_libro_mayor` y `ReporteLibroMayor6.1`.
- [x] 4.12 Verificar la preservación de los flags en `0`: con todos los checkbox desmarcados,
      confirmar que `INCLUIR_SALDO_ANTERIOR`, `VER_CODIGO_JERARQUICO`, `OCULTAR_SALDO_CERO`,
      `OCULTAR_IMPORTES_CERO`, `EXCLUIR_IMPORTE_CERO`, `SOLO_MOVIMIENTO`,
      `NO_CONSIDERAR_ASIENTO_CIERRE`, `POR_CODIGO`, `MOSTRAR_COL`, `REDONDEADO`, `SIN_TERCERO` y
      `MOSTRAR_DETALLE` siguen viajando con valor `0` y no fueron eliminados.
- [x] 4.13 Verificar que `BTNEXPORTARCSV_CLICK` y `generateAsExcel()` siguen exportando igual que
      antes del cambio.
- [x] 4.14 Si algún alias muestra diferencia respecto de la línea base, **parar y reportarlo al
      desarrollador** antes de continuar: significa que un SP dependía de recibir `''` y hay que
      decidir el tratamiento caso por caso (ver `design.md`, Risks).

## 5. Verificación manual

- [x] 5.1 Confirmar visualmente que el reporte de estados de resultados generado sin
      `NIVEL_JERARQUIA` sale con el encabezado correcto (razón social, período, numeración de hoja) —
      el encabezado es justamente lo que produce `PROC_ENCAB_REPORT_CONTABLE`, y que no falle no
      garantiza que salga bien. Requiere confirmación del desarrollador, preferentemente con
      captura; si no, con descripción explícita de lo visto.
- [x] 5.2 Confirmar con el desarrollador el resultado del grupo 4: que ningún alias cambió su
      comportamiento respecto de la línea base. Sin esa confirmación explícita, el change no se da
      por terminado.

## Registro de verificación

- Grupo 4 (4.1-4.11, 4.14) y grupo 5: el desarrollador confirmó explícitamente (2026-09-17)
  haber probado los 12 formularios/alias del proceso y que **todos funcionan bien**, sin
  diferencias respecto del comportamiento previo al saneo.
- 4.12 y 4.13 se verificaron además contra el código: la función desplegada preserva los 13
  flags en `0`/`"0"` y omite solo `''`/`null`/`undefined`; `BTNEXPORTARCSV_CLICK` y
  `generateAsExcel()` no pasan por `llenarParametros()`.
- 1.4: la línea base quedó en `docs/changes/ap-mayor-contabilidad-linea-base-parametros.md`,
  derivada del código (la instancia `HONDURAS` no tiene config de Playwright).
