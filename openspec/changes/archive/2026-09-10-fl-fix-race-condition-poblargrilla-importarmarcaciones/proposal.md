**Tarea JKmate:** #5965 -- Corregir race condition en PoblarGrilla - grilla horarios importados (ImportarMarcaciones)

## Why

En el formulario `ImportarMarcaciones` (módulo `MOD_PERSON`), la función `PoblarGrilla` no evita
invocaciones concurrentes: si se dispara más de una vez antes de que la llamada anterior al
webservice `WS_PROC_GET_HORARIOS_IMP` complete, varios callbacks de éxito terminan reconstruyendo
la grilla `GRILLA_IMP` en paralelo. Esto rompe la instancia de DataTables subyacente con
`Uncaught TypeError: Cannot read properties of null (reading 'parentNode')`, dejando la grilla en
un estado roto para el usuario. Se confirmó reproduciendo manualmente: tres llamadas seguidas a
`PoblarGrilla` sin esperar respuesta reproducen el error de forma consistente; una sola llamada
nunca falla.

Con el formulario ya montado en esta instancia se identificó el disparador real y concreto: la
función `Procesar()` (rama sin `PRJ_ODONTOS`, en `eventos/1112514008-FORM_SCRIPTS.js`) llama a
`PoblarGrilla` hasta tres veces seguidas de forma síncrona -- una vez por cada bloque
`if(resultados)`, `if(resultados2)`, `if(resultados3)` que resulte exitoso -- durante una
importación normal. No es un escenario hipotético de doble clic del usuario: es el path de código
que reproduce exactamente las "tres llamadas seguidas" mencionadas arriba en el uso real del
formulario.

## What Changes

- `PoblarGrilla` incorpora un guard de "carga en curso" con coalescing: mientras haya una
  invocación pendiente del webservice `WS_PROC_GET_HORARIOS_IMP`, cualquier invocación adicional no
  dispara una nueva llamada en paralelo, pero queda marcada como "recarga pendiente" (con sus
  propios parámetros). Al completarse la invocación en curso (éxito o error), si quedó una recarga
  pendiente marcada, se dispara automáticamente una única recarga adicional con los últimos
  parámetros recibidos -- así no se pierde ningún refresco necesario (por ejemplo, uno disparado
  justo después de grabar información) ni se ejecutan dos cargas de la grilla en paralelo.
- El spinner (`$("#spinner")`) deja de ocultarse inmediatamente después de invocar
  `WebserviceJKMT.Ejecutar` (llamada asíncrona) y pasa a ocultarse recién dentro de los callbacks de
  éxito y de error, para reflejar correctamente que la carga sigue en curso.

## Capabilities

### New Capabilities
- `importar_marcaciones/carga-horarios-importados`: comportamiento de carga de la grilla de
  horarios importados (`GRILLA_IMP`) ante invocaciones repetidas/concurrentes de `PoblarGrilla`,
  garantizando que no se rompa la grilla ni se disparen cargas superpuestas.

### Modified Capabilities
(ninguna -- no existe spec previo documentado para este formulario)

## Impact

- **Código/formulario afectado:** `ImportarMarcaciones` (módulo `MOD_PERSON`, `COD_PROCESO_SISTEMA`
  1112514008), función JS `PoblarGrilla` en `eventos/1112514008-FORM_SCRIPTS.js` (líneas ~48-79),
  grilla `GRILLA_IMP`, webservice `WS_PROC_GET_HORARIOS_IMP`. La carpeta del formulario ya está
  montada en esta instancia.
- **Tools MCP para el cambio estructural:** ninguna -- el fix es una edición del `.js` de un evento
  ya existente (`PoblarGrilla`), no requiere `crear_control`/`modificar_control` ni tools de
  estructura. Aplica el protocolo de compilación (`compilar_y_previsualizar`) solo si el evento
  requiere recompilar el formulario.
- **Cambios de BD:** sin cambios de esquema -- no hay DDL ni INSERT involucrados.
- **Dependencias nuevas:** ninguna -- no se agrega ningún webservice/browser/reporte nuevo al
  formulario.
