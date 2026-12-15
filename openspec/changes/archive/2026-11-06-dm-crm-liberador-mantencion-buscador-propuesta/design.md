## Context

Motivación en `proposal.md`. Estado actual relevante (relevado el 2026-11-02):

- `crm_plan_de_prevision_costo` ya tiene la modal `modalBuscadorPropuesta` (control 1117411952) con
  `filtro_propuesta`, `filtro_documento` y `btnBuscarPropuesta`, el bloque `#divPltPropuesta` (en un
  HTMLBOX) y las funciones `mostrarBuscadorPropuesta()` / `abrirBuscadorPropuestas()` en
  `eventos/1002011632-FORM_SCRIPTS.js`. Hoy solo se usan para ampliación (`ES_AMPLIACION`, que llega por
  `ws_crm_Plan_De_Prevision`). La propuesta elegida viaja en `data.COD_PROPUESTA` (sesión
  `datosPreContrato`) hasta `ws_crm_crear_precontrato_2` → `PROC_CREAR_PRE_CONTRAT_DESC_MOV`, que la
  graba en `PRE_CONTRATOS.COD_PROPUESTA`.
- `PROC_CREAR_PRE_CONTRAT_DESC_MOV` llama a `PROC_SET_PRE_CONTRATOS_ART` con `NULL` en los parámetros 37
  (`COD_PROPUESTA_RELACIONADA`) y 39 (`COD_CONFIG_CUOTA_PER_REL`).
- En Valles Unidos (y Chile) el precontrato se aprueba en la auditoría de precontratos, que solo revisa y
  aprueba, con `Grabar_Propuesta` → `PROC_GRABAR_PROPUESTA` (analizado sobre `valles-unidos-test`). Ese
  SP ya: toma `PRE_CONTRATOS.COD_PROPUESTA` como propuesta cabecera; si el tipo es liberador y hay
  `COD_PROPUESTA_RELACIONADA`, da de baja `COD_CONFIG_CUOTA_PER_REL` con `EDOBAJALIB` y
  `FECHA_BAJA = FECHA_CONTRATO` (`@FECHA` del día con `PRJ_IVAN_MARTINEZ`), y graba
  `CONTRATOS.COD_CONFIGURACION_RELA`.
- Datos de Valles Unidos: 99,8 % de las propuestas con mantención tienen una sola cuota activa; las 5
  con dos son errores de carga. `EDOBAJALIB` no existe ni en Valles Unidos ni en DESARROLLO.

## Goals / Non-Goals

**Goals:**
- Que el único cambio de backend sea completar los dos campos que `PROC_GRABAR_PROPUESTA` ya consume.
- No tocar la rama de ampliación ni la firma de objetos compartidos.

**Non-Goals:**
- Cambiar `PROC_GRABAR_PROPUESTA` o `PROC_GRABAR_PROPUESTA_MOV`.
- Que la cuota a liberar se elija a mano: queda determinada por la propuesta (una sola activa).
- Bloquear desde el backend la venta de un liberador sin propuesta (ver Decisión 5).

## Decisions

**1. Flag por `ws_crm_obterner_datos_del_plan`, no por `ws_crm_Plan_De_Prevision`.**
Se agrega `ES_LIBERADOR_MANTENCION` al SSQL existente con un `LEFT JOIN TIPOS_CONTRATOS`:

```sql
SELECT P.COD_TIPO_CONTRATO, P.COD_LISTA_PRECIO, P.COMENTARIOS_VENDEDOR,
       COALESCE(T.ES_LIBERADOR_MANTENCION, 0) AS ES_LIBERADOR_MANTENCION
FROM PLANES_MOV P
LEFT JOIN TIPOS_CONTRATOS T ON T.COD_TIPO_CONTRATO = P.COD_TIPO_CONTRATO
WHERE P.COD_PLAN_MOV = @PLAN_ID
```

SSQL previo (rollback): `SELECT COD_TIPO_CONTRATO, COD_LISTA_PRECIO, COMENTARIOS_VENDEDOR FROM PLANES_MOV WHERE COD_PLAN_MOV = @PLAN_ID`.
Alternativa descartada: agregarlo a `PROC_MM_GET_PLAN_MOV_BY_ID` junto a `ES_AMPLIACION`. Acopla el
change a la ampliación, que en Valles Unidos no está desplegada (falta la columna `ES_AMPLIACION`). El
webservice es SQL directo (excepción histórica a "solo SPs"); se mantiene el patrón para no reemplazar un
objeto con 7 consumidores. Agregar una columna de salida es riesgo BAJO.

**2. Buscador nuevo (`PROC_LIST_PROPUESTAS_LIB_CRM` + `BROW_PROC_LIST_PROPUESTAS_LIB_CRM`) en vez de
modificar `PROC_GET_PROPUESTAS_CRM`.** Las reglas son distintas: sin lugares, una fila por propuesta,
filtro por una sola cuota activa y devolución de `COD_CONFIGURACION`. Además `PROC_GET_PROPUESTAS_CRM` no
existe en Valles Unidos. Es un SP de listado para browser: devuelve solo filas, sin el contrato
`RESULTADO`/`MENSAJE_ERROR`, igual que `PROC_GET_PROPUESTAS_CRM`. Mantiene los nombres de salida
`PROPUESTA`, `PARCELA` y `CLIENTE` para que el JS los muestre igual que en ampliación. El cliente es el
de la cuota (`CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE`, quien paga la mantención) y `PARCELA` lista los
legajos de las parcelas de la propuesta con `LIST`.

**3. JS: rama paralela que no altera la ampliación.** En `FORM_SCRIPTS.js`:
- variables nuevas `es_liberador` y `cod_propuesta_liberador`;
- `cargarDatosLiberador()`, llamada desde el callback de `cargarPlanDePrevision()`, que ejecuta
  `ws_crm_obterner_datos_del_plan` con `PLAN_ID: ID_INTER`; si `ES_LIBERADOR_MANTENCION == 1`, pone
  `es_liberador = true` y muestra `#divPltPropuesta`;
- `abrirBuscadorPropuestas()` deriva a una nueva `abrirBuscadorPropuestasLiberador(legajo, documento)`
  cuando `es_liberador` (el cuerpo de ampliación queda igual);
- en `#siguiente`, antes de `crearPreContrato()`: si `es_liberador` y `cod_propuesta_liberador == ""`,
  `BSAlert` y `return`;
- en `crearPreContrato()`, `data.COD_PROPUESTA` toma `cod_propuesta_ampliacion` o
  `cod_propuesta_liberador` (los dos son excluyentes por negocio).
Alternativa descartada: reutilizar `cod_propuesta_ampliacion`; mezcla dos conceptos en una variable con
nombre engañoso.

**4. `PROC_CREAR_PRE_CONTRAT_DESC_MOV` resuelve la cuota internamente.** Lee
`ES_LIBERADOR_MANTENCION` junto con la `CATEGORIA` del tipo de contrato y, si es 1 y `COD_PROPUESTA` no
es nulo, cuenta las cuotas activas de la propuesta antes del `UPDATE OR INSERT INTO PRE_CONTRATOS`. Si no
hay exactamente una, devuelve `RESULTADO = 0` + `MENSAJE` (el contrato que el SP ya usa) y sale sin
grabar. Si hay una, pasa `COD_PROPUESTA` y esa `COD_CONFIGURACION` en los parámetros 37 y 39 de las dos
llamadas a `PROC_SET_PRE_CONTRATOS_ART`. Así la firma no cambia (sus 7 consumidores no se enteran) y la
regla de negocio vive en la base (BD-01), no en el JS.

**5. Sin propuesta, el backend no falla.** La obligatoriedad se controla en el formulario. Otros
consumidores de `PROC_CREAR_PRE_CONTRAT_DESC_MOV` (cotizaciones, widgets) pueden generar precontratos de
planes liberadores sin pasar por esta pantalla; hacerlos fallar está fuera del pedido.

**6. `EDOBAJALIB` como configuración por base.** `UPDATE OR INSERT ... MATCHING (MACRO)` en
`CONFIGURACION_GENERAL` (el trigger `CRE_CONFIGURACION_GENERAL` asigna el código). El valor depende de
los estados de deuda de cada cliente: en Valles Unidos es 26 "PERPETUA" (script aparte, ya generado).
En DESARROLLO no existe un estado "PERPETUA" (el 26 es "IN"), así que la macro va como **dato de prueba**
(`datos-prueba/`, descartable) con 92 "UTILIZADO" (inactivo), solo para verificar la baja; decisión del
desarrollador del 2026-11-02.

**7. Check en `abm/tipos_contratos` sin validaciones.** Es un CHECKBOX con
`CAMPO = ES_LIBERADOR_MANTENCION`, igual que los otros flags del panel "Configuracion"
(`FINANCIAR_CON_PLAN_VENTA`, `ES_ALQUILER`). El ABM lo lee y lo graba solo. Un valor nulo se ve
destildado y al grabar queda en 0, que los SPs tratan igual que nulo (`COALESCE(..., 0)`). No se agrega
ninguna validación contra la categoría ni contra "Asocia Nueva Cuota Periodica"; decisión del
desarrollador del 2026-11-06.

## Risks / Trade-offs

- [Un consumidor de `PROC_CREAR_PRE_CONTRAT_DESC_MOV` manda `COD_PROPUESTA` con un plan liberador y
  una propuesta con 0 o 2 cuotas] → recibe `RESULTADO = 0` con `MENSAJE` donde antes grababa. Hoy ningún
  tipo de contrato está marcado como liberador (ni en DESARROLLO ni en Valles Unidos), así que el
  riesgo empieza cuando se marque uno; queda como caso de prueba.
- [Varias llamadas a `ws_crm_obterner_datos_del_plan` en la misma pantalla] → una llamada más al cargar,
  liviana (una fila por PK).
- [La cuota elegida en el browser deja de ser la única activa entre la búsqueda y la grabación] → el SP
  vuelve a contar al grabar y rechaza; la baja usa la cuota calculada en ese momento.
- [`PROC_GRABAR_PROPUESTA` no valida que la cuota sea de la propuesta] → la garantía la dan el browser y
  el SP del precontrato, que solo toman cuotas de la propuesta elegida.
- [Despliegue en Valles Unidos] → además del cambio hay que correr el script de `EDOBAJALIB` y marcar
  los tipos de contrato liberadores desde `abm/tipos_contratos` cuando el cliente lo decida.

## Migration Plan

1. DESARROLLO: rollback de `PROC_CREAR_PRE_CONTRAT_DESC_MOV`, scripts de `pendientes/` (con ok del
   desarrollador vía `jkmate-apply`), datos de prueba, webservice, browser y JS.
2. Valles Unidos (por el desarrollador, a mano): `EDOBAJALIB`, el SP nuevo, la nueva versión de
   `PROC_CREAR_PRE_CONTRAT_DESC_MOV` (comparar antes con la de esa base por si difiere), el webservice,
   el browser, el formulario y el formulario `abm/tipos_contratos`, por el circuito de despliegue
   habitual.
3. Rollback: restaurar `PROC_CREAR_PRE_CONTRAT_DESC_MOV` desde `rollback/`, el SSQL previo del
   webservice (Decisión 1) y la versión anterior de `FORM_SCRIPTS.js`; `DROP PROCEDURE
   PROC_LIST_PROPUESTAS_LIB_CRM`; eliminar el check de `abm/tipos_contratos` con `eliminar_control`; revertir los datos de prueba (`EDOBAJALIB` y el tipo 21). Sin datos
   que migrar.
