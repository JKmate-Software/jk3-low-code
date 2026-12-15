## Context

Ver `proposal.md` — Why para la motivación. Lo que importa para el diseño es el estado actual de tres piezas:

**El procedure.** `PROC_GET_ASIENTO_PROX_CODIGO` no recibe parámetros y su cuerpo completo es:

```sql
BEGIN
  SELECT MAX(CODIGO) FROM ASIENTOS_MODELOS
  INTO :ULTIMO;
  ULTIMO=COALESCE(:ULTIMO, 0);
  PROXIMO=:ULTIMO+1;
  SUSPEND;
END
```

Lo expone el webservice `getProximoCodigoAsiento` (`COD_METODO_WEBSERVICE` 1008452), de tipo `DATASET_SQL` con `SSQL = SELECT * FROM PROC_GET_ASIENTO_PROX_CODIGO`.

**El disparo.** `FORM_ONLOADRECORD` llama a `generarProxCodigo()` cuando `ABMForm.estado == "2"`. Pero `FORM_SCRIPTS` ejecuta `$("#empresa").val("")` y `$("#ejercicio").val("")` en su cuerpo, de modo que en ese instante no hay ejercicio ni empresa que pasarle al procedure. Esta es la restricción que ordena todo lo demás: el cálculo no puede quedarse en `onLoadRecord`.

**Los estilos.** El formulario tiene hoy **dos** htmlbox con bloques `<style>` que se pisan parcialmente:

| Control | Ubicación | Clases que define |
|---|---|---|
| `ejercicio_activo` (100202293) | dentro del encabezado, `col-md-6` | `#minus`, `#minus:hover`, `.col-eliminar`, `.col-cuentas` |
| `CONTROL_FORM_100203906` | al final del formulario, `col-md-12` | `.col-cuentas`, `.col-leyenda`, `.col-int` |

`.col-cuentas` está declarada en los dos, con el mismo `width: 300px`. El primero además cumple una segunda función: `FORM_ONLOAD` y `cargarEjercicio()` le escriben encima `"Ejercicio Activo: " + denominación`.

## Goals / Non-Goals

**Goals:**

- Que el cálculo del próximo código ocurra siempre con un par ejercicio/empresa conocido, nunca con contexto vacío.
- Dejar un solo lugar donde vivan los estilos del formulario, en vez de dos bloques `<style>` que se pisan.
- Que el `ALTER PROCEDURE` sea reversible con el cuerpo exacto que tenía antes.

**Non-Goals:**

- Rediseñar el formulario más allá del encabezado. La grilla `GRILLA_DET_ASIENTOS`, los totales y el pie quedan intactos.
- Renombrar el webservice `getProximoCodigoAsiento` para alinearlo con la convención de nombrar el webservice igual que el procedure que expone (`jk3-javascript-conventions`). Renombrarlo rompería la única llamada que lo usa sin ganar nada funcional; queda anotado como deuda.

## Decisions

### El recálculo se dispara desde los combos, no desde `onLoadRecord`

`generarProxCodigo()` deja de invocarse en `FORM_ONLOADRECORD` y pasa a invocarse desde eventos `CHANGE` sobre `ejercicio` (100202290) y `empresa` (100202289), que hoy no existen. La función lee ambos controles, y solo llama al webservice cuando los dos tienen valor; si alguno está vacío, limpia `codigo_asiento` y corta.

*Alternativa descartada:* dejar el cálculo en `onLoadRecord` y que el procedure resuelva por su cuenta el ejercicio activo (`DATOS_EJERCICIOS.ACTIVO = 1`, vía `PROC_GET_EJERCICIO_ACTIVO`). Se descartó por dos motivos. Primero, el combo `ejercicio` ofrece todos los ejercicios no cerrados, así que el usuario puede elegir uno que no sea el activo y el código sugerido quedaría mintiendo. Segundo, `PROC_GET_EJERCICIO_ACTIVO` filtra solo por `ACTIVO = 1` sin empresa: hoy devuelve una sola fila (ejercicio 30, empresa 5), pero hay ejercicios abiertos de las empresas 6 y 1000000001, y el día que alguien marque uno de ellos como activo el procedure devuelve dos filas y el resultado pasa a ser arbitrario.

### El procedure conserva su contrato de salida y no adopta `RESULTADO`/`MENSAJE_ERROR`

`PROC_GET_ASIENTO_PROX_CODIGO` suma los parámetros de entrada `P_COD_DATO_EJERCICIO` y `P_COD_EMPRESA` (prefijo `P_` según `firebird-conventions`) y mantiene sus dos campos de salida actuales, `ULTIMO` y `PROXIMO`.

`firebird-conventions` pide el contrato `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)` para los procedures que la app externa invoca directamente, y este lo es. Aun así no se le agrega: sumar dos campos de salida a un procedure ya consumido obliga a tocar el consumidor sin que haya ningún error de negocio que comunicar — la ausencia de asientos para el par elegido no es un error, es el caso "arranca en 1". Queda anotado como deuda, a saldar si alguna vez el procedure necesita rechazar una entrada.

El caso "sin asientos" se resuelve con el `COALESCE` que el cuerpo ya tiene: `MAX(CODIGO)` sobre cero filas devuelve `NULL`, `COALESCE(..., 0)` lo vuelve 0 y `PROXIMO` queda en 1.

### Los estilos se consolidan en `CONTROL_FORM_100203906`

Antes de eliminar `ejercicio_activo` (100202293), sus reglas `#minus`, `#minus:hover` y `.col-eliminar` se mueven al `<style>` de `CONTROL_FORM_100203906`. `.col-cuentas` no hace falta moverla: ya está declarada ahí con el mismo `width: 300px`, así que el traslado además elimina una duplicación que hoy existe.

*Alternativa descartada:* inyectar el CSS desde `FORM_SCRIPTS` con `$("head").append(...)`. Funciona, pero esconde los estilos en el JS y deja al formulario sin un lugar declarativo donde verlos; el htmlbox que ya cumple ese rol es el destino natural.

### El cartel "Ejercicio Activo" desaparece junto con el htmlbox

Al eliminarse `ejercicio_activo`, el texto `"Ejercicio Activo: " + denominación` deja de existir. No se reubica: con `Ejercicio` como primer control del encabezado, la denominación del ejercicio ya está a la vista en el propio combo. En consecuencia, `FORM_ONLOAD` queda sin contenido y `cargarEjercicio()` pierde su único efecto — el webservice `getEjercicioXCodigo` deja de tener consumidor en este formulario.

## Risks / Trade-offs

- **El `ALTER PROCEDURE` es destructivo: una vez ejecutado, el cuerpo viejo no se recupera** → el cuerpo actual se extrae a `db-scripts/ingreso_asientos/rollback/` con `isql -ch <charset> -x` **antes** de escribir el pendiente, no después. El cuerpo textual ya está transcripto en la sección Context de este documento como respaldo adicional.
- **Agregar parámetros de entrada al webservice y al procedure es un cambio de firma (riesgo ALTO)** → `JKMT_DONDE_SE_USA` confirma un único consumidor para cada uno, `abm/ingreso_asientos` (`FORM_SCRIPTS`), que se modifica dentro de este mismo change. Queda igual el riesgo residual de que `JKMT_DONDE_SE_USA` sea búsqueda de texto y solo vea la última versión de cada evento.
- **El nombre del parámetro registrado en el webservice puede no coincidir con el de la firma del procedure** (`jk3-javascript-conventions` documenta un caso real de `P_COD_SCRIPT` vs `COD_SCRIPT`) → antes de escribir la llamada en JS, verificar el nombre real contra `PARAMS_METODOS_WEBSERV`, no asumir que es el mismo que en el procedure.
- **Eliminar el htmlbox sin mover antes su `<style>` deja la grilla sin formato** → el traslado de las reglas es un paso previo, verificado visualmente después de `compilar_y_previsualizar`.
- **La carrera de `MAX + 1` sigue existiendo** (fuera de alcance por decisión explícita) → dos altas simultáneas sobre el mismo par ejercicio/empresa chocan contra `UK_ASIENTOS` y la segunda falla con violación de constraint. Es un error visible y sin corrupción de datos, a diferencia del bug que este change corrige.
- **El código sugerido puede quedar desactualizado entre que se calcula y se guarda** → es el mismo comportamiento que hoy; corregirlo implicaría reservar el número, que es justamente el no-goal anterior.

## Migration Plan

1. Extraer el cuerpo actual de `PROC_GET_ASIENTO_PROX_CODIGO` a `db-scripts/ingreso_asientos/rollback/`.
2. Escribir el `ALTER PROCEDURE` en `db-scripts/ingreso_asientos/pendientes/` y esperar confirmación explícita del desarrollador antes de ejecutarlo. Ejecutado y confirmado, el script se mueve a `aplicados/` con prefijo `AAAAMMDD-`.
3. Actualizar el webservice (parámetros + `SSQL`), después el JS, después el layout.
4. `compilar_y_previsualizar` y verificar contra `form.json`/`form.html` con lectura fresca.

**Rollback:** ejecutar el script de `rollback/` para devolver el procedure a su cuerpo anterior, y revertir los parámetros del webservice. El reorden del layout es independiente del procedure y no necesita revertirse para que el formulario vuelva a funcionar como antes.
