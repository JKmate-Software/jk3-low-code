## Context

Ver proposal.md (Why). Estado actual relevante:

- El frame `abm/frame_buscadorpropuestas` llama a `BuscadorPropuestas_Callback(resultados)` con
  `COD_PARCELA` siempre y `COD_INHUMACION` solo en la búsqueda por Nombre Inhumado. El frame no se
  toca.
- `getInhumacionesXParcela` (`PROC_GET_INHUMACIONES_X_PARCELA`) con `ACCION` nulo ya filtra
  `EXHUMO = 0` y devuelve `COD_INHUMACION`, `NRO_INHUMACION`, `NOMBRE_INHUMADO`,
  `COD_RECEPTACULO`, `RECEPTACULO`.
- `PRV_SET_SEMI_LUGARES` cuenta libres solo con `DISPONIBLE_INHUMAR = 1`.
  `PROC_UPD_LUGAR_INHUMACION` ya desocupa los lugares actuales antes de ocupar los nuevos, por lo
  que soporta "mismo lugar" sin cambios.
- El control del evento `BTNSEL_CLICK` (111747527) no existe en `form.json`: el evento es huérfano.
- Único consumidor de `PROC_SET_SEMI_LUGARES` (SP y webservice) es `BTNFIJAR_CLICK` de este
  formulario (`JKMT_DONDE_SE_USA` + `RDB$DEPENDENCIES`).

## Goals / Non-Goals

**Goals:**
- Una única fuente de verdad en JS para "la inhumación seleccionada": el valor de
  `selInhumacion`, reflejado en `COD_INHUMACION_HIDDEN`.
- Cambio de SP mínimo y retrocompatible en comportamiento (parámetro nulo = lógica actual).

**Non-Goals:**
- No filtrar por `COD_PROPUESTA` (como hacía el combo Delphi `JkMtInhumados`): se lista por
  parcela, que es lo que el frame garantiza devolver en todos los modos de búsqueda.
- No reescribir el armado HTML del mapa en `crearLugarParcela` más allá de limpiar opciones y
  encadenar la carga de nivel/posición.

## Decisions

1. **SELECT AJAX (tipo 17, como `selReceptaculo`) con DATASET parametrizado** (decisión del
   desarrollador, revisada 2026-09-24; reemplaza al select plano poblado por JS).
   DATASET `SELECT COD_INHUMACION, NOMBRE_INHUMADO FROM PROC_GET_INHUMACIONES_X_PARCELA(@COD_PARCELA_ENTRADA, NULL)`,
   `CAMPO_CLAVE_DATASET` = `COD_INHUMACION`, `CAMPO_DESC_DATASET` = `NOMBRE_INHUMADO`: se reusa el
   SP que el formulario ya consume (sin DDL); `ACCION` nulo filtra `EXHUMO = 0`. El parámetro se
   alimenta desde JS con `JKSelectInstances["selInhumacion"].filtros = {COD_PARCELA_ENTRADA: ...}`, mismo
   patrón que `OBS_GESTION` en `consultageneralcliente`. Tipo y DATASET los carga el desarrollador
   a mano sobre el control ya creado (1117412293). Alternativa descartada: SP nuevo con texto
   `NRO - NOMBRE` (requería DDL; el número ya se ve en `nroInhumacion`).
2. **Cache de la lista en memoria**: `BuscadorPropuestas_Callback` guarda las filas de
   `getInhumacionesXParcela` en una variable de `FORM_SCRIPTS` (`let inhumacionesParcela = []`)
   y el cambio de selección busca la fila por `COD_INHUMACION` (reemplaza a `resultados[0]`).
   Alternativa descartada: re-llamar al webservice en cada cambio del select.
3. **Función única `cargarInhumacion(codInhumacion)`** en `FORM_SCRIPTS`, llamada solo desde el
   evento `ONSELECTITEM` de `selInhumacion` (`crear_evento_control`, que solo invoca la función,
   según convención JS). Preselección y autoselección usan
   `JKSelectInstances["selInhumacion"].selectItem(COD_INHUMACION, NOMBRE_INHUMADO)` con la fila
   cacheada, y la limpieza usa `.clean()`; ambos disparan `ONSELECTITEM`, así no hay dos caminos
   de carga. El evento `change` del select plano se comenta. Hace: setear
   `COD_INHUMACION_HIDDEN`, limpiar `FILTRO_HIDDEN` (la selección de `SEMI_LUGARES` previa era de
   otra inhumación), cargar cabecera/receptáculo desde la cache, y llamar a
   `crearLugarParcela`. Sin selección: limpia cabecera/receptáculo/nivel/pos y el mapa.
4. **Sin carrera nivel/posición**: `crearLugarParcela(codParcela, alTerminar)` vacía
   `selNivel`/`selPos` con `.empty()`, agrega opciones y recién en su callback de éxito ejecuta
   `alTerminar`, que llama a `PROC_GET_LUGAR_INHUMACION_X_INH` y fija `selNivel`/`selPos`.
   `BTNACTUALIZAR_CLICK` sigue llamando `crearLugarParcela` sin callback.
5. **SP: parámetro al final con DEFAULT NULL** (`P_COD_INHUMACION INTEGER DEFAULT NULL`) en
   `PROC_SET_SEMI_LUGARES` y al final de `PRV_SET_SEMI_LUGARES`. Ponerlo al final y con default
   deja válidas llamadas SQL posicionales viejas. En `PRV_SET_SEMI_LUGARES` la condición pasa a:
   `COALESCE(E.DISPONIBLE_INHUMAR, 0) = 1 OR EXISTS (SELECT 1 FROM LUGAR_INHUMACION LI WHERE
   LI.COD_INHUMACION = :P_COD_INHUMACION AND LI.COD_PARCELA = L.COD_PARCELA AND
   LI.COD_NIVEL = L.COD_NIVEL AND LI.COD_LUGAR = L.COD_LUGAR)`. Con parámetro nulo el `EXISTS`
   es falso → comportamiento actual. Se agregan los encabezados Nombre/Descripción/Última
   modificación (y Pre/Postcondiciones en el privado) según `firebird-conventions`; se mantiene el
   contrato `RESULTADO`/`MENSAJE_ERROR` del público tal cual (no se cambia su largo para no tocar
   la salida).
6. **Webservice**: `agregar_parametro_webservice` (`P_COD_INHUMACION`, `Integer`) y
   `modificar_webservice` para agregar `@P_COD_INHUMACION` al final del SSQL. Verificar después
   con `consultar_parametros_webservice`.
7. **`BTNSEL_CLICK`**: se comenta el cuerpo (con fecha), no se borra — convención JS "no borrar
   código". El control ya no existe, así que el evento no se dispara.

## Risks / Trade-offs

- [Deploy desfasado: webservice con `@P_COD_INHUMACION` antes de aplicar el ALTER del SP] →
  Orden fijo: primero aplicar los scripts de BD (con confirmación), luego webservice y JS.
- [El usuario cambia de inhumado después de Fijar y pulsa Actualizar] → `cargarInhumacion`
  limpia `FILTRO_HIDDEN`, así `PROC_UPD_LUGAR_INHUMACION` rechaza con "No se han seleccionado
  lugares para actualizar."
- [Parcela con muchas inhumaciones históricas] → solo se listan `EXHUMO = 0`.
- [Criterio "7994" en el mockup es `NRO_INHUMACION`, no `COD_INHUMACION`] → texto de la opción
  usa `NRO_INHUMACION`, valor usa `COD_INHUMACION`.

## Migration Plan

1. Scripts `db-scripts/cambiar_lugar_receptaculo/pendientes/` → revisión y confirmación del
   desarrollador → ejecución → mover a `aplicados/` con prefijo de fecha.
2. Webservice (parámetro + SSQL), control, eventos, compilar.
3. Rollback: restaurar los DDL previos de ambos SP (se guardan en el mismo script como bloque
   comentado) y quitar el parámetro del webservice.
