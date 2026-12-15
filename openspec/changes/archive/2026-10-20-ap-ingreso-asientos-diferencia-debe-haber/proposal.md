**Tarea JKmate:** #6389 -- Analizar diferencia de 0,31 entre Debe y Haber en asiento de ajuste por inflación de apertura - Sepelios del Cielo

# Proposal

## Why

En `abm/ingreso_asientos`, el asiento clave=1217 de Sepelios del Cielo muestra Total Debe = Total Haber = 5.610.921,22, pero "Diferencia" muestra `0.313225746154785` (sin redondear). El formulario calcula los totales con tres lógicas distintas que compiten entre sí, y la Diferencia sale de una fuente distinta a la de los totales. Además, la validación de asiento balanceado de `FORM_ONBEFOREINSERTRECORD`/`FORM_ONBEFOREUPDATERECORD` lee ese mismo control sin redondear. Por eso el usuario ve un asiento que cuadra en pantalla y una diferencia que lo contradice, y puede quedar bloqueado (o habilitado) para guardar por un valor que no corresponde a las filas cargadas.

## What Changes

- Total Debe, Total Haber y Diferencia se calculan con una sola lógica, siempre a partir de las filas de `GRILLA_DET_ASIENTOS`, y se redondean a 2 decimales antes de escribirse en `txtValorDebe` (100202348), `txtValorHaber` (100202349) y `txtDiferencia` (100202350). Los tres controles siempre muestran valores coherentes entre sí: Diferencia = Total Debe − Total Haber.
- Los totales se recalculan al cargar un asiento, al cambiar un importe de Debe o Haber de una fila y al borrar una fila. Se deja de recalcular en cada pintado de celda (`GRILLA_DET_ASIENTOS_ONPINTARCELDA`).
- La validación de asiento balanceado de `FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD` recalcula la diferencia desde las filas, redondeada a 2 decimales, en vez de parsear el texto de `txtDiferencia`.
- Los tres controles de totales pasan a tener `CLASE` `jk_Moneda` (convenciones CTRL-02/EVT-01): el JS escribe el número sin formato y la clase lo formatea según el cliente. Se deja de formatear por código con `formatearNumeroinicio` en esos controles.
- Importes de la grilla según el formato de la empresa (mismo criterio que `asientos_modulos`, change archivado `2026-10-09-rg-asientos-modulos-importes-formato-empresa`). La clase `jk_Numero` no normaliza lo que se tipea en la edición inline de un DATAGRID, así que se resuelve en el formulario:
  - DEBE (`CONTROL_GRID_100202295_4`) y HABER (`CONTROL_GRID_100202295_5`) se interpretan con un parseo estricto según `D_SEPARADOR_DECIMAL`/`D_SEPARADOR_MILES` de la empresa. Los totales usan ese mismo parseo; un importe no interpretable cuenta como 0.
  - Al guardar, los importes de cada fila no eliminada se convierten a formato de máquina con 2 decimales. Si alguno no es interpretable, se cancela el guardado con un `BSAlert` que nombra el ítem, la columna, el valor y un ejemplo del formato esperado.
  - `GRILLA_DET_ASIENTOS_ONPINTARCELDA` muestra DEBE/HABER con el formato de la empresa (`formatearNumeroVisualSinMoneda`) en lugar de `formatearNumeroinicio`, que deja la coma fija.
- Fuera de alcance (acordado con el desarrollador): el asiento de apertura que pide el ajuste por inflación (`PROC_INDEXAR_MES` busca `ASIENTOS.DE_APERTURA = 1`; no se hace nada porque el cliente cambió de sistema a mitad del ejercicio), la columna CUENTAS vacía de la grilla, cualquier corrección de datos del asiento 1217 en la base del cliente, y la corrección de fondo en JK3 para que el DATAGRID respete `jk_Numero` en la edición inline (va en una tarea aparte de plataforma).

## Capabilities

### New Capabilities
- `ingreso_asientos/totales-debe-haber`: cómo se calculan, muestran y validan Total Debe, Total Haber y Diferencia del asiento a partir de las filas de `GRILLA_DET_ASIENTOS`.

### Modified Capabilities

(ninguna)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1002011628-ingreso_asientos/`
  - `eventos/1002011628-FORM_SCRIPTS.js`: función única de totales, y `parsearImporte`, `formatearImporte` y `normalizarImportesDetalle` (adaptadas de `1111111530` `asientos_modulos`). Se eliminan `calcularDiferencia`, `calcularImportesDebeHaber` y `obtenerCalculosDetalle`, y se ajusta `completarGrillaDetAsientos`.
  - En todos los eventos tocados se elimina el código JS comentado, del change y preexistente (pedido del desarrollador: ensucia la lectura).
  - `eventos/1002011628-100202295-4-CONTROL_GRID_100202295_4_CHANGE.js` (DEBE) y `eventos/1002011628-100202295-5-CONTROL_GRID_100202295_5_CHANGE.js` (HABER).
  - `eventos/1002011628-100202295-GRILLA_DET_ASIENTOS_ONPINTARCELDA.js`: se saca la llamada a `obtenerCalculosDetalle()` y DEBE/HABER pasan a `formatearImporte(valor)`. Mantiene `return valor;`.
  - `eventos/1002011628-100202295-GRILLA_DET_ASIENTOS_DESPUESBORRARFILAFORM.js` (hoy solo `return true;`).
  - `eventos/1002011628-FORM_ONBEFOREINSERTRECORD.js` y `eventos/1002011628-FORM_ONBEFOREUPDATERECORD.js`.
- **Tools MCP:** `modificar_control` (propiedad `CLASE` de 100202348, 100202349 y 100202350), `compilar_y_previsualizar`. Los eventos existentes se modifican editando el `.js` completo; no hace falta `crear_evento_*`.
- **BD:** sin cambios de esquema y sin scripts SQL.
- **Dependencias:** ninguna nueva en `dependencias/dependencias.json`. El formato de la empresa lo carga la plataforma (`inicializarFormatoMoneda()` con `PROC_GET_FORMATO__MONEDA`, que ya está declarado).
- **Riesgo de conflicto:** el change en curso `ap-ingreso-asientos-nro-registro-no-requerido` toca los mismos eventos (`completarGrillaDetAsientos`, `FORM_ONBEFOREINSERTRECORD`, `FORM_ONBEFOREUPDATERECORD`). Hay que aplicar sobre el código vigente en BD, releyendo cada evento antes de escribirlo, y no pisar sus cambios: el salteo de filas `undefined` y la limpieza de `CUENTA` después de las validaciones.
