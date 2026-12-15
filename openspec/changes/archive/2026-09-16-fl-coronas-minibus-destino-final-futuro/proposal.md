**Tarea JKmate:** #6012 -- Agregar campos Cantidad de Coronas y Utiliza Minibus en ABM Funeraria Destino Final

## Why

El ABM Funeraria Destino Final (`100384967-funeraria_des_fin`) no permite registrar, para el
traslado de un servicio, la cantidad de coronas florales que van a llevar ni si se va a usar
minibus. Logística necesita estos dos datos para poder inferir después cuántos vehículos
porta-coronas hacen falta. Surge de la tarea de análisis #6011.

Estos dos campos aplican únicamente al circuito de clientes con el precompilador `PRJ_FUTURO`
activo, no al resto de los clientes.

## What Changes

- Se agregan 2 columnas nuevas a `SERVICIO_SEPELIO`: `CANTIDAD_CORONAS` (INTEGER DEFAULT 0) y
  `UTILIZA_MINIBUS` (SMALLINT DEFAULT 0).
- Se agregan los 2 parámetros nuevos a `PROC_INGRESAR_DATOS_SERV_CALLE` y a su `UPDATE` interno
  sobre `SERVICIO_SEPELIO`.
- Se agregan los 2 parámetros nuevos a los dos webservices que envuelven ese procedure:
  `Insertar_Dest_Final` e `Insertar_Dest_Final_Futuro` (ver Impact — este segundo no está
  declarado hoy como dependencia del formulario).
- Se crean 2 controles nuevos ("Cantidad de Coronas": INPUT INT; "Utiliza Minibus": INPUT CHECK)
  dentro de un DIV nuevo (`DIVCORMINI`) anidado **dentro** del panel existente
  `CONTROL_FORM_10039383` ("Cortejo y Agenda de Vehículos"), hermano del DIV
  `CONTROL_FORM_1123468` que agrupa su contenido preexistente.
- Se agrega en `FORM_ONLOAD.js`, dentro del bloque `existePrecompilador("PRJ_FUTURO")` ya
  existente, la lógica que muestra `CONTROL_FORM_10039383` (y con él, `DIVCORMINI`) y oculta
  `CONTROL_FORM_1123468` (Vehículos/Kilometraje/Cortejo/Agenda preexistentes). Se elimina, del
  mismo bloque, el hide actual de `CONTROL_FORM_10008357` (ya no hace falta ocultar el DIV padre).
  Para el resto de los clientes, `CONTROL_FORM_10039383` sigue oculto por defecto — sin cambios.
- Se agrega en `FORM_SCRIPTS.js` la lectura de los 2 controles nuevos y su envío como parámetros
  tanto a `Insertar_Dest_Final` como a `Insertar_Dest_Final_Futuro`.

**Nota de alcance (aclarada por el desarrollador respecto a la tarea original):** los 2 campos
nuevos deben quedar visibles solo para clientes `PRJ_FUTURO`, reutilizando el panel existente
"Cortejo y Agenda de Vehículos" (`CONTROL_FORM_10039383`) como contenedor. Para esos mismos
clientes, el contenido preexistente de ese panel (Vehículos, Kilometraje, Cortejo, Agenda Coches)
pasa a ocultarse — ver Design para el detalle del mecanismo y el trade-off de título aceptado.

## Capabilities

### New Capabilities
- `funeraria_des_fin/campos-vehiculo-prj-futuro`: alta de "Cantidad de Coronas" y "Utiliza Minibus"
  en el ABM Funeraria Destino Final, visibles y persistidos solo para clientes con precompilador
  `PRJ_FUTURO`.

### Modified Capabilities
(ninguna — no hay specs existentes de este formulario cuyos requisitos cambien; los 5 campos
preexistentes del panel Vehículos y la sección Cortejo/Agenda no cambian de comportamiento)

## Impact

- **Formulario**: `JK3-ADA/Forms/100384967-funeraria_des_fin/` — nuevo panel/contenedor de
  controles (MCP `crear_control`), nuevo evento/edición en
  `eventos/100384967-FORM_ONLOAD.js` y `eventos/100384967-FORM_SCRIPTS.js`.
- **Base de datos**: `ALTER TABLE SERVICIO_SEPELIO` (2 columnas nuevas) + `CREATE OR ALTER
  PROCEDURE PROC_INGRESAR_DATOS_SERV_CALLE` (2 parámetros nuevos) — script a redactar en
  `db-scripts/funeraria_des_fin/pendientes/`, sin ejecutar hasta confirmación del desarrollador.
- **Webservices existentes modificados** (ambos envuelven `PROC_INGRESAR_DATOS_SERV_CALLE` y son
  los únicos consumidores del procedure según `JKMT_DONDE_SE_USA`, ambos dentro de este mismo
  formulario):
  - `Insertar_Dest_Final` (riesgo **ALTO** — agrega parámetro de entrada).
  - `Insertar_Dest_Final_Futuro` (riesgo **ALTO** — agrega parámetro de entrada). Es el webservice
    que efectivamente usan los clientes `PRJ_FUTURO` al guardar (`FORM_SCRIPTS.js` conmuta a este
    nombre bajo `existePrecompilador("PRJ_FUTURO")`).
- **Dependencia faltante detectada (no se linkea en este change)**: `Insertar_Dest_Final_Futuro`
  se usa activamente en `FORM_SCRIPTS.js` pero no está declarado en
  `dependencias/dependencias.json` de este formulario. Queda señalado para que el desarrollador
  decida si quiere linkearlo — no se linkea automáticamente.
