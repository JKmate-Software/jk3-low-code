**Tarea JKmate:** #5927 -- Bug: Cobertura de sepelio no aplica descuento configurado

## Why

Al agregar una cobertura de una entidad en un servicio de sepelio, el monto que se guarda como
`MONTO_CUBRE` se calcula sumando directo `COBERTURAS_ARTICULOS_FACTURAR.MONTO`, sin aplicar ningún
descuento configurado para esa cobertura -- el sistema factura/cubre de más porque ignora una
configuración que el negocio ya cargó. Además, el flujo de alta en `funeraria_cob_paq` inserta la
cobertura primero y recién después valida si correspondía insertarla, revirtiendo el alta con un
segundo webservice cuando detecta un duplicado -- un rodeo que genera un insert/delete innecesario
en cada alta duplicada y complejiza la lógica sin necesidad.

## What Changes

- El alta de una cobertura de entidad pasa a registrar el descuento configurado en
  `COBERTURAS_ARTICULOS_FACTURAR` en un campo `DESCUENTO` separado, **sin modificar**
  `MONTO_CUBRE` (que sigue siendo la suma de `MONTO`, sin descontar). Esto aplica a los dos
  procedures que hoy calculan `MONTO_CUBRE`/`MONTO` sin usar el descuento configurado:
  - `PROC_INSERT_COBERTURA_X_CODIGO` (usado por `abm/funeraria_cob_paq` vía el webservice
    `Insertar_Cob_Sep`) -- inserta también el campo `DESCUENTO` de `SERVICIO_SEPELIO_ENTIDADES`, que
    ya existe pero hoy queda sin usar.
  - `PROC_INS_COB_LLAMADA_COMPL` (usado por `abm/llamada_cob_paq` vía el webservice del mismo
    nombre) -- inserta el campo `DESCUENTO` en `CALL_CENTER_COBERTURAS`, que **no existe hoy y se
    agrega como parte de este change** (`ALTER TABLE ... ADD DESCUENTO T_MONEDA`).
- En `abm/funeraria_cob_paq`, el evento `BTNAGREGAR_CLICK` deja de insertar la cobertura y validar
  el duplicado (cobertura + entidad) después -- la validación se hace antes de insertar, evitando el
  ciclo actual de insertar y luego revertir con `Elim_Cob_Sep` cuando corresponde.
- `abm/llamada_cob_paq` no tiene este segundo problema: su alta ya delega validación + inserción +
  cálculo en una sola llamada atómica a `PROC_INS_COB_LLAMADA_COMPL` (evento
  `CONTROL_FORM_10038943_CLICK`) -- solo necesita el fix del cálculo del descuento y la columna
  nueva. Su grilla (`cargarGrid()`) hoy no muestra ningún campo de descuento en pantalla; este change
  no le agrega esa visualización (ver Non-Goals en `design.md`).
- `PROC_LLAMADA_A_SERVICIO_SEP` (dispara al convertir una llamada en servicio de sepelio) copia las
  coberturas de `CALL_CENTER_COBERTURAS` a `SERVICIO_SEPELIO_ENTIDADES`, pero hoy inserta el literal
  `0` en el campo `DESCUENTO` en vez de propagar `C.DESCUENTO` -- sin corregir esto, el descuento que
  `PROC_INS_COB_LLAMADA_COMPL` graba nunca llegaría a la facturación real (que lee de
  `SERVICIO_SEPELIO_ENTIDADES`). Se agrega este fix al alcance del change.

## Capabilities

### New Capabilities
- `funeraria_cob_paq/alta-cobertura-descuento-configurado`: alta de cobertura de entidad en
  servicio de sepelio, aplicando el descuento configurado en `COBERTURAS_ARTICULOS_FACTURAR` y
  validando duplicados antes de insertar (no formulario ni contrato de datos con requisitos ya
  documentados en un spec existente).
- `llamada_cob_paq/alta-cobertura-descuento-configurado`: alta de cobertura en llamada de call
  center, aplicando el mismo descuento configurado al calcular `MONTO_CUBRE`.

### Modified Capabilities
(ninguna -- no existe spec previo de estos formularios en `openspec/specs/`)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/100384963-funeraria_cob_paq/eventos/100384963-10038198-BTNAGREGAR_CLICK.js`
    (evento ya existente -- se edita directo el `.js`, sin tool MCP).
  - `JK3-ADA/Forms/100384995-llamada_cob_paq/` -- sin cambio de JS (el evento
    `100384995-10038943-CONTROL_FORM_10038943_CLICK.js` ya delega todo al SP; no requiere edición).
- **Tools MCP para el cambio estructural**: ninguna -- no se crean/modifican controles ni columnas
  de grilla, solo lógica de eventos ya existentes y de stored procedures.
- **Cambios de BD**: sí --
  - `ALTER TABLE CALL_CENTER_COBERTURAS ADD DESCUENTO T_MONEDA` (columna nueva, nullable) -- debe
    aplicarse antes que el `CREATE OR ALTER PROCEDURE` de `PROC_INS_COB_LLAMADA_COMPL` que la
    referencia.
  - `CREATE OR ALTER PROCEDURE` sobre `PROC_INSERT_COBERTURA_X_CODIGO` y sobre
    `PROC_INS_COB_LLAMADA_COMPL`, para calcular e insertar `DESCUENTO` = `SUM(COBERTURAS_
    ARTICULOS_FACTURAR.DESCUENTO)` en el campo del mismo nombre, sin modificar el cálculo de
    `MONTO_CUBRE`/`MONTO`.
  - `CREATE OR ALTER PROCEDURE` sobre `PROC_LLAMADA_A_SERVICIO_SEP`, para que el `INSERT INTO
    SERVICIO_SEPELIO_ENTIDADES ... SELECT ... FROM CALL_CENTER_COBERTURAS` propague `C.DESCUENTO`
    en vez del literal `0` que inserta hoy -- necesario para que el descuento sobreviva la conversión
    de llamada a servicio de sepelio y llegue a la facturación real.
  Los cuatro scripts se redactan como texto y quedan pendientes de confirmación explícita del
  desarrollador antes de ejecutarse (ver `db-scripts/README.md`).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna -- los webservices
  (`Insertar_Cob_Sep`, `PROC_INS_COB_LLAMADA_COMPL`) ya están linkeados en ambos formularios.
- **Otros consumidores de los procedures modificados** (según `JKMT_DONDE_SE_USA`, evidencia de
  texto sobre el código guardado -- no dependencia estructural garantizada):
  - `PROC_INSERT_COBERTURA_X_CODIGO` también se invoca (vía el mismo webservice `Insertar_Cob_Sep`)
    desde:
    - `abm/facturacion_serv_sepelio` (evento `FORM_SCRIPTS`) -- riesgo MEDIO: cambia solo la lógica
      interna (agrega el insert de `DESCUENTO`), misma firma de parámetros y misma estructura de
      resultado. Como el procedure es compartido, esta corrección también arregla gratis el mismo
      bug de datos (`DESCUENTO` sin registrar) para las coberturas que se den de alta desde este
      formulario, aunque no estaba en el alcance original de la tarea.
    - `abm/funeraria_art` (control `CONTROL_FORM_10039756`, evento
      `CONTROL_FORM_10039756_CLICK`) -- riesgo MEDIO, mismo motivo y mismo beneficio colateral.
  - `PROC_INS_COB_LLAMADA_COMPL` no tiene otros consumidores además de
    `abm/llamada_cob_paq` (`CONTROL_FORM_10038943_CLICK`), ya contemplado en el alcance de este
    change.
  - `PROC_LLAMADA_A_SERVICIO_SEP` también se invoca (vía el webservice `Insertar_Llamada_a_Ser_Sep`)
    desde `abm/llamada_art` y `abm/consulta_llamadas_cc` -- riesgo MEDIO en ambos (mismo motivo: solo
    cambia un literal por una columna existente en una subconsulta, sin tocar firma ni el resto de la
    lógica del procedure).
