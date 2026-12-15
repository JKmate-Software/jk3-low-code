## Context

Ver proposal.md (Why). Estado actual relevante:

- `PLAN_SERV_SOC_SUCURSALES` (PK `COD_PLAN_SERVICIO_SOCIAL`, `COD_SUCURSAL`) ya relaciona planes con
  sucursales y se edita desde la grilla DATAGRID `CONTROL_FORM_1111698` del ABM
  `abm/plan_servicios_sociales` (columnas `CONTROL_GRID_1111698_1` Sucursal, SELECT AJAX con dataset
  `PROC_GET_SUCURSALES`, y `CONTROL_GRID_1111698_2` `COD_PLAN_SERVICIO_SOCIAL`, oculta).
- `abm/crm_cotizacion_productos` (`eventos/111741626-FORM_SCRIPTS.js`, `inicializarValores()`):
  `selSucursal` (1117411069, SELECT AJAX, dataset `PROC_SUCURSALES_X_USU`) solo se ve con
  `PRJ_ROVIEDO`; `selPlantillaCuotaPer` (1117411068, dataset `PROC_GET_PLANTILLAS_X_VEND_JK3`) toma la
  plantilla de la macro `CRMPLNTDEF` con `cargarPlantillaPorDefecto()` y se oculta. `selSucursal` no
  tiene eventos.
- Al cotizar, `ws_crm_listar_planes` (`PROC_GET_PRODUCTOS_SERV2(@COD_PLANTILLA, @COD_GRUPO,
  @COD_SUCURSAL)`) filtra los productos por plan maestro y sucursal solo si la categoría de la
  plantilla no tiene `COD_ENTIDAD_XDEF`; si la tiene, filtra por `PLAN_SERVSOC_ENTIDADES_CONVENIO` y no
  mira la sucursal. Hoy el JS manda `COD_PLANTILLA` vacío por el selector sin `#`
  (`FORM_SCRIPTS.js:248`), así que siempre cae en la rama por sucursal.
- `PROC_INSERT_PRE_CONFIG` ya toma los talonarios de `PLANTILLAS_CUOTAS_PE_SUCURSALES` para
  (plantilla, sucursal) al crear el precontrato.

## Goals / Non-Goals

**Goals:**
- Guardar la plantilla en la misma fila plan + sucursal que ya existe, sin tabla nueva.
- Resolver "qué plantilla corresponde a esta sucursal" en un SP (BD-01), y que el JS solo aplique el
  resultado.

**Non-Goals:**
- No se modifica `PROC_GET_PRODUCTOS_SERV2` ni `PROC_INSERT_PRE_CONFIG`.
- No se valida en el ABM que una sucursal tenga una sola plantilla entre todos sus planes: es
  configuración, y el CRM la detecta y avisa.
- No cambia la visibilidad de `selPlantillaCuotaPer` (sigue la lógica actual de `CRMPLNTDEF`).

## Decisions

### D1. Columna en `PLAN_SERV_SOC_SUCURSALES`, no tabla nueva
`COD_PLANTILLA_CUOTA_PERIODICA INTEGER` (admite NULL) con FK
`FK_PLAN_SERV_SOC_SUC_PLANTILLA` a `PLANTILLAS_CUOTAS_PERIODICAS`. NULL = comportamiento actual.
- Alternativa: tabla `PLAN_SERV_SOC_SUC_PLANTILLAS`. Descartada: duplica la PK de la tabla existente y
  obliga a una segunda grilla en el ABM.
- Alternativa: deducir la plantilla de `PLANTILLAS_GENERADORES_CUOPER` + `PLANTILLAS_CUOTAS_PE_SUCURSALES`
  sin DDL. Descartada: regla implícita, invisible en el ABM y frágil si otra plantilla usa el mismo
  generador.

### D2. Columna "Plantilla" en la grilla del ABM
Se agrega a `CONTROL_FORM_1111698` con `agregar_columna_grilla`: `CAMPO` `COD_PLANTILLA_CUOTA_PERIODICA`,
SELECT AJAX (17, CTRL-01) con dataset
`SELECT COD_PLANTILLA_CUOTA_PERIODICA, NOMBRE FROM PROC_GET_PLANTILLAS_CUOTAS_PER` (SP existente sin
parámetros), `CAMPO_CLAVE_DATASET` `COD_PLANTILLA_CUOTA_PERIODICA`, `CAMPO_DESC_DATASET` `NOMBRE`,
`REQUERIDO` 0, `EDITABLE` 1, `GRABAR` 1, `CLAVE_PRIMARIA` 0. Mismo formato de dataset que la columna
Sucursal de esa grilla. No hace falta tocar eventos del ABM: la DATAGRID graba sola en `TABLA_ASOCIADA`.

### D3. SP `PROC_GET_PLANT_X_SUC_PLAN_SS(P_COD_SUCURSAL)` (28 caracteres)
Devuelve una fila por plantilla distinta (`COD_PLANTILLA_CUOTA_PERIODICA`, `NOMBRE`) de
`PLAN_SERV_SOC_SUCURSALES` para la sucursal, con plantilla no nula, cuyo plan está vigente
(`CURRENT_DATE BETWEEN FECHA_VIGENCIA_DESDE AND FECHA_VIGENCIA_HASTA`) y `ES_INSTITUCIONAL = 0`, el
mismo criterio de plan que usa `PROC_GET_PRODUCTOS_SERV2` en la rama por sucursal. Lleva el contrato
`RESULTADO`/`MENSAJE_ERROR` porque lo invoca la app directo: con `P_COD_SUCURSAL` nulo devuelve una
fila con `RESULTADO = 0` y mensaje; si no, cada fila con `RESULTADO = 1`, y ninguna fila si no hay
plantilla configurada. Sin manejador `WHEN ANY` (convención de la casa). El webservice se da de alta con
`crear_webservice_desde_procedure` con el mismo nombre del SP y su parámetro registrado se verifica con
`consultar_parametros_webservice` antes de escribir el JS.

### D4. Evento `onSelectItem` de `selSucursal`
`selSucursal` es SELECT AJAX (17): se usa `onSelectItem` (confirmarlo en
`skills/esquema-eventos.json`, `relaciones_controles`). El evento solo llama a una función nueva
`aplicarPlantillaSucursal()` en `FORM_SCRIPTS.js`, que:
1. Si no está `PRJ_ROVIEDO` o la sucursal quedó vacía, no cambia nada respecto del comportamiento
   actual (con sucursal vacía restaura la plantilla de `CRMPLNTDEF`).
2. Llama a `PROC_GET_PLANT_X_SUC_PLAN_SS` y, según la cantidad de filas con `RESULTADO = 1`:
   - 1: `JKSelectInstances["selPlantillaCuotaPer"].selectItem(cod, nombre)`.
   - 0: vuelve a `cargarPlantillaPorDefecto(requisitos.CRMPLNTDEF[0].VALOR_ENTERO)` si la macro tiene
     valor; si no, deja el combo sin selección.
   - más de 1: `BSAlert` de mala configuración y deja el combo sin selección.
   Con `RESULTADO = 0` muestra `MENSAJE_ERROR` con `BSAlert`.
Cómo dejar el SELECT AJAX sin selección se confirma contra la API de `JKSelectInstances` en el
`AGENTS.md`/skills del formulario al implementar (no se usa `alert`).

### D5. Corrección del selector
`FORM_SCRIPTS.js:248`: `$("selPlantillaCuotaPer").val()` pasa a `$("#selPlantillaCuotaPer").val()`, y
como en las demás llamadas, se manda `undefined` si viene vacío.

## Risks / Trade-offs

- [La plantilla real hace que `PROC_GET_PRODUCTOS_SERV2` use la rama por entidad (si la categoría de la
  plantilla tiene `COD_ENTIDAD_XDEF`) y deje de filtrar por sucursal] → requisito de configuración: las
  categorías de las plantillas ACOMPAÑAR y de `CRMPLNTDEF` en la base de Ramón Oviedo tienen
  `COD_ENTIDAD_XDEF` nulo. Task de verificación con un `SELECT` en la base del cliente (o pedido al
  desarrollador si no está registrada); si no se cumple, se frena y se decide con el desarrollador.
- [Con `PRJ_FUTURO`, el SP aplica filtros fijos por plantilla (631; 615 y 616) que hoy no se aplican en
  este formulario por el bug] → es el comportamiento que el SP ya pretendía; se menciona en Impact.
- [La corrección cambia el listado de productos para todos los clientes, no solo Ramón Oviedo.
  Verificado en DESARROLLO (`PRJ_FUTURO`, plantilla de `CRMPLNTDEF` 573 con `COD_ENTIDAD_XDEF = 1`):
  `PROC_GET_PRODUCTOS_SERV2` pasa de los productos 12, 9, 10, 3, 2, 5 a 12, 4, 2, 5, 8] → decisión del
  desarrollador (2026-11-16): se mantiene la corrección para todos, como comportamiento correcto. No se
  limita a `PRJ_ROVIEDO`.
- [`UNIR_PLAN_SS` no copia la plantilla al unificar planes] → fuera de alcance, anotado en proposal.md.
- [El `ALTER TABLE` no es idempotente (falla si la columna ya existe)] → script corto de dos sentencias;
  si falla la primera porque ya existe, se revisa a mano antes de seguir.
- [Más de una plantilla por sucursal] → no se impide en el ABM; el CRM avisa y no elige.

## Migration Plan

1. Respaldo del DDL actual de `PLAN_SERV_SOC_SUCURSALES` en `rollback/`.
2. Aplicar el `ALTER` (columna + FK) y el SP en DESARROLLO (con ok, vía `jkmate-apply`).
3. Alta del webservice, columna de grilla, evento y JS; compilar ambos formularios.
4. Despliegue en el cliente (Ramón Oviedo), en orden: columna + FK de `PLAN_SERV_SOC_SUCURSALES`, SP y
   webservice `PROC_GET_PLANT_X_SUC_PLAN_SS`, ABM `100841039` (columna de grilla) y CRM `111741626`
   (evento `onSelectItem` de `selSucursal` y `FORM_SCRIPTS`). Requisito previo verificado en la prueba
   (2026-11-16): los SPs del flujo de cotización del cliente tienen que grabar `COD_SUCURSAL` en
   `PRE_CONFIG_CUOTAS_PERIODICAS` como en DESARROLLO (en Oviedo había uno desactualizado y lo actualizó el
   desarrollador); sin eso `PROC_INSERT_PRE_CONFIG` no encuentra el talonario por sucursal.
5. Rollback: `ALTER TABLE PLAN_SERV_SOC_SUCURSALES DROP CONSTRAINT FK_PLAN_SERV_SOC_SUC_PLANTILLA`,
   `ALTER TABLE PLAN_SERV_SOC_SUCURSALES DROP COD_PLANTILLA_CUOTA_PERIODICA`, `DROP PROCEDURE
   PROC_GET_PLANT_X_SUC_PLAN_SS` (antes, quitar la columna de la grilla y el evento).
