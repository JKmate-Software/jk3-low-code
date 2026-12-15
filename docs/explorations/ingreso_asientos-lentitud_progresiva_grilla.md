# Lentitud progresiva al cargar filas en Ingreso de Asientos

## Contexto

No hay ticket de soporte asociado — la exploración partió de una descripción directa del
problema: en el formulario **ingreso_asientos**, cada alta de un nuevo registro en la grilla de
detalle tarda progresivamente más. La primera fila tarda segundos; al llegar a la fila 10 ya tarda
minutos.

## Formulario afectado

`1002011628-ingreso_asientos`, grilla de detalle `GRILLA_DET_ASIENTOS` (código de proceso de
sistema `100202295`).

## Diagnóstico

Causa raíz confirmada en el código cliente del formulario:

El evento `ONPINTARCELDA` de la grilla
(`eventos/1002011628-100202295-GRILLA_DET_ASIENTOS_ONPINTARCELDA.js`) se ejecuta por cada celda
pintada, en cada repintado completo de la grilla — no solo el de la fila recién agregada. Para las
columnas `CUENTA`, `PROVEEDOR`, `EMPLEADO` y `CLIENTE`, ese evento llama a
`getDescripcionCodCuenta/Proveedor/Empleado/Cliente` (`eventos/1002011628-FORM_SCRIPTS.js:135-215`),
y esas cuatro funciones ejecutan `WebserviceJKMT.Ejecutar(..., false)` — el último parámetro en
`false` las hace **síncronas y bloqueantes**.

Al agregar la fila N se repintan las N filas ya existentes, por lo que esa sola operación dispara
hasta N llamadas de red síncronas. El tiempo de alta crece con la cantidad de filas ya cargadas
(degradación acumulativa, aproximadamente cuadrática a medida que crece la grilla) — coincide
exacto con lo reportado.

**Punto clave: las llamadas son redundantes, no hace falta agregar ningún cache.** La descripción
de cada fila ya queda guardada en la propia fila en dos lugares distintos del código existente:

- `completarGrillaDetAsientos()` (`eventos/1002011628-FORM_SCRIPTS.js:64-133`, se corre una sola
  vez al cargar un asiento existente) ya resuelve y guarda `data[i].CUENTA/PROVEEDOR/EMPLEADO/CLIENTE`
  por fila.
- Cada evento `CLICKBUSCAR` de esas columnas (ej.
  `eventos/1002011628-100202295-2-CONTROL_GRID_100202295_2_CLICKBUSCAR.js` para CUENTA) ya guarda
  `COD_CUENTA` y `CUENTA` (la descripción) juntos, en el mismo callback, al momento en que el
  usuario elige el valor vía browser.

Es decir: `data[fila].CUENTA/PROVEEDOR/EMPLEADO/CLIENTE` está siempre disponible en la fila por
todos los caminos existentes por los que esa fila llega a tener un `COD_*` cargado. `ONPINTARCELDA`
lo ignora y vuelve a pegarle al webservice en cada repintado en vez de leer el valor que ya tiene
la fila.

## Solución propuesta

Modificar `ONPINTARCELDA` para que, en las 4 ramas (`CUENTA`, `PROVEEDOR`, `EMPLEADO`, `CLIENTE`),
devuelva directamente `data[fila].<CAMPO>` en vez de volver a llamar a `getDescripcionCod*(...)`.
No es agregar una capa de cache nueva: es eliminar una recomputación redundante de un valor que el
flujo de datos ya deja guardado en la fila en los dos puntos de origen (carga inicial y selección
por browser).

## Fuera de alcance

- No tocar las funciones `getDescripcionCodCuenta/Proveedor/Empleado/Cliente` en sí — siguen
  usándose sin cambios en `completarGrillaDetAsientos` para la carga inicial de un asiento
  existente.
- No se decidió si además conviene pasar esas llamadas a asíncronas — quedó fuera de esta
  exploración porque el fix propuesto ya resuelve el síntoma reportado sin tocar eso.

## Criterio de aceptación

Al agregar filas sucesivas a `GRILLA_DET_ASIENTOS` con datos de CUENTA/PROVEEDOR/EMPLEADO/CLIENTE
cargados, el tiempo de alta de cada fila nueva se mantiene estable y no crece con la cantidad de
filas ya cargadas.

## Próximos pasos

- Crear tarea de desarrollo (`crear-tarea-dev`) para el desarrollador asignado. Se intentó cargar
  para `COD_DESARROLLADOR 1117419` pero el MCP `tickets-jkmate-mcp` devolvió error 502 (bad
  gateway) de forma persistente al listar desarrolladores — queda pendiente reintentar.
- Si se prefiere, formalizar como change de OpenSpec (`proposal.md`/`design.md`/`tasks.md`) antes
  de implementar.
