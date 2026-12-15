**Tarea JKmate:** #6065 -- Mapa de manzanas: visualizar parcelas por estado de mantenimiento y por tipo de contrato

## Why

El mapa web de parcelas (`abm/mapaManzanas`) solo colorea por `ESTADOS_PARCELA`. El Delphi
`UGraficoParque` ya permite además colorear por mora de mantenimiento o por tipo de contrato
(`CheckMantenimientos`/`checktiposcontr`), así que quien necesita ver esa información hoy tiene
que abandonar el mapa web y abrir el cliente Delphi.

## What Changes

- Se agregan dos checkboxes mutuamente excluyentes en `Div_Lateral` ("Visualizar Mantenimientos" /
  "Visualizar Tipos Contratos") que cambian el criterio de coloreado de las parcelas del SVG, sin
  disparar una nueva llamada de red ni reconstruir el mapa (se cachea la respuesta de
  `datosMapaPacXMan` y se repinta en cliente).
- La leyenda del HTMLBOX `Estados` pasa a derivarse del modo activo (estado / mantenimiento / tipo
  de contrato) usando el dataset de la manzana ya dibujada.
- El stored procedure `PROC_DATOS_MAPA_PARC_X_MAN2` (detrás del webservice `datosMapaPacXMan`) gana
  tres salidas nuevas: `ESTADO_MANT`, `COLOR_MANT_WEB` y `COLOR_TIPO_CONT_WEB`. Ya devuelve hoy
  `COD_ESTADO_MANT`, `COD_ESTADO_TIPO_CONT`, `COLOR_TIPO_CONT` (color crudo `TColor` de
  `TIPOS_CONTRATOS.COLOR`) y `TIPO_CONTRATO` (nombre) — estos cuatro no se tocan, la salida nueva
  `COLOR_TIPO_CONT_WEB` es su análogo en hex, mismo patrón que `COLOR`/`COLOR_WEB` ya usado para
  `ESTADOS_PARCELA`. No se modifica ni quita ningún parámetro/salida existente.
- `ESTADOS_DEUDAS` y `TIPOS_CONTRATOS` ganan la columna `COLOR_WEB` (hex), análoga a
  `ESTADOS_PARCELA.COLOR_WEB`. Se hace backfill de los 13 colores de estados de deuda activos que
  hoy tienen `COLOR` cargado en `ESTADOS_DEUDAS` (convertidos de `TColor` BGR a hex web); el resto
  queda en NULL. `TIPOS_CONTRATOS` (44 filas) no tiene ningún `COLOR` cargado hoy, así que no hay
  nada que migrar — toda fila queda en NULL (se pinta gris en el cliente) hasta que se cargue a
  mano o exista el follow-up de ABM con colorpicker.
- Se crea en `ESTADOS_DEUDAS` la fila `COD_ESTADO_DEUDA = -1` / `ESTADO = 'SIN MANT'` (no existe
  hoy en la base), con `COLOR_WEB = '#c7c2c2'`. El procedure ya devuelve `COD_ESTADO_MANT = -1`
  para parcelas sin propuesta activa; esta fila lo hace resoluble por join en vez de hardcodeado en
  el cliente.
- Se corrige el bug de `Alerta()` que dejaba doble `#` al restaurar el color de una parcela que
  deja de estar resaltada.
- **Fuera de alcance** (documentado explícitamente, no es un olvido): sin grilla de filtrado por
  estado como en el Delphi; sin cambios en `getPtoMzaXParque` ni en la vista "Todas las Manzanas"
  (ahí los dos checks quedan deshabilitados); no se regulariza `dependencias/dependencias.json`; no
  se agrega ABM de colores para `TIPOS_CONTRATOS`/`ESTADOS_DEUDAS` (queda como follow-up conocido:
  el modo Tipos Contratos pinta gris hasta que exista una pantalla para cargar `COLOR_WEB`).

## Capabilities

### New Capabilities
- `mapa_manzanas/modos-coloreado-parcelas`: modos de coloreado del mapa SVG de parcelas (estado /
  mantenimiento / tipo de contrato), su leyenda derivada y la regla de exclusión mutua entre los dos
  checkboxes nuevos.

### Modified Capabilities
(ninguna — no hay specs previos de `abm/mapaManzanas` en `openspec/specs/`)

## Impact

- **Código/formulario:** `JK3-ADA/Forms/1002011517-mapaManzanas/` (`abm/mapaManzanas`, proceso
  1002011517). Cambios de estructura: dos controles INPUT CHECK nuevos en `Div_Lateral`. Cambios de
  código: `JK3-ADA/Forms/1002011517-mapaManzanas/eventos/1002011517-FORM_SCRIPTS.js` (cacheo de
  `datosMapaPacXMan`, `colorDeParcela()`, `etiquetaDeParcela()`, `pintarParcelas(modo)`,
  `renderLeyenda(modo)`, `cambiarModo()`, fix de `Alerta()`) y dos eventos `onChange` nuevos sobre
  los checkboxes.
- **Tools MCP:** `crear_control` (los dos checkboxes), `crear_evento_control` (los dos `onChange`),
  `compilar_y_previsualizar` para cerrar la tanda antes de releer `form.json`/`form.html`.
- **Base de datos:** sí hay cambios de esquema — `ALTER TABLE ESTADOS_DEUDAS ADD COLOR_WEB
  VARCHAR(20)`, `ALTER TABLE TIPOS_CONTRATOS ADD COLOR_WEB VARCHAR(20)` (mismo tipo que
  `ESTADOS_PARCELA.COLOR_WEB`), INSERT de la fila `-1`/`SIN MANT`, UPDATE de backfill de 13 colores
  sobre `ESTADOS_DEUDAS`, y `ALTER PROCEDURE PROC_DATOS_MAPA_PARC_X_MAN2` agregando 3 salidas.
  Ningún DDL/INSERT se ejecuta directo: los scripts van en `db-scripts/mapa_manzanas/pendientes/` y
  requieren confirmación explícita del desarrollador antes de aplicarse (ver design.md para el
  orden y los valores exactos).
- **Dependencias nuevas a declarar:** ninguna — `datosMapaPacXMan` ya está en uso por el formulario;
  solo cambian sus salidas, no se agrega un webservice/browser/reporte nuevo.
- **Impacto medido con `JKMT_DONDE_SE_USA('PROC_DATOS_MAPA_PARC_X_MAN2', null, null, null)`:** un
  único consumidor, el propio `abm/mapaManzanas` vía `FORM_SCRIPTS`. Riesgo **BAJO** (solo se agregan
  campos de resultado nuevos, no se quita/renombra/cambia tipo de nada existente).
