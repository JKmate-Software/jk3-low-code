## 1. Scripts de base de datos (pendientes de confirmación)

- [x] 1.1 Escribir el script `ALTER TABLE CALL_CENTER_COBERTURAS ADD DESCUENTO` en
      `db-scripts/llamada_cob_paq/pendientes/agregar-columna-descuento-call-center-coberturas.sql`:
      agrega la columna `DESCUENTO` (dominio `T_MONEDA`, nullable, igual que
      `SERVICIO_SEPELIO_ENTIDADES.DESCUENTO`) a `CALL_CENTER_COBERTURAS`, que no la tiene hoy. Debe
      aplicarse **antes** que la tarea 1.3, que la referencia. No ejecutar contra la base sin
      confirmación explícita del desarrollador (ver `db-scripts/README.md`).
- [x] 1.2 Escribir el script `CREATE OR ALTER PROCEDURE PROC_INSERT_COBERTURA_X_CODIGO` en
      `db-scripts/funeraria_cob_paq/pendientes/registrar-descuento-configurado-insert-cobertura-x-codigo.sql`:
      agregar una variable local (ej. `V_DESCUENTO`) que calcule `(SELECT SUM(A.DESCUENTO) FROM
      COBERTURAS_ARTICULOS_FACTURAR A WHERE A.COD_COBERTURA = C.COD_COBERTURA)` -- mismo criterio que
      ya usa la subconsulta existente de `MONTO` -- e incluir `DESCUENTO` en el `INSERT INTO
      SERVICIO_SEPELIO_ENTIDADES` con ese valor. **No modificar** el cálculo de `MONTO`
      (`SUM(A.MONTO)` se mantiene igual) ni el `RETURNS` del procedure (la variable es local, no un
      parámetro de salida nuevo). No ejecutar contra la base sin confirmación explícita del
      desarrollador (ver `db-scripts/README.md`).
- [x] 1.3 Escribir el script `CREATE OR ALTER PROCEDURE PROC_INS_COB_LLAMADA_COMPL` en
      `db-scripts/llamada_cob_paq/pendientes/registrar-descuento-configurado-ins-cob-llamada-compl.sql`:
      en la rama `COD_ENTIDAD IS NOT NULL`, agregar una variable local que calcule `(SELECT
      SUM(A.DESCUENTO) FROM COBERTURAS_ARTICULOS_FACTURAR A WHERE A.COD_COBERTURA =
      C.COD_COBERTURA)` e incluir `DESCUENTO` en el `INSERT INTO CALL_CENTER_COBERTURAS` con ese
      valor (columna agregada en la tarea 1.1 -- este script requiere que 1.1 ya esté aplicada).
      **No modificar** el cálculo de `MONTO_CUBRE` ni tocar la rama `COD_ENTIDAD IS NULL`. No
      ejecutar contra la base sin confirmación explícita del desarrollador (ver
      `db-scripts/README.md`).
- [x] 1.4 Escribir el script `CREATE OR ALTER PROCEDURE PROC_LLAMADA_A_SERVICIO_SEP` en
      `db-scripts/llamada_cob_paq/pendientes/propagar-descuento-conversion-llamada-a-servicio-sep.sql`:
      en el `INSERT INTO SERVICIO_SEPELIO_ENTIDADES (..., DESCUENTO, ...) SELECT ... FROM
      CALL_CENTER_COBERTURAS C WHERE C.COD_LLAMADA = :COD_LLAMADA`, reemplazar el literal `0` que hoy
      se inserta en `DESCUENTO` por `C.DESCUENTO`. Sin este cambio, el descuento que graba la tarea
      1.3 se pierde al convertir la llamada en servicio de sepelio y nunca llega a la facturación
      real. **No modificar** ninguna otra parte de este procedure (es extenso y con lógica de negocio
      no relacionada a coberturas). Requiere que la tarea 1.1 ya esté aplicada (referencia la columna
      nueva). No ejecutar contra la base sin confirmación explícita del desarrollador (ver
      `db-scripts/README.md`).

## 2. Evento BTNAGREGAR_CLICK (abm/funeraria_cob_paq)

- [x] 2.1 Editar directo
      `eventos/100384963-10038198-BTNAGREGAR_CLICK.js` (evento ya existente, sin tool MCP): mover la
      llamada a `Get_Cob_Sep` que detecta la cobertura+entidad duplicada para que corra **antes**
      de `Insertar_Cob_Sep`, en vez de después.
- [x] 2.2 En el mismo archivo, invocar `Insertar_Cob_Sep` solo cuando la validación anterior no
      detecta duplicado; si detecta duplicado, mostrar directamente el mensaje "No puede volver a
      insertar la misma cobertura con Entidad" sin insertar.
- [x] 2.3 Eliminar la llamada a `Elim_Cob_Sep` que hoy revierte el insert después de detectarlo
      duplicado (ya no aplica una vez que la validación se hace antes de insertar).

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar/crear `playwright/specs/funeraria_cob_paq.spec.js` cubriendo: alta de
      cobertura de entidad con artículos que tienen `DESCUENTO` configurado (verificar que el campo
      `DESCUENTO`/input `txtDes` de la grilla queda pre-cargado con el descuento configurado, y que
      el campo `MONTO`/input `txtMon` no cambia respecto al comportamiento actual -- sigue siendo la
      suma de `MONTO` sin descontar) y alta de una cobertura+entidad ya existente (verificar que se
      muestra el mensaje de duplicado y no queda un registro duplicado en la grilla).
- [x] 3.2 Actualizar/crear `playwright/specs/llamada_cob_paq.spec.js` cubriendo: alta de cobertura
      de entidad con artículos que tienen `DESCUENTO` configurado. Como la grilla de
      `abm/llamada_cob_paq` no muestra ningún campo de descuento en pantalla, verificar el valor
      consultando directamente `CALL_CENTER_COBERTURAS.DESCUENTO` (o el webservice que la exponga)
      en vez de un elemento visible de la UI, y confirmar que `MONTO_CUBRE` no cambió.

## 4. Verificación manual

- [x] 4.1 Tras aplicar los scripts de la sección 1, verificar en la vista previa de
      `abm/funeraria_cob_paq` que al agregar una cobertura con artículos con descuento configurado
      el campo Descuento de la grilla muestra el valor esperado y el campo Monto no cambió, con
      captura o descripción explícita de lo visto. Confirmado por el desarrollador.
- [x] 4.2 Verificar en la vista previa de `abm/llamada_cob_paq` el mismo caso de alta (cobertura de
      entidad con descuento configurado). Con la tarea 5 ya implementada, se verificó directamente en
      la grilla (columna Descuento visible), en vez de por `query_database`. Confirmado por el
      desarrollador.
- [x] 4.3 Tras aplicar la tarea 1.4, convertir una llamada con cobertura de entidad con descuento
      configurado en servicio de sepelio (flujo `logicaConvertir`/`Insertar_Llamada_a_Ser_Sep`) y
      verificar con `query_database` que `SERVICIO_SEPELIO_ENTIDADES.DESCUENTO` quedó igual al valor
      que tenía en `CALL_CENTER_COBERTURAS.DESCUENTO` antes de convertir (no en `0`). Confirmado por
      el desarrollador: el descuento se propaga correctamente en la conversión.

## 5. Mostrar el descuento en la grilla de coberturas (abm/llamada_cob_paq)

- [x] 5.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_GET_COBS_CALL` en
      `db-scripts/llamada_cob_paq/pendientes/agregar-descuento-a-get-cobs-call.sql`: agregar
      `DESCUENTO` al `RETURNS` y al `SELECT`/`INTO` (leyendo `CCC.DESCUENTO` de
      `CALL_CENTER_COBERTURAS`). Campo de resultado nuevo, aditivo -- no quita ni renombra ninguno de
      los existentes. También lo usa `abm/llamada_art` (`JKMT_DONDE_SE_USA`), sin verse afectado por
      un campo agregado. No ejecutar contra la base sin confirmación explícita del desarrollador (ver
      `db-scripts/README.md`).
- [x] 5.2 En `eventos/100384995-FORM_SCRIPTS.js`, función `cargarGrid()`: agregar un texto de solo
      lectura con `resultados[idx].DESCUENTO` en cada fila de `GRIDCOB`, junto al monto ya mostrado
      (no editable, a diferencia del `txtDes` de `funeraria_cob_paq` -- ver Non-Goals en `design.md`).
- [x] 5.3 Agregar la columna correspondiente en el control de grilla `GRIDCOB` de
      `abm/llamada_cob_paq` (tool MCP `agregar_columna_grilla`), seguido del protocolo de
      compilación (`compilar_y_previsualizar` + relectura en frío de `form.json`/`form.html`).
- [x] 5.4 Verificar en la vista previa de `abm/llamada_cob_paq` que la grilla ahora muestra el
      Descuento de la cobertura `TESTING DESCUENTO` (u otra con descuento configurado), con captura o
      descripción explícita de lo visto -- una vez hecho esto, la tarea 4.2 puede reverificarse
      visualmente en vez de por `query_database`.
