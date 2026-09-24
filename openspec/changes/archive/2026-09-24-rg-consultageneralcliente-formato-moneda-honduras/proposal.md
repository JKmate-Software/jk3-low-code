**Tarea JKmate:** #6098 -- Honduras - consultageneralcliente: unificar formato de moneda y numeros (alert de saldo a favor y grillas)

## Why

En el entorno Honduras, el formulario "Consulta General de Cliente" (`abm/consultageneralcliente`) no aplica ningún formato numérico a los importes que muestra: el alert de saldo a favor arma el texto con un símbolo `$` hardcodeado (Honduras no usa peso) llamando a una función que puede no existir en el entorno real, el campo de cabecera `#SALDO` es un `input type="number"` que no admite separador de miles, y las 10 columnas monetarias de 7 grillas tienen `CLASS` vacío (algunas pasan por `formatearTexto()`, que solo envuelve el valor en un `<span>` sin formatearlo). El framework JK3 ya resuelve esto con las clases `jk_Moneda`/`jk_Numero` de `js/cFuncionesGrillas.js`, que toman el símbolo y los separadores de la configuración de la instalación — este formulario simplemente no las usa.

## What Changes

- Asignar la clase `jk_Moneda` a las 10 columnas monetarias sin formato en las grillas GRILLA4, GrillaContado, GrillaPagos, GRILLA_PAGOS_CLI, GRILLACUOTAS, Cremaciones y GRID_SALDO_FAVOR (hoy `CLASS` vacío).
- Quitar del JS el pseudo-formato que hoy pisa esos valores (`formatearTexto()` sobre columnas monetarias en `cargarCredCuoperPar()` y `cargarCremacionesPropuesta()`, el wrapper `<span>` en `cargarGRILLACUOTAS()`, y `formatearNumeroinicio()` en `cargarPagosClientes()`), para que la grilla reciba el número crudo y el mecanismo estándar (`inicializarFormateoNumerico`) pueda formatearlo.
- Reescribir `validarSaldoFavorCliente()` para formatear el importe con el criterio global de la instalación (`D_PREFIJO`/`D_SEPARADOR_MILES`/`D_SEPARADOR_DECIMAL`/`D_CANT_DECIMALES`) en lugar de `"$" + formatearNumeroinicio(...)`, y agregar la guarda `resultados && resultados.length > 0` antes de leer `resultados[0].SALDO` (aplica a las ramas `BSAlert` y `BSNotify`).
- **BREAKING** (solo dentro del formulario): cambiar el control `#SALDO` de `INPUT INT` a texto de solo lectura con clase `jk_Moneda`, y ajustar `cargarSaldoCliente()` en consecuencia — el tipo de control cambia, aunque el dato que muestra es el mismo.
- Confirmar en el entorno Honduras si `formatearNumeroinicio()` existe como global del framework; si no existe, dejar de invocarla (hoy se usa en el alert y en `cargarPagosClientes()`).

## Capabilities

### New Capabilities
- `consultageneralcliente/formato-moneda-numeros`: formato unificado (símbolo de moneda, separador de miles, decimales) para todos los importes visibles del formulario — alert/notify de saldo a favor, campo de cabecera `#SALDO` y las 10 columnas monetarias de las 7 grillas — usando el mecanismo estándar `jk_Moneda`/`jk_Numero` del framework en vez de formato hardcodeado o inexistente.

### Modified Capabilities
(ninguna — las capabilities existentes de `consultageneralcliente` no cambian su contrato de requerimientos)

## Impact

- **Código/formulario afectado**: `abm/consultageneralcliente` ("Consulta General de Cliente"), entorno Honduras. Archivo de eventos: `events/FORM_SCRIPTS.js` (funciones `validarSaldoFavorCliente()`, `cargarSaldoCliente()`, `cargarCredCuoperPar()`, `cargarCremacionesPropuesta()`, `cargarGRILLACUOTAS()`, `cargarPagosClientes()`), dentro de las marcas `Jk3App:inicio-editable`/`Jk3App:fin-editable`.
- **Tools MCP para el cambio estructural**: `modificar_columna_grilla` (asignar `CLASS=jk_Moneda` a las 10 columnas listadas en el análisis de la tarea), `modificar_control` (cambiar `#SALDO` de `INPUT INT` a texto de solo lectura), seguido de `compilar_y_previsualizar` obligatorio antes de revisar `form.json`/`form.html`. El JS de eventos ya existentes se edita directo en `eventos/*.js` (no requiere `crear_evento_*`).
- **Cambios de BD**: sin cambios de esquema. Los stored procedures/webservices que devuelven los importes (`PROC_GET_SALDOS_A_FAVOR_PARAM`, `getSaldosXcodcliente2`, `Get_Saldos_aFavor_Consulta`, `getCuotasPerPar`, `consCredCuoperPar`, `PROC_GET_COBROS_CLI`, `ingresosConceptosPorCliYProp`, `listCompContadoTrabajo`) no se modifican — siguen devolviendo el número crudo, el formato es de presentación.
- **Dependencias nuevas**: ninguna — todos los webservices ya están linkeados al formulario (`dependencias/dependencias.json`), no se agrega ningún browser/reporte/webservice nuevo.
