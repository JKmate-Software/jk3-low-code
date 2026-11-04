## Why

Al abrir un asiento en `abm/ingreso_asientos`, `completarGrillaDetAsientos()` resuelve las
descripciones de la grilla de detalle con hasta 4 webservices **sincrónicos por fila** (cuenta,
proveedor, empleado, cliente). En Valles Unidos hay 20 asientos con más de 500 filas y el asiento
9742 tiene 1.956 (≈7.800 llamadas en serie), así que la carga se vuelve inusable. Además, si un
código vacío llega como `null`, la guarda `!== ""` no lo filtra y `PROC_GET_PROVEEDORES_X_COD(NULL, 0)`
devuelve el padrón completo de proveedores (976 filas en Valles, 4.632 en DESARROLLO) en cada fila.

## What Changes

- Se reutiliza el SP existente `PROC_GET_DET_ASIENTO_X_COD(COD_ASIENTO_ENTRA, ITEM_ENTRA)`, que ya
  devuelve el detalle de un asiento: se le **agregan 4 columnas de salida** (`CUENTA`, `PROVEEDOR`,
  `EMPLEADO`, `CLIENTE`) con el mismo texto que muestran hoy los 4 webservices. Los parámetros y las
  columnas que ya tiene no cambian. Con `COD_ASIENTO_ENTRA` informado, el filtro pasa a ser una
  igualdad directa (sin `COALESCE`) para que use el índice. El resultado es el mismo.
- Webservice nuevo `PROC_GET_DET_ASIENTO_X_COD` (hoy el SP no tiene webservice), linkeado a
  `ingreso_asientos`.
- `completarGrillaDetAsientos()` (FORM_SCRIPTS) hace **una sola llamada por asiento** y asigna las
  descripciones a cada fila por `COD_CUENTA` + `ITEM`. Un código vacío (`null`, `""`, `0`) deja la
  descripción vacía y nunca dispara una búsqueda.
- Las funciones `getDescripcionCodCuenta/Proveedor/Empleado/Cliente`, que quedan sin uso, se comentan
  (convención: no borrar código).
- Sin cambios visibles para el usuario más allá del tiempo de carga.

## Capabilities

### New Capabilities
- `ingreso_asientos/carga-grilla-detalle`: carga de las descripciones de la grilla de detalle al
  abrir un asiento existente con una cantidad de llamadas de red constante, sin importar cuántas
  filas tenga.

### Modified Capabilities
<!-- Ninguna: `ingreso_asientos/rendimiento-alta-fila-grilla-detalle` exige que la carga inicial
     resuelva las descripciones igual que antes, y este change lo mantiene. -->

## Impact

- **Formulario**: `JK3-ADA/Forms/1002011628-ingreso_asientos/eventos/1002011628-FORM_SCRIPTS.js`
  (`completarGrillaDetAsientos` y las 4 funciones `getDescripcionCod*`). Es la edición de un evento
  existente: se escribe el `.js` completo y se compila con `compilar_y_previsualizar`.
- **Tools MCP**: `crear_webservice_desde_procedure` (alta del webservice y link al formulario en una
  sola llamada) y `compilar_y_previsualizar`. Sin cambios de controles ni de columnas de grilla.
- **BD**: se modifica `PROC_GET_DET_ASIENTO_X_COD`
  (`db-scripts/ingreso_asientos/pendientes/alter-proc-get-det-asiento-x-cod.sql`). Antes se extrae su
  cuerpo actual a `rollback/alter-proc-get-det-asiento-x-cod-rollback.sql`. No hay cambios de
  esquema. `PROC_GET_CUENTAS_X_CODIGO`, `PROC_GET_PROVEEDORES_X_COD`, `PROC_GET_EMPLEADO_X_CODIGO` y
  `PROC_GET_CLIENTES_X_CODIGO` quedan como están.
- **Consumidores de `PROC_GET_DET_ASIENTO_X_COD`** (`JKMT_DONDE_SE_USA`):
  - `Browser_asientos_nuevo` (`COD_FORMULARIO_BROWSER` 1008439) (riesgo BAJO: recibe 4 columnas de
    salida nuevas, y la lógica interna cambia sin cambiar el resultado de las columnas que ya tiene).
    Está huérfano: no está linkeado a ningún formulario ni lo referencia ningún JS, ni en DESARROLLO
    ni en `valles-unidos-test`. No se revisaron otras bases de cliente ni apps fuera de JK3.
- **Dependencias**: el webservice `PROC_GET_DET_ASIENTO_X_COD` se agrega a
  `dependencias/dependencias.json` (lo linkea la misma tool). Los 4 webservices por código siguen
  declarados: se pueden deslinkear en otro change, si no los usa ningún otro evento.
- **Clientes**: el problema se midió en Valles Unidos (`valles-unidos-test`), que tiene el mismo bucle.
  Llevar el SP, el webservice y el evento a Valles queda fuera de este change y sigue el circuito
  habitual de pase.
