## Context

El formulario `JK3-ADA/Forms/1125813958-observacionesRetiroExtinto/` está creado en blanco, sin
`NOMBRE_TABLA` (no es un ABM) - ver proposal.md "Why" para la motivación. El catálogo de controles
de JK3 (`skills/esquema-controles.json` del formulario) no tiene un tipo nativo de lienzo/canvas ni
de firma digital. Aplican las reglas de `docs/convenciones/preferencias-formularios.md`: GRID-01
(SELGRID fuera de un ABM, nunca DATAGRID), CTRL-01 (desplegables de BD siempre SELECT AJAX), CTRL-03
(cantidades enteras en INPUT INT) y BD-01 (la lógica vive en SPs, el JS solo junta valores y llama
al webservice). Ya existen en DESARROLLO: el circuito completo de indumentaria por servicio
(`abm/indumentaria`, `1000110356-indumentaria`, también sin ABM - ver Decisión 3) y el circuito de
"Retiro Extinto" sobre `SERVICIOS_SEPELIOS_OPERADORES`/`FUNCIONES_OPERACIONES_SERV_SEP` que ya usa
`PROC_GET_RETIROS_EMPLEADO` (ver Decisión 4).

## Goals / Non-Goals

**Goals:**
- Digitalizar el control completo (encabezado, lienzo del cuerpo, observaciones, indumentaria,
  firma) reusando patrones y objetos ya existentes en el sistema en vez de reinventar: el circuito
  de indumentaria completo de `abm/indumentaria`, y el join de `SERVICIOS_SEPELIOS_OPERADORES` que
  ya usa `PROC_GET_RETIROS_EMPLEADO`.
- Resolver el "marcado sobre la imagen" y la "firma" con el mismo mecanismo (Canvas HTML5 embebido
  en HTMLBOX), sin depender de ninguna librería externa por CDN (prohibido en este proyecto).

**Non-Goals:**
- Devolución de indumentaria: `SERVICIOS_SEPELIOS_INDUMENTA.CANT_DEVUELTA`/`FECHA_HORA_DEVOLUCION`
  ya existen en la tabla pero pertenecen a un circuito posterior (devolución a la familia), fuera de
  este change.
- Estructurar el dibujo del cuerpo como coordenadas o catálogo de tipos de lesión - alcanza con
  guardar la imagen resultante (ver proposal.md "Fuera de alcance").
- Impresión del control.

## Decisions

### 1. Lienzo de dibujo (cuerpo y firma): HTMLBOX + Canvas HTML5 vanilla
No hay control nativo de dibujo/firma en el catálogo de JK3. Se usa un control `HTMLBOX`
(`COD_TIPO_CONTROL` 29) con un `<canvas>` embebido en su `TEXTO`, y JS propio (eventos
`pointerdown`/`pointermove`/`pointerup`, Canvas 2D API) en el `FORM_SCRIPTS.js` del formulario - sin
librerías de CDN (regla de red del repo). El mismo mecanismo se reusa dos veces: un canvas con la
imagen de silueta de fondo (marcado del cuerpo) y un canvas en blanco (firma). Al guardar, cada
canvas exporta `toDataURL('image/png')` a un `INPUT HIDDEN` (base64), que viaja en el webservice de
guardado final.
- Alternativa descartada: librería de firma tipo signature-pad por CDN - prohibido (reglas de red
  JS del repo, sin excepción).
- Alternativa descartada: `INPUT FILE` con foto subida por el usuario - no resuelve marcar
  interactivamente sobre la imagen ya provista.

### 2. Persistencia de las imágenes: `SERVICIO_SEPELIO.IMAGEN_MARCAS_CUERPO`/`IMAGEN_FIRMA_RETIRA`, BLOB `SUB_TYPE 1` (texto), nunca `SUB_TYPE 0`
No existía ninguna columna de imagen en `SERVICIO_SEPELIO`. Se agregaron `IMAGEN_MARCAS_CUERPO`,
`IMAGEN_FIRMA_RETIRA` y `ACLARACION_RETIRA` (`VARCHAR(100)`). **Primer intento (incorrecto):** las 2
columnas de imagen se crearon como BLOB `SUB_TYPE 0` (binario real), razonando que una imagen "es"
binario. **Descartado tras probarlo en DESARROLLO** (Claude in Chrome contra el formulario
compilado): el motor de webservices dinámicos de JK3 no convierte un string base64 a `byte[]` al
pasar por un *stored procedure* - tira `Unable to cast object of type 'System.String' to type
'System.Byte[]'`, tanto al escribir (INSERT/UPDATE vía procedure) como al leer (un BLOB grande
devuelto por un procedure vuelve `null`, confirmado con `IMAGEN_MARCAS_CUERPO`/`IMAGEN_FIRMA_RETIRA`
en `null` pese a tener datos reales en la tabla). Comparando contra los únicos casos reales de
firma/foto que *sí* andan en este sistema (`CONFIG_CUOTAS_PER_TEMP.FIRMA`, webservice
`ws_crm_agregar_firma_a_configuracion`, formulario `abm/crm_paso5`): su columna también es BLOB
`SUB_TYPE 1` (texto) - el patrón establecido en toda la base es guardar el base64 tal cual, como
texto, nunca decodificarlo a bytes reales. Se recrearon las 2 columnas como `SUB_TYPE 1` (estaban
vacías, sin pérdida) - ver Decisión 6 para el ajuste correspondiente del lado del webservice. Script
aplicado en
`db-scripts/observacionesRetiroExtinto/aplicados/20261116-fix-imagenes-retiro-blob-subtype-texto.sql`
(con su rollback, no recomendado - reintroduce el bug).
- Alternativa descartada: tabla aparte (p. ej. `SERVICIO_SEPELIO_RETIRO_IMG`) - se descarta porque
  la relación es 1:1 con el servicio y no hay historial que versionar.

### 3. Grilla de indumentaria: reusar el circuito ya existente de `1000110356-indumentaria`
El formulario `abm/indumentaria` (`1000110356-indumentaria`) ya resuelve exactamente este problema -
una grilla de indumentaria por `COD_SERVICIO_SEPELIO`, sin ABM (`NOMBRE_TABLA` vacío), con SELGRID
(`COD_TIPO_CONTROL` 20, GRID-01) - con un circuito de guardado ya construido y probado. Se reusa tal
cual, sin ningún SP ni webservice nuevo:
- **Alta/baja de fila en la grilla**: 100% client-side, sin llamada al servidor
  (`FuncionesGrillas.agregarFilaInline('INDUMENTARIAS', row)` /
  `FuncionesGrillas.eliminarFilaInline('INDUMENTARIAS', i)` - ver `eventos/*-FORM_SCRIPTS.js` de ese
  formulario, funciones `agregarFila()`/`eliminarFilaIndumentaria()`).
- **Listar** (al abrir, y para refrescar tras guardar): webservice `getIndumentariaXServSepelio` →
  `PROC_GET_INDUMENTA_X_SSE(COD_SERVICIO_SEPELIO)` - ya devuelve la descripción (join con
  `INDUMENTARIAS`), cantidades, usuario y fecha de recepción.
- **Guardar** (botón "Guardar", reemplaza todas las filas reales de ese servicio por el estado actual
  de la grilla): 1) `getProximoCodGenerador` con `NOMBRE_GENERADOR: 'GEN_SEMI_SERV_SEP_INDUMENTA'`
  para obtener un `FILTRO`; 2) por cada fila de la grilla, `grabarDevolSemiFormIndum` (→
  `PROC_GRABAR_DEVOL_SEMI_INDUM`, upsert en el staging `SEMI_SERV_SEP_INDUMENTA` con ese `FILTRO`);
  3) `grabarServSepIndumentaria` (→ `PROC_GRAB_SERV_SEP_IND_REAL`, que borra lo que había en
  `SERVICIOS_SEPELIOS_INDUMENTA` para ese `COD_SERVICIO_SEPELIO` e inserta todo lo del staging con
  ese `FILTRO`, limpiando el staging al final).
- Se linkean los 4 webservices existentes (`getIndumentariaXServSepelio`,
  `grabarDevolSemiFormIndum`, `grabarServSepIndumentaria`, `getProximoCodGenerador`) a
  `observacionesRetiroExtinto`, y se adapta el mismo JS (sin las columnas de devolución, fuera de
  alcance - Non-Goals). El artículo (`COD_INDUMENTARIA`) se elige con el mismo `BrowserIndumentariaFormIndumentaria`
  que ya usa `abm/indumentaria`, en vez de un SELECT AJAX nuevo - mismo criterio de reuso.

### 4. Encabezado: `PROC_GET_ENCAB_RETIRO_SEPELIO` nuevo, por `COD_SERVICIO_SEPELIO`
`VC_SERVICIO_SEPELIO` no tiene columnas directas para Chofer/Acompañante/Ciudad. El dato real sale
de `SERVICIOS_SEPELIOS_OPERADORES` (filtrado por `OPERACION = 'Retiro Extinto'`, un empleado puede
tener 0..N filas) + `EMPLEADOS` + `FUNCIONES_OPERACIONES_SERV_SEP.TIPO_FUNCION` (`'CONDUCTOR'` =
chofer, `'ACOMPAÑANTE'` = acompañante - valores reales verificados en DESARROLLO), más
`SERVICIO_SEPELIO.TRASLADA_DESDE` para "Ciudad" y `SERVICIOS_SEPELIOS_EXTINTOS` →
`EXTINTOS.APELLIDO_NOMBRE` para "Fallecido". Ya existe `PROC_GET_RETIROS_EMPLEADO` con esta misma
lógica de join, pero lista servicios por empleado (no por servicio) y devuelve chofer+acompañante
concatenados en un solo campo (`CHOFER_ACOMPANANTE`) - no sirve tal cual porque el papel pide los
dos por separado. En `FORM_ONLOAD`, el JS lee `COD_SERVICIO_SEPELIO` del querystring (`RequestJKMT`)
y llama al webservice nuevo sobre `PROC_GET_ENCAB_RETIRO_SEPELIO`, parametrizado por
`COD_SERVICIO_SEPELIO`, que separa chofer y acompañante en dos campos devueltos (reusando el mismo
patrón de `LIST()` de `PROC_GET_RETIROS_EMPLEADO` para el caso de más de un empleado por función).
El mismo SP devuelve también `OBSERV_CUERPO_RETIRO`, `IMAGEN_MARCAS_CUERPO`, `IMAGEN_FIRMA_RETIRA` y
`ACLARACION_RETIRA` ya guardados, para precargar el formulario al reabrirlo (tasks 4.4/5.2) sin un
segundo webservice de lectura. Script aplicado en
`db-scripts/observacionesRetiroExtinto/aplicados/20261116-proc-get-encab-retiro-sepelio.sql`.
**Corrección posterior** (pedido del desarrollador, ver tasks.md 1.5): las observaciones del cuerpo
NO se guardan en `SERVICIO_SEPELIO.OBSERV_RETIRA` (esa columna la usa el circuito de logística de
retiro/despacho, `PROC_GET_DATOS_RETIRO_EXTINTO`, y pisarla mezclaba dos cosas distintas). Se agregó
`SERVICIO_SEPELIO.OBSERV_CUERPO_RETIRO`, propia de este control -
`db-scripts/observacionesRetiroExtinto/aplicados/20261116-add-observ-cuerpo-retiro.sql`.

### 5. Firma + aclaración
Firma: mismo patrón del punto 1 (canvas en blanco). Aclaración: INPUT TEXT simple sobre
`SERVICIO_SEPELIO.ACLARACION_RETIRA` (texto libre, no hay catálogo de familiares).

### 6. Guardado y lectura del encabezado: SQL directo en el webservice, no vía *stored procedure* (excepción a BD-01)
`PROC_UPD_RETIRO_SEPELIO` y `PROC_GET_ENCAB_RETIRO_SEPELIO` existen y tienen la lógica completa
(`UPDATE`/`SELECT` con sus columnas, validación de servicio inexistente), pero sus **webservices**
(`crear_webservice_desde_procedure` los arma siempre como `SELECT * FROM PROC(...)`, tipo
`DATASET_PROCEDURE`) no funcionan para estos BLOB grandes - ver Decisión 2 y Risks. Confirmado
empíricamente que ni `SELECT * FROM PROC(...)` ni `EXECUTE PROCEDURE PROC(...)` (con el webservice
tipado `DATASET_PROCEDURE` o `EXECUTE_PROCEDURE`) resuelven el problema: la falla es específica de
invocar un *procedure*, no de qué variante de invocación. El SQL de ambos webservices se reescribió
a mano (`modificar_webservice`) como SQL directo (`UPDATE SERVICIO_SEPELIO SET ... WHERE
COD_SERVICIO_SEPELIO = @P_COD_SERVICIO_SEPELIO` / `SELECT ... FROM SERVICIO_SEPELIO S ... WHERE
S.COD_SERVICIO_SEPELIO = @P_COD_SERVICIO_SEPELIO`, con las dos sub-consultas de chofer/acompañante
como subconsultas escalares), tipo `DATASET_SQL` - mismo patrón que
`ws_crm_agregar_firma_a_configuracion`. Los *stored procedures* (`PROC_UPD_RETIRO_SEPELIO`,
`PROC_GET_ENCAB_RETIRO_SEPELIO`) quedan en la base con su lógica completa y correcta (documentación/
posible reuso directo por SQL), pero **no son invocados por estos 2 webservices** - excepción puntual
a BD-01, igual que ya hace el resto del sistema para este mismo problema (firmas/fotos). El JS junta
los `toDataURL()` de los dos canvas (sin prefijo `data:...;base64,`, función `soloBase64()`), el
texto de observaciones y la aclaración, y llama al webservice. El alta/baja de filas de indumentaria
se guarda aparte, al momento de cada acción en la grilla (Decisión 3), no en este guardado final.

## Risks / Trade-offs

- [Canvas JS vanilla sin librería] -> más código propio para manejar puntero y limpiar el trazo. →
  Mitigación: una única función reusable en `FORM_SCRIPTS.js` para los dos canvas (cuerpo y firma).
- [3 columnas nuevas en `SERVICIO_SEPELIO`] -> la tabla ya es muy ancha. → Mitigación: ninguna
  necesaria más allá de la revisión habitual del script por el desarrollador antes de aplicarlo; es
  consistente con el resto de columnas BLOB ya existentes en la tabla.
- [Sin control nativo de firma] -> en un dispositivo táctil de gama baja la firma puede salir pobre.
  → Mitigación: usar eventos `pointer*` (no solo `mouse*`) y validar manualmente en el dispositivo
  real que usan los choferes antes de cerrar la tarea.
- **[Limitación de plataforma, no de este change]** Los webservices dinámicos de JK3 autogenerados
  sobre un *stored procedure* (`crear_webservice_desde_procedure`, `SELECT * FROM PROC(...)` o
  `EXECUTE PROCEDURE PROC(...)`) no manejan bien BLOB grandes: un parámetro `BLOB SUB_TYPE 0`
  tira `Unable to cast object of type 'System.String' to type 'System.Byte[]'` al escribir, y un
  `BLOB` (de cualquier subtipo) devuelto por el procedure puede volver `null` al leer si es grande
  (confirmado con ~8-15KB de base64; `OBSERV_RETIRA`, de 3 caracteres en la prueba, sí volvía bien -
  el tamaño parece ser lo que rompe la lectura vía procedure, no el tipo). → Mitigación aplicada acá:
  SQL directo en el webservice (Decisión 6), nunca `SELECT */EXECUTE PROCEDURE`, para cualquier
  columna `BLOB` que vaya a cargar datos de tamaño real (imagen, firma, archivo). Si otro change
  toca un caso parecido, vale la pena promover esta nota a una regla de
  `docs/convenciones/preferencias-formularios.md` (categoría BD) en vez de redescubrirlo cada vez.

## Migration Plan

Formulario nuevo sin usuarios previos: no hay datos que migrar ni comportamiento previo que romper.
El único cambio de esquema (3 columnas nuevas en `SERVICIO_SEPELIO`) es aditivo y no toca filas
existentes; no requiere rollback de datos, solo el `DROP` de las columnas si se necesitara deshacer
(script de rollback aparte, ver tasks.md).

## Open Questions

- ¿En qué dispositivo (tablet, celular, notebook) se va a usar el formulario? Afecta el tamaño
  responsive del canvas, no el comportamiento - a confirmar con el desarrollador antes de fijar el
  CSS definitivo.
