**Tarea JKmate:** #6064 -- Parcelas contiguas JK3: SP PROC_DATOS_PARCELAS_CONTIG_JK3, tabla SEMI_PARCELAS_CONTIG y formulario web unificado

## Why

Hoy conviven dos formularios Delphi en el módulo MAPAS (`FormVisualizarParcelasContiguas`, vista
3x3, y `FormVisualizarParcelasContiguasGRANDE`, vista 6x6), ambos en uso en producción, con flujos
casi idénticos (InputBox de legajo + browser Delphi + botón de consulta) pero SPs y comportamiento
de color distintos, incluida una inconsistencia real: la vista grande en Honduras no pinta color por
un `{$IFDEF PRJ_HONDURAS}`, mientras la chica sí. No existe hoy ningún equivalente Low-Code JK3 de
esta funcionalidad. Se unifica en un único formulario web que reemplaza a ambos, dejando el color y
el tamaño de vista como opciones elegibles por el usuario en vez de comportamiento fijo por país.

## What Changes

- Crear formulario Low-Code JK3 nuevo que muestra el mapa de parcelas contiguas a una parcela
  buscada por legajo, con grilla 3x3 (chica) o 6x6 (grande) seleccionable, y color por estado de
  parcela activable/desactivable.
- Crear stored procedure `PROC_DATOS_PARCELAS_CONTIG_JK3`, adaptador de solo lectura sobre
  `PROC_DATOS_PARCELAS_CONTIGUAS2` (SP grande existente), estructurado en dos mitades (llenar tabla
  semitemporal / emitir con recorte y color) para poder incorporar más adelante particularidades de
  otro país sin tocar la mitad de emisión.
- Crear tabla semitemporal `SEMI_PARCELAS_CONTIG`, patrón `SEMI_` estándar de la base, reutilizando
  el generador compartido `GEN_TRANSACCION_SEMI`.
- Crear webservice tipo `DATASET_PROCEDURE` sobre el SP nuevo.
- Reutilizar el browser existente `buscarParcelaxLeg` (cod. 1003823) para la búsqueda por legajo, sin
  modificarlo.
- Los dos formularios Delphi y sus dos SPs actuales (`PROC_DATOS_PARCELAS_CONTIGUAS`,
  `PROC_DATOS_PARCELAS_CONTIGUAS2`) NO se tocan ni se eliminan; siguen funcionando igual.

## Capabilities

### New Capabilities
- `parcelas_contiguas/visualizacion-mapa-parcelas-contiguas`: formulario web que busca una parcela
  por legajo y muestra su mapa de parcelas contiguas (3x3 o 6x6), con color por estado de parcela
  opcional y opción de impresión.

### Modified Capabilities
(ninguna — los formularios y SPs Delphi existentes no cambian su comportamiento)

## Impact

- **Formulario/código afectado**: `JK3-ADA/Forms/<codProceso>-parcelas_contiguas/` (formulario nuevo,
  se crea de cero con `crear_formulario`; no existe hoy carpeta montada).
- **Tools MCP para el cambio estructural**: `crear_formulario`, `crear_control` (INPUT SEARCH,
  HTMLBOX, CSSBOX, RADIOLIST/INPUT RADIO), `crear_webservice_desde_procedure`,
  `linkear_webservice_formulario`, `linkear_browser_formulario`, `crear_evento_control`/
  `crear_evento_formulario`, `compilar_y_previsualizar`.
- **Cambios de BD**: sí — objetos nuevos, sin tocar objetos existentes:
  - `CREATE TABLE SEMI_PARCELAS_CONTIG` (tabla semitemporal, patrón `SEMI_`, charset ISO8859_1).
  - `CREATE PROCEDURE PROC_DATOS_PARCELAS_CONTIG_JK3` (adaptador sobre
    `PROC_DATOS_PARCELAS_CONTIGUAS2`, contrato RESULTADO/MENSAJE_ERROR).
  - Ambos scripts se escriben en `db-scripts/parcelas_contiguas/pendientes/` (ver tasks.md) y quedan
    condicionados a confirmación explícita del desarrollador antes de ejecutarse — no forman parte de
    este paso de planificación.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`** (una vez creado el
  formulario): el webservice nuevo sobre `PROC_DATOS_PARCELAS_CONTIG_JK3` y el browser existente
  `buscarParcelaxLeg` (cod. 1003823).
- **Objetos consumidos sin modificar**: `PROC_DATOS_PARCELAS_CONTIGUAS2` y su cadena interna
  (`PROC_DATOS_LEG_PARCELA`, `PROC_DATOS_PARCELA`, `PROC_DATOS_POR_MINGO`,
  `PROC_DATOS_POR_MINGO_CEIBA`, `PROC_LETRA_ANT`, `PROC_LETRA_POST`); tablas `PARCELA`,
  `ESTADOS_PARCELA`, `MANZANA`, `ZONAS_PARQUES`.
