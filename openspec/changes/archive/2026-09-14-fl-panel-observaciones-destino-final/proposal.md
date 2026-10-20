**Tarea JKmate:** #5986 -- Agregar panel "Observaciones" (Destino Final) en formulario Funeraria Destino Final

## Why

El formulario `100384967-funeraria_des_fin` no tiene ningún control para cargar observaciones libres
del destino final del servicio, pese a que el circuito de datos ya está armado de punta a punta: el
webservice `Insertar_Dest_Final` ya recibe el parámetro `OBSERVACIONES_DF` (mapeado a
`SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL`) y `Get_Ser_Calle_Ser_Sep` ya lo devuelve con el mismo
alias. Falta únicamente el control visual y el cableado de JS para aprovechar ese circuito existente.

## What Changes

- Nuevo panel "Observaciones" al final del formulario `100384967-funeraria_des_fin`, con un control
  de texto libre tipo blob/textarea. Va después del último panel de datos existente, pero **antes**
  de los botones fijos de acción (guardar, etc.) — no debajo de ellos.
- En `eventos/100384967-FORM_SCRIPTS.js`, función `guardarF(URL)`: reemplazar la línea comentada
  `//OBSERVACIONES_DF: $("#txtObs").val(),` (línea 248) por el envío del valor real del nuevo control
  como parámetro `OBSERVACIONES_DF`.
- En `eventos/100384967-FORM_SCRIPTS.js`, función `cargarDatos()` (callback de éxito de
  `Get_Ser_Calle_Ser_Sep`, líneas 19-202): pintar en el nuevo control el valor ya guardado que llega
  como `resultados[0].OBSERVACIONES_DF`.

## Capabilities

### New Capabilities
- `funeraria_des_fin/observaciones-destino-final`: alta, guardado y carga de observaciones libres del
  destino final de un servicio de sepelio.

### Modified Capabilities
(ninguna — no se modifica el comportamiento de ninguna capability existente, solo se completa un
circuito de datos ya definido)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/100384967-funeraria_des_fin/` (proceso
  `abm/funeraria_des_fin`).
- **Tools MCP para el cambio estructural**: `crear_control` (nuevo panel + control blob/textarea,
  ubicado después del último panel de datos y antes de los botones fijos de acción), seguido de
  `compilar_y_previsualizar` para regenerar `form.json`/`form.html`.
- **JS de evento a editar directamente** (evento ya existente, no se crea uno nuevo):
  `eventos/100384967-FORM_SCRIPTS.js`, funciones `guardarF(URL)` y `cargarDatos()`.
- **Cambios de BD**: sin cambios de esquema — la columna `SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL`
  y el parámetro `OBSERVACIONES_DF` en ambos webservices ya existen y fueron verificados contra el
  código real (`dependencias/webservices/Insertar_Dest_Final.md` y
  `dependencias/webservices/Get_Ser_Calle_Ser_Sep.md`).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — `Insertar_Dest_Final` y
  `Get_Ser_Calle_Ser_Sep` ya están linkeados al formulario.
