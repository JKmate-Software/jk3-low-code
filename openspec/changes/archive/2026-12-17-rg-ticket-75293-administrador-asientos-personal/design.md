## Context

Fuentes definidas con Andrés Peláez (reunión 2026-12-16). No se usa el pedido original del ticket.

- **Lógica SQL**: `modulopersonal\uGeneradorAsientosPersonal.pas` y `.dfm` (rutas relativas a
  `DELPHI_SRC_PATH`):
  - `FormShow`: tipos de liquidación por dominio (`K_DOMI_TIPO_LIQUIDACION` = `TIPO_LIQUIDACION` en
    `DOMINIOS`), asientos modelo `ASIENTOS_MODELOS_MODULOS WHERE MODULO = 'MOD_PERSON'`, empresas.
  - `LlenarAnio` / `LlenarPeriodo` / `BuscarPeriodo`: cascada tipo → año → período (por
    `FECHA_PAGO DESC`), mes/inicio/fin del período.
  - `CrearGrilla` / `BtnActualizarClick`: `ESTADO_ASIENTOS_PERSONAL(período, liquidación, empresa,
    NULL, NULL)`, una fila por liquidación de empleado.
  - `BtnAceptarClick`: `GENERAR_ASIENTO_PERSONAL(cod_liquidacion, modelo, 'MOD_PERSON')` solo para
    seleccionadas, no contabilizadas y sin asiento.
  - `Btn_EliminarAsientosClick`: borra solo no contabilizados.
  - `GrillaLiquidacionesDblClick`: abre la ficha de Asientos Módulos.
- **Diseño**: `abm/administradorAsientosVentas` (1002011618, modelo principal) y
  `abm/generadorAsientosCompras` (1002011603), inspeccionados el 2026-12-16.
- **Base**: ya existen, sin consumidores, `PROC_TRAER_ASIENTOS_PERSONAL` (envuelve
  `ESTADO_ASIENTOS_PERSONAL`), `PROC_GEN_ASIENTOPERSONAL_MASIVO` (duplica asientos: no saltea las
  liquidaciones con asiento) y `PROC_BORRAR_ASIENTOS_PERSONAL` (borra contabilizados). No tienen
  webservice.

## Goals / Non-Goals

**Goals:**
- Pantalla web equivalente al generador desktop con el diseño de Ventas JK3.
- Reglas de negocio en la base: no duplicar, no borrar contabilizados, respetar período cerrado.

**Non-Goals:**
- Anular asientos contabilizados (sigue en "Anulación de asientos").
- Totales debe/haber/diferencia en el modal del asiento (decisión 4 del desarrollador).
- Corregir el cálculo de `CENTRO` de `ESTADO_ASIENTOS_PERSONAL` (decisión 3: igual que el desktop).
- Tocar `ESTADO_ASIENTOS_PERSONAL` o `GENERAR_ASIENTO_PERSONAL` (los usa Delphi).
- Contabilizar (pasar a contabilidad) los asientos.

## Decisions

1. **Formulario nuevo `abm/administrador_asientos_personal`, módulo Personal**, creado con
   `jkmate-form-catalogo` (plantilla 1, como Ventas). Nombre snake_case para que coincida con la
   carpeta de `db-scripts/` y el capability-path. Alternativa descartada: copiar Ventas y adaptarlo
   (arrastra controles de comprobantes, condicionales y PDF que no aplican).

2. **Estructura de controles** (mismo esqueleto que Ventas):
   - Panel "Filtrar liquidaciones" (39) con contenedor (12/13):
     - `selTipoLiquidacion` (17): `PROC_GET_DOMINIO('TIPO_LIQUIDACION')`, clave y descripción
       `CADENA`.
     - `selAnio` (17): `PROC_GET_ANIOS_PERIODOS_LIQ(@P_TIPO_LIQUIDACION)`, `CAMPO_FILTRO`
       `P_TIPO_LIQUIDACION`.
     - `selPeriodo` (17): `PROC_GET_PERIODOS_LIQ_X_TIPO(@P_TIPO_LIQUIDACION, @P_ANIO)`,
       `CAMPO_FILTRO` `P_TIPO_LIQUIDACION;P_ANIO`.
     - `txtMes`, `txtInicioPeriodo`, `txtFinPeriodo`: INPUT TEXT de solo lectura, que se llenan en
       `onSelectItem` de `selPeriodo` con el webservice `PROC_GET_PERIODO_LIQUI_X_COD`.
     - `selEmpresa` (17): `PROC_GET_EMPRESAS`.
     - `selAsientoModelo` (17): `PROC_GET_ASIE_MOD_MODU_X_MODULO('MOD_PERSON')`.
     - Radios en tres DIV `border rounded`: `radioConAsiento`/`radioSinAsiento`/`radioAmbos`,
       `CON_CENTROS`/`SIN_CENTROS`/`AMBOS_CENTROS`, `CON_CUENTAS`/`SIN_CUENTAS`/`AMBAS_CUENTAS`.
     - `btnActualizar` (25).
   - `GRILLA_LIQUIDACIONES` (SELGRID 20, ID en mayúsculas), columnas: ver asiento, con asiento,
     balanceado, contabilizado, centros, cuenta, tipo, etiqueta, empleado, departamento, total
     (`jk_Numero`), fecha asiento, asiento modelo.
   - DIV de botones: `btnGenerarAsiento`, `btnEliminarAsiento`, `btnImprimirAsiento`.
   - `spinner` (38), `modalAsiento` (33) con HTMLBOX `htmlAsiento` que contiene el iframe
     `abmFrame`.

   Los combos dependientes siguen el patrón de `COD_TALONARIO` en `movimientosfondosV2`: el
   dataset usa `@<PARAMETRO>`, la propiedad `CAMPO_FILTRO` lista esos parámetros separados por `;`
   y el `onSelectItem` del combo padre carga `$("#<hijo>").SelectJKMT().filtros = {PARAMETRO: valor}`
   (confirmado en la aplicación del 2026-12-16).

3. **Flujo de llamadas como Ventas, con una sola carga del filtro**:
   - Generar, eliminar e imprimir arman la lista de claves separadas por `|` y llaman una vez a
     `PROC_LLENAR_TABLA_TEMP_FILTRO(CLAVES)`, que devuelve `FILTRO`. Para generar y eliminar la clave
     es `COD_LIQUIDACION`; para imprimir, `XCOD_ASIENTO`.
   - Después, en el callback, `PROC_GEN_ASIENTOPERSONAL_MASIVO(FILTRO, selAsientoModelo, 'MOD_PERSON')`
     / `PROC_BORRAR_ASIENTOS_PERSONAL(FILTRO)` / `ReporteJKMT.stimulsoft("reporteAsientoModulos",
     {P_FILTRO})`.
   - Se reutiliza el genérico en lugar de los SPs de filtro por talonario+número de Ventas: la clave
     de Personal es un solo entero, y una llamada en bloque evita el loop por fila de Compras.

4. **Asiento modelo como Ventas JK3** (decisión 2 del desarrollador): la fila trae
   `COD_ASIENTO_MODELO` (el del asiento si existe, si no `PERIODOS_LIQUIDACIONES.COD_ASIENTO_ASOCIADO`).
   El SP masivo usa `COALESCE(COD_ASIENTO_ASOCIADO, COD_ASIENTO_MODELO_ENTRA)` y rechaza si los dos
   son NULL. El JS valida antes lo mismo (fila sin modelo y combo vacío) para avisar sin ir a la
   base.

5. **Asiento erróneo: criterio JK3** (decisión 1). Se genera y se guarda aunque no balancee, falte
   cuenta o la distribución a centros sea errónea. Queda marcado en la grilla (✗ con texto, como
   Ventas) y se corrige desde el ojo. No se portan los radios de acción del desktop.

6. **Contrato de los SPs corregidos**: `RESULTADO SMALLINT` (1 éxito / 0 validación) +
   `MENSAJE_ERROR VARCHAR(500)`, según `firebird-conventions`. Las excepciones de la base se propagan
   (sin `WHEN`). Compras y Ventas usan `RESULTADO -1` + `MENSAJE_RESULTADO`; acá se sigue la
   convención vigente porque no hay consumidores.
   - Período cerrado: `PERIODOS_CERRADOS` con `MODULO = 'MOD_PERSON'`, empresa del tipo de
     comprobante del período y `PERIODOS_LIQUIDACIONES.FECHA_CONTABLE` (la fecha que
     `GENERAR_ASIENTO_PERSONAL` pone al asiento). Igual que Compras, un cierre con `COD_EMPRESA` NULL
     no se considera.
   - Los dos SPs borran su filtro al terminar.

7. **Filtros Con/Sin/Ambos en el SP**: `PROC_TRAER_ASIENTOS_PERSONAL` recibe `P_CON_ASIENTO`,
   `P_CENTRO` y `P_CON_CUENTA` (1 / 0 / -1 = ambos), así el JS no filtra datos (BD-01). Empresa vacía
   se envía como -1 (todas), como Ventas. Rango de fechas: NULL (el desktop no lo usa).

8. **JS con la estructura y sintaxis de `abm/administradorAsientosVentas` (1002011618) y
   `abm/generadorAsientosCompras` (1002011603)** (pedido del desarrollador, 2026-12-16):
   - `BTNACTUALIZAR_CLICK` con la carga inline, como Ventas: objeto `params` armado con un `if` por
     radio, `$("#spinner").show()`, `WebserviceJKMT.Ejecutar` con `function(resultados)` /
     `function(error)`, y un `for (let i in resultados)` que formatea las fechas con `moment` y pone
     en los datos los íconos ✓/✗ (`CON_ASIENTO`, `BALANCEADO`, `CONTABILIZADO`, `CENTRO`,
     `CON_CUENTA`) y el ojo `VER_ASIENTO`. Después `FuncionesGrillas.llenarGrilla` y
     `modoMultiseleccion(true, ...)`.
   - Sin `ONPINTARCELDA`: el formateo queda en el loop, como Ventas. Esto se aparta de EVT-03 de
     `preferencias-formularios.md` por pedido explícito del desarrollador.
   - `FORM_SCRIPTS` con las funciones de Ventas: `abrirAsiento`, `generarAsientoXFila` (`BSConfirm`,
     filtra las filas sin asiento, valida el asiento modelo de cada fila contra el combo) que sigue
     en `generarAsientosBD(codigo)`, `eliminarAsiento` que sigue en `borrarAsientosBD(codigo)`,
     `imprimirAsiento`; el filtro se arma con `PROC_LLENAR_TABLA_TEMP_FILTRO` (decisión 3).
   - Clicks: Generar llama `generarAsientoXFila();`; Eliminar e Imprimir validan la selección en el
     click (y Eliminar confirma con `BSConfirm`), como Ventas, y llaman a su función.
   - Refresco con `$("#btnActualizar").click()` en el callback del `BSAlert` de éxito.
   - `FORM_ONLOAD` como Ventas: radios por defecto, `activarBuscador` y `modoMultiseleccion(1, ...)`;
     además, Año y Período deshabilitados hasta elegir el combo padre.
   - Sintaxis: `function () {}` (sin arrow functions), `for (let i in ...)`, nombres como Ventas.
   - Se mantiene lo que difiere a propósito de Ventas: contrato `RESULTADO`/`MENSAJE_ERROR` de los
     SPs de este change (decisión 6), `BSAlert` siempre (nunca `alert`), nulos como `undefined`
     (EVT-05), total con `jk_Numero`, y aviso explícito si el período no trae filas.

## Risks / Trade-offs

- [Cambio de firma de salida de dos SPs existentes] → sin consumidores en JK3 (`JKMT_DONDE_SE_USA`
  vacío) ni en Delphi (`sp-usos.json`); rollback extraído antes del `CREATE OR ALTER`.
- [`GENERAR_ASIENTO_PERSONAL` escribe la tabla global `VARIABLES` (`LQ_CUEEMP`)] → dos usuarios
  generando a la vez podrían cruzar la cuenta del empleado. Es el comportamiento actual del desktop;
  queda fuera de alcance y se documenta.
- [Indicador de centros poco confiable (bug de `ESTADO_ASIENTOS_PERSONAL`)] → se mantiene igual que
  el desktop por decisión explícita.
- [`modificar_control` con solo `CAMPO_FILTRO` guarda una versión del control sin `DATASET`,
  `CAMPO_CLAVE_DATASET` ni `CAMPO_DESC_DATASET`] → pasó con `selAnio`/`selPeriodo` el 2026-12-16
  y se restauró; esas cuatro propiedades se mandan siempre juntas y se verifica la última versión
  (`COD_MODIFICACION`) en `PROCESOS_SISTEMAS_CONTROLES`.
- [Fixtures sobre datos reales de DESARROLLO (dos períodos y dos asientos modelo)] → script de
  limpieza `99-limpieza-...` y estado previo documentado.

## Migration Plan

1. Extraer los rollbacks y aplicar los scripts 01-05 en DESARROLLO (con ok del desarrollador en
   `jkmate-apply`).
2. Crear el formulario, los webservices, los controles y los eventos; compilar.
3. Cargar fixtures, probar, limpiar.
4. Para clientes (Cortes): pasar los SPs por el repositorio central de migraciones al archivar y
   enviar el formulario al VCS.

Rollback: aplicar `rollback/03..05-*-rollback.sql`, `DROP` de los dos SPs nuevos y quitar el
formulario del menú.

## Open Questions

(ninguna: decisiones 1 a 5 cerradas por el desarrollador el 2026-12-16)
