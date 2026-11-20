# Design

## Context

Ver proposal.md (Why). Estado vigente en DESARROLLO (leído de la base, no de `aplicados/`: el archivo `20261119-13` muestra `PRV_CALC_DIV_RENGLON_PROV` sin `P_MIN_DESTINOS`, pero la versión vigente sí lo tiene):

- Staging `SEMI_DET_DIV_RENGLONES_PROV` (`COD_ARTICULO`, `TOTAL`), un lote por `(COD_COMPROBANTE_PROVEEDOR, ORDEN)`.
- `PRV_CALC_DIV_RENGLON_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN, P_MIN_DESTINOS DEFAULT 2)` valida y calcula. Su paso 5 exige la misma `COD_CUENTA_COMPRA` si existe `ASIENTOS_MODULOS` con `COMPROBANTE_ANULADO` 0. Lo llaman `PROC_GET_CALC_DIV_RENG_PROV`, `PROC_INS_DIV_RENGLON_PROV` y `PRV_CALC_CAMBIO_ART_PROV`.
- `PROC_INS_DIV_RENGLON_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` copian `COD_CENTRO_COSTO` del original. `PROC_INS_DIV_RENGLON_PROV` tiene un `WHEN ANY` que convierte errores de la base en `RESULTADO` 0. `PROC_UPD_CAMBIO_ART_RENG_PROV` no lo tiene.
- `ASIENTOS_MODULOS` → `DET_ASIENTOS_MODULOS` (FK `CASCADE`) → `IMPUTACIONES_DET_MOD` (FK `CASCADE`, guarda `COD_CENTRO_COSTO`). `DET_ASIENTOS_MOD_COND` referencia a `ASIENTOS_MODULOS` con `NO ACTION` (hoy 0 filas de compras) y a `DET_ASIENTOS_MODULOS` con `CASCADE`. `ASIENTOS_MODULOS` no tiene triggers de borrado.
- `PROC_BORRAR_ASIENTOS_COMPRAS` ya borra asientos de módulo de compras con la misma condición (`COD_ASIENTO_CONTABLE` nulo), pero recibe los comprobantes por `TABLA_TEMPORAL_FILTRO`, valida período y devuelve `RESULTADO`. No sirve para llamarlo desde otro SP.
- `DET_COMPRO_PROV_COND_CC` (condicionales de centro de costo por renglón): dato derivado del asiento de módulo. `GENERAR_ASIENTO_PROV` llama a `PROC_ACT_CONDICIONAL_COMP_PROV`, que borra todas las filas del comprobante y las regenera para cada renglón (`PROC_ACT_COND_DET_COMP_PROV`, a partir del centro de costo, el artículo o el comprobante). Su FK a `DET_COMPROBANTES_PROVEEDORES` (`COD_COMPROBANTE_PROVEEDOR`, `ORDEN`) es `CASCADE`. `PRV_VAL_RENG_ORIG_DIV_PROV` (6854) bloquea todo renglón que tenga filas ahí. En DESARROLLO las tienen los 39 comprobantes con asiento sin contabilizar, 5632 de 5649 contabilizados y ninguno sin asiento.
- Parámetros con `DEFAULT`: SQLHammer, el editor del desarrollador, los elimina al guardar un SP, y `extract_ddl` tampoco los devuelve. `PRV_CALC_DIV_RENGLON_PROV` salió de `extract_ddl` sin el `DEFAULT 2` de `P_MIN_DESTINOS`, aunque `RDB$PROCEDURE_PARAMETERS` lo tenía.
- `CENTROS_COSTOS`: 8 filas, sin columna de baja, `COD_CENTRO_COSTO` de dominio `T_CLAVE_UNICA` (INTEGER). `PROC_GET_CENTROS_COSTOS` (sin parámetros) devuelve `COD_CENTRO_COSTO`, `COD_EMPRESA` y `DESCRIPCION`.
- `GRIDARTICULOS` (`PROC_GET_COMP_PROV_X_COD`) no trae el centro de costo del renglón.
- JS: `abrirDivisionRenglon`, `agregarRenglonDivision`, `abrirCambioArticulo` y `calcularCambioArticulo` en `eventos/1111210261-FORM_SCRIPTS.js`. `JKSelect` expone `selectItem(value, text)`, `clean()` y `enabled(...)`.

## Goals / Non-Goals

**Goals:**
- Una sola regla de "contabilizado" y una sola resolución del centro de costo efectivo, usadas por la previsualización y por la grabación.
- Que el formulario siga funcionando durante la aplicación: entre que se aplican los scripts y se actualizan los webservices, los SPs aceptan las llamadas actuales.

**Non-Goals:**
- Regenerar el asiento de módulo.
- Mostrar el centro de costo en `GRIDARTICULOS`.
- Corregir los textos "no puede dividirse" de `PRV_VAL_RENG_ORIG_DIV_PROV` que también ve el cambio de artículo (pendiente heredado de la 6886).

## Decisions

### 1. `PRV_GET_CONTAB_COMP_PROV`: privado con la regla de contabilizado
`PRV_GET_CONTAB_COMP_PROV(P_COD_COMPROBANTE_PROVEEDOR) RETURNS (ES_CONTABILIZADO SMALLINT)`, seleccionable y con una fila. Devuelve 1 si existe `ASIENTOS_MODULOS` del comprobante con `COD_ASIENTO_CONTABLE` no nulo, y 0 si no. Lo usan `PRV_VAL_RENG_ORIG_DIV_PROV` (Decisión 8), `PRV_CALC_DIV_RENGLON_PROV`, `PROC_INS_SEMI_DIV_RENG_PROV`, `PROC_SET_SEMI_DIV_RENG_PROV`, `PROC_LIST_SEMI_DIV_RENG_PROV`, `PROC_INS_DIV_RENGLON_PROV`, `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`.

Alternativa descartada: repetir el `EXISTS` en cada SP. Son 7 lugares, y la regla es justamente lo que el desarrollador definió como criterio de negocio.

`COMPROBANTE_ANULADO` deja de intervenir: hoy vale 0 en todas las filas de compras, y lo que define si el asiento ya está en la contabilidad es `COD_ASIENTO_CONTABLE`.

### 2. Centro de costo en el staging y centro de costo efectivo
- `SEMI_DET_DIV_RENGLONES_PROV` agrega `COD_CENTRO_COSTO T_CLAVE_UNICA` (nulo permitido, mismo dominio que `CENTROS_COSTOS` y el detalle), con `FK_SEMI_DET_DIV_RENG_PROV_CC` a `CENTROS_COSTOS`. NULL significa "el del original".
- `PROC_SET_SEMI_DIV_RENG_PROV` y `PROC_SET_CAMBIO_ART_RENG_PROV` agregan `P_COD_CENTRO_COSTO INTEGER` al final, obligatorio (sin `DEFAULT`, Decisión 9) y nulable en su valor. Si viene, se valida que exista y se devuelve `RESULTADO` 0 si no. Si el comprobante está contabilizado, se graba NULL.
- **Centro de costo efectivo** = el del original si el comprobante está contabilizado; si no, `COALESCE(staging, original)`. Se resuelve en `PRV_CALC_DIV_RENGLON_PROV`, que agrega al final las salidas `COD_CENTRO_COSTO` y `CENTRO_COSTO` (descripción). `PRV_CALC_CAMBIO_ART_PROV` las pasa tal cual. `PROC_INS_DIV_RENGLON_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` graban el `COD_CENTRO_COSTO` del cálculo, no el del original.
- `PROC_LIST_SEMI_DIV_RENG_PROV` (que llena `GRILLA_DIVISION` antes de calcular) aplica la misma regla con `PRV_GET_CONTAB_COMP_PROV` y el renglón original. Es la única repetición. Se acepta porque es un listado de solo lectura y lo que se graba sale siempre del cálculo.

Que el SET grabe NULL cuando está contabilizado y que el cálculo además ignore el staging cubre el caso de un comprobante que se contabiliza entre el SET y la confirmación: gana el original.

Transición: los scripts 07 y 11 (ya aplicados) agregaron el parámetro con `DEFAULT NULL`. Así el `SSQL` actual de los webservices, sin `@P_COD_CENTRO_COSTO`, siguió funcionando hasta que se actualice (3.1). Después de 3.1, los scripts 17 y 18 quitan el `DEFAULT`.

### 3. Regla de misma cuenta solo si está contabilizado
En el paso 5 de `PRV_CALC_DIV_RENGLON_PROV`, `V_TIENE_ASIENTO` pasa a ser `ES_CONTABILIZADO` de `PRV_GET_CONTAB_COMP_PROV`. El mensaje dice "El comprobante está contabilizado y el artículo X no tiene la misma cuenta de compra que el artículo Y.".

### 4. `PRV_DEL_ASIENTO_MOD_COMP_PROV`: borrado del asiento de módulo
Privado ejecutable (sin `SUSPEND`), compartido por la división y el cambio:
1. `DELETE FROM DET_ASIENTOS_MOD_COND` de los `COD_ASIENTO` del comprobante con `COD_ASIENTO_CONTABLE` nulo. Hoy no hay filas, pero su FK a `ASIENTOS_MODULOS` es `NO ACTION` y no se quiere depender del orden en que Firebird resuelve las cascadas.
2. `DELETE FROM ASIENTOS_MODULOS` del comprobante con `COD_ASIENTO_CONTABLE` nulo. La cascada borra `DET_ASIENTOS_MODULOS` e `IMPUTACIONES_DET_MOD`.

Precondición: el llamador ya verificó que el comprobante no está contabilizado. La condición `COD_ASIENTO_CONTABLE IS NULL` en el `DELETE` es una red de seguridad: nunca borra un asiento contabilizado.

Lo llaman `PROC_INS_DIV_RENGLON_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` cuando `ES_CONTABILIZADO = 0`, después de insertar los renglones nuevos y borrar el original, en la misma invocación. Se borra siempre, aunque no cambien la cuenta ni el centro de costo (decisión del desarrollador: el reparto neto/IVA ya cambió).

Alternativa descartada: reusar `PROC_BORRAR_ASIENTOS_COMPRAS` (ver Context).

### 5. Sin `WHEN ANY` en `PROC_INS_DIV_RENGLON_PROV`
Ahora que el SP también borra el asiento de módulo, se le quita el `WHEN ANY` (convención Firebird): ante un error de la base, Firebird deshace todo lo de la invocación (renglones, original, asiento y staging) y la excepción llega al backend y al `callbackError` de `confirmarDivision`, que ya muestra `BSAlert`. Las validaciones siguen devolviendo `RESULTADO` 0 con `MENSAJE_ERROR`. Es el mismo criterio que `PROC_UPD_CAMBIO_ART_RENG_PROV`.

### 6. Datos para el formulario al abrir
`PROC_INS_SEMI_DIV_RENG_PROV` agrega al final las salidas `ES_CONTABILIZADO`, `COD_CENTRO_COSTO_ORIG` y `CENTRO_COSTO_ORIG` (descripción). Así, con la misma llamada que ya hacen `abrirDivisionRenglon` y `abrirCambioArticulo`, el JS precarga el selector (`selectItem(cod, descripción)`) y lo deshabilita si corresponde. Se descartó agregar el centro de costo a `PROC_GET_COMP_PROV_X_COD`: lo usan otros flujos del formulario y no hace falta en `GRIDARTICULOS`.

`PROC_GET_CALC_DIV_RENG_PROV` agrega al final `COD_CENTRO_COSTO` y `CENTRO_COSTO`. `PROC_SET_CAMBIO_ART_RENG_PROV`, también.

### 7. Formulario
- `selDivCentroCosto` (SELECT AJAX, 17) en el contenedor de carga de `MODAL_DIVIDIR_RENGLON` (padre 1708644), después de `selDivArticulo`, `RESPONSIVE` `col-md-4`. `DATASET`: `SELECT * FROM PROC_GET_CENTROS_COSTOS`, clave `COD_CENTRO_COSTO`, descripción `DESCRIPCION`.
- `selCambioCentroCosto` (17), igual, en el contenedor de `MODAL_CAMBIAR_ARTICULO` (padre 1708663), después de `selCambioArticulo`, `col-md-4`. `selCambioArticulo` pasa de `col-md-6` a `col-md-4` para que entren en la fila.
- Columna `CENTRO_COSTO` (texto, sin clase numérica) en `GRILLA_DIVISION` y `GRILLA_CAMBIO_ARTICULO`, después de `DETALLE`.
- JS (variables `divContabilizado`, `divCentroCostoOrig`, `cambioContabilizado`):
  - `abrirDivisionRenglon` / `abrirCambioArticulo`: con `RESULTADO` 1, guardan `ES_CONTABILIZADO` y el centro de costo original, precargan el selector y lo deshabilitan si `ES_CONTABILIZADO` = 1. Un renglón sin centro de costo deja el selector vacío.
  - `agregarRenglonDivision`: manda `P_COD_CENTRO_COSTO` (o `undefined` si está vacío). Después de agregar, el selector vuelve al centro de costo original.
  - `calcularCambioArticulo`: manda `P_COD_CENTRO_COSTO`.
  - Evento nuevo `onSelectItem` de `selCambioCentroCosto` (tipo 17): llama a `calcularCambioArticulo()`. Sin artículo elegido, esa función ya limpia la grilla y sale (comportamiento existente, válido).
- Webservices: a `PROC_SET_SEMI_DIV_RENG_PROV` y `PROC_SET_CAMBIO_ART_RENG_PROV` se les registra `P_COD_CENTRO_COSTO` (`Integer`) y se agrega `@P_COD_CENTRO_COSTO` al final de su `SSQL`.

### 8. Condicionales de centro de costo: bloquean solo si el comprobante está contabilizado
`PRV_VAL_RENG_ORIG_DIV_PROV` consulta `PRV_GET_CONTAB_COMP_PROV` y aplica el bloqueo por `DET_COMPRO_PROV_COND_CC` solo con `ES_CONTABILIZADO` = 1. Las demás dependencias (`RELACIONES_COSTOS`, `CUENTAS_SECTORES`, cotizaciones, circuito, stock, descuentos y recargos) siguen bloqueando siempre. Como lo usan `PROC_INS_SEMI_DIV_RENG_PROV` y `PRV_CALC_DIV_RENGLON_PROV`, la regla vale para abrir, calcular y grabar, tanto en la división como en el cambio de artículo.

No hace falta un `DELETE` explícito: al borrar el renglón original, su FK en cascada borra sus filas de `DET_COMPRO_PROV_COND_CC`. Los renglones nuevos no tienen filas hasta que se regenera el asiento de módulo, que es justamente cuando se vuelven a calcular para todo el comprobante. Las de los demás renglones no cambian, porque esos renglones no cambian.

Con el comprobante contabilizado, el bloqueo se mantiene (decisión del desarrollador): sus condicionales corresponden a un asiento que ya está en la contabilidad.

Alternativa descartada: borrar todas las filas del comprobante en `PRV_DEL_ASIENTO_MOD_COMP_PROV`. Es innecesario, porque la regeneración ya lo hace, y sumaría escritura sobre renglones que no se tocan.

### 9. Sin parámetros con `DEFAULT`
Ningún SP del change usa parámetros opcionales: SQLHammer los elimina al guardar y un llamador que no pasa el parámetro deja de funcionar sin aviso.
- `PRV_CALC_DIV_RENGLON_PROV`: `P_MIN_DESTINOS` sin `DEFAULT`. `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV` pasan 2. `PRV_CALC_CAMBIO_ART_PROV` ya pasa 1.
- `PROC_SET_SEMI_DIV_RENG_PROV` y `PROC_SET_CAMBIO_ART_RENG_PROV`: `P_COD_CENTRO_COSTO` sin `DEFAULT` (Decisión 2).

Orden, para que nada deje de funcionar en el medio: primero los llamadores pasan el parámetro (scripts 14 y 15, y el `SSQL` de los webservices en 3.1) y después se quita el `DEFAULT` (16, 17 y 18).

## Risks / Trade-offs

- [Cambiar las salidas de `PRV_CALC_DIV_RENGLON_PROV` con dependientes compilados] → Las salidas nuevas van al final y los llamadores se recompilan en el mismo grupo, en orden (privados primero, después los públicos que los usan). Si Firebird rechaza el `CREATE OR ALTER`, se para y se consulta. Los rollbacks quedan en `rollback/`.
- [Borrar el asiento de módulo de un comprobante que el usuario esperaba ver contabilizado] → Es el criterio pedido. El asiento se vuelve a generar con el proceso habitual de asientos de compras. En DESARROLLO hay 39 comprobantes en ese estado.
- [El comprobante se contabiliza mientras el modal está abierto] → El cálculo y la grabación consultan `PRV_GET_CONTAB_COMP_PROV` en el momento: si ya está contabilizado, gana el centro de costo original, se exige la misma cuenta y no se borra el asiento.
- [Sin `WHEN ANY`, el usuario ve el mensaje técnico de la base en lugar de "No se pudo dividir el renglón"] → Es lo que pide la convención (el error llega al log). `confirmarDivision` lo muestra con su prefijo actual.
- [`PROC_LIST_SEMI_DIV_RENG_PROV` repite la regla del centro de costo efectivo] → Solo afecta lo que se ve antes de calcular. `btnCalcularDivision` y la grabación usan el cálculo.
- [Contabilizados con condicionales siguen bloqueados] → Son 5632 de 5649 en DESARROLLO: dividir o cambiar el artículo de un contabilizado queda, en la práctica, para los pocos que no las tienen. Es la regla pedida.
- [Los 39 comprobantes con asiento sin contabilizar pasan a poder dividirse y pierden su asiento de módulo al confirmar] → Es el objetivo del change. El asiento y sus condicionales se regeneran con `GENERAR_ASIENTO_PROV`.
- [Quitar un `DEFAULT` con un llamador que no pasa el parámetro] → Se aplica en el orden de la Decisión 9 y se verifica `RDB$VALID_BLR` de los llamadores después de cada script.

## Migration Plan

1. Respaldar en `rollback/` la versión vigente de los 9 SPs modificados (con `extract_ddl`).
2. Aplicar los scripts `01` a `12` de `db-scripts/modificarComprobantesProveedores/pendientes/` en DESARROLLO, en orden: tabla, privados nuevos, privados de cálculo, públicos.
2b. Respaldar `PRV_VAL_RENG_ORIG_DIV_PROV` y la versión vigente de los SPs que se vuelven a tocar, y aplicar 13 (`PRV_VAL_RENG_ORIG_DIV_PROV`), 14 y 15 (llamadores con `P_MIN_DESTINOS` = 2) y 16 (`PRV_CALC_DIV_RENGLON_PROV` sin `DEFAULT`).
3. Actualizar los dos webservices (parámetro y `SSQL`). Después, aplicar 17 y 18 (`P_COD_CENTRO_COSTO` sin `DEFAULT`).
4. Controles, columnas y JS. Compilar y verificar.

Rollback: aplicar en orden inverso los `rollback/*-rollback.sql` de los scripts 18 a 13 (antes de 17 y 18, sacar `@P_COD_CENTRO_COSTO` del `SSQL` solo si también se restauran 07 y 11). Después, los de los 9 SPs de 04 a 12, luego `DROP PROCEDURE PRV_DEL_ASIENTO_MOD_COMP_PROV`, `DROP PROCEDURE PRV_GET_CONTAB_COMP_PROV` y, al final, `ALTER TABLE SEMI_DET_DIV_RENGLONES_PROV DROP CONSTRAINT FK_SEMI_DET_DIV_RENG_PROV_CC` y `DROP COD_CENTRO_COSTO`. Del formulario: quitar los dos selectores, las dos columnas y el evento (desactivarlo), y restaurar el JS desde su versión anterior (`COD_MODIFICACION`). Los asientos de módulo borrados no se recuperan con el rollback: se regeneran con el proceso de asientos de compras.
