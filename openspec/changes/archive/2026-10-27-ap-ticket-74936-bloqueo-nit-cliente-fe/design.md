# Design

## Context

Ver proposal.md (Why). Estado actual relevante:

- `CLIENTES.NRO_DOCUMENTO` y `CLIENTES.CUIT` son `VARCHAR(30)`; el NIT colombiano aparece en ambos. `CLIENTES.NOMBRE` lo arma `TR_CLIENTES_NOMBRES` a partir de `APELLIDO_SOLO`, `APELLIDO_MATERNO_SOLO`, `NOMBRE_SOLO` y `NOMBRE_SOLO_DOS`.
- La FE de Colombia queda registrada en `COMPROBANTES_FE_GEN_COL` (unas 512 mil filas en Plenitud; índice `FK_COMP_GEN_COMPROBANTES` por `COD_TALONARIO` + `NRO_COMPROBANTE`). `COMPROBANTES_FE_ACEPTADOS` y `NRO_CAE` están vacíos en Plenitud y no sirven como criterio.
- `TR_CLIENTES_AU_DOCUMENTO` (AFTER UPDATE) existe solo en Plenitud y propaga el documento a `DET_ASIENTOS`. No existe en DESARROLLO.
- Eventos `onBeforeUpdateRecord` actuales: Clientes (1111111486) tiene `FORM_ONBEFOREUPDATERECORD` (versión 53, unos 3,4 KB). Clientes Resumido (1000110360) tiene uno corto: `validarCampos(1)` y después `grabarNuevoDomicilio()`/`grabarDomicilioExistente()`. Clientes Actualizar (1121910284) solo tiene `FORM_ONAFTERUPDATERECORD`.
- Los eventos `onBefore*` devuelven `true`/`false` en forma sincrónica. `BSConfirm(mensaje, callbackAceptar)` es asincrónico. `WebserviceJKMT.Ejecutar(..., false)` (último parámetro `asincrono = false`) ya se usa en estos formularios para llamadas sincrónicas.

## Goals / Non-Goals

**Goals:**
- Un único criterio "tiene FE emitida", reutilizable por el trigger y por los formularios, incluido Clientes CRM (otra tarea).
- El bloqueo del NIT no se puede saltear desde ningún camino de escritura.
- La alerta del nombre no consulta la base si el nombre no cambió.

**Non-Goals:**
- Guardar en `COMPROBANTES` una copia del NIT y del nombre al facturar.
- Tocar `TR_CLIENTES_AU_DOCUMENTO` o la propagación a `DET_ASIENTOS`.

## Decisions

**D1. Bloqueo del NIT en un trigger BEFORE UPDATE, no en los formularios.** El NIT se escribe desde 5 formularios y otros procesos. Un trigger cubre todos los caminos y corre antes que cualquier AFTER UPDATE (incluido `TR_CLIENTES_AU_DOCUMENTO`), así que el recálculo de asientos nunca llega a ejecutarse. Alternativa descartada: validar en cada `onBeforeUpdateRecord`. Queda incompleto y duplicado.

**D2. Criterio en `PRV_GET_CLIENTE_TIENE_FE` + fachada pública `PROC_VAL_CLIENTE_TIENE_FE`.** Siguiendo `firebird-conventions`: el trigger llama a un privado (sin contrato, executable) y el webservice expone un público con `RESULTADO`/`MENSAJE_ERROR`. Así el `EXISTS` vive en un solo lugar. Alternativa descartada: repetir el `EXISTS` en el trigger, porque dos copias del criterio terminan divergiendo.

**D3. Excepción con nombre `EX_CLIENTE_NIT_CON_FE`.** Usa `CREATE OR ALTER EXCEPTION` (idempotente) con el mensaje que ve el usuario. Sigue el prefijo `EX_` de la base y deja el mensaje en un único lugar. El framework ABM muestra el error de la grabación con `BSAlert(mensaje, 'error')`.

**D4. Comparación normalizada del NIT.** `NULLIF(TRIM(x), '') IS DISTINCT FROM NULLIF(TRIM(y), '')`. Evita bloqueos falsos cuando el formulario manda `''` y la base tiene `NULL` (hay clientes con `CUIT` nulo) o cuando difieren solo en espacios (hay `CUIT` con espacios al final). La consulta de FE solo corre si el NIT cambió de verdad.

**D5. Valores originales del nombre capturados al cargar el registro.** En `FORM_SCRIPTS` se declara un objeto de módulo `nombreOriginal`. Al final de `FORM_ONLOADRECORD` se completa leyendo con jQuery los 4 controles (`#APELLIDO_SOLO`, `#APELLIDO_MATERNO_SOLO`, `#NOMBRE_SOLO`, `#NOMBRE_SOLO_DOS`, o los IDs reales de cada formulario). En `onBeforeUpdateRecord` se compara contra los valores actuales con `trim`. Se leen los controles y no `row`, porque `row` llega con casing inconsistente (`row.coD_TIPO_MASCOTA`). Si un formulario no tiene alguno de los 4 controles, ese componente se omite.

**D6. Confirmación asincrónica con re-disparo.** Como `onBeforeUpdateRecord` debe devolver un booleano y `BSConfirm` es asincrónico:
0. Si `!existePrecompilador("PRJ_PLENITUD")`, sigue el flujo actual sin comparar ni consultar nada (D8).
1. Si el nombre no cambió o `confirmoCambioNombre === true`, se resetea la bandera y sigue el flujo actual.
2. Si cambió, se llama a `PROC_VAL_CLIENTE_TIENE_FE` en forma sincrónica (`asincrono = false`). Si falla o `RESULTADO = 0`, `BSAlert` y `return false`. Si `TIENE_FE = 0`, sigue el flujo actual.
3. Si `TIENE_FE = 1`: `BSConfirm(...)` y `return false`. En el callback de aceptar, `confirmoCambioNombre = true` y se re-dispara la grabación con el mismo mecanismo que usa el botón Guardar del ABM (verificar en `form.html` cuál es: `ABMForm.guardar()` o el click del botón). Si cancela, no se hace nada y el formulario queda en edición.

Hallazgo de implementación (task 3.1, verificado en el navegador): el botón Guardar de la barra ABM es un `<li id="boton-barra-guardar">` con un `<a onclick="guardar();">` adentro. La función global `guardar()` del layout del runtime (fuera de la proyección del VFS) hace `if (typeof FORM_ONBEFOREUPDATERECORD == 'undefined' || FORM_ONBEFOREUPDATERECORD()) return ABMForm.guardar();`. `ABMForm.guardar()` (`api/cABMForm.js`) no invoca el `onBefore`. Por eso el re-disparo es `guardar()` y no `ABMForm.guardar()`: así repite el mismo camino que el clic del usuario (incluidos `validarCampos` y la grabación del domicilio). `$("#boton-barra-guardar").click()` no sirve, porque el clic sobre el `<li>` no llega al `onclick` del `<a>` hijo. Además, el JS de los eventos no se incrusta en `form.html`, así que la verificación posterior a compilar se hace con `eventos/eventos.json` (`COD_MODIFICACION`) y en el navegador.

La verificación va **antes** del código actual del evento. En Clientes Resumido, `grabarNuevoDomicilio()`/`grabarDomicilioExistente()` graban el domicilio dentro del `onBefore`. Si la confirmación fuera después, al cancelar ya habría escrito el domicilio. La lógica va en una función `confirmarCambioNombreConFE()` en `FORM_SCRIPTS`; el evento solo la llama (convención JK3).

**D7. Webservice con el mismo nombre que el SP.** `PROC_VAL_CLIENTE_TIENE_FE`, creado con `crear_webservice_desde_procedure` (idempotente). Antes de invocarlo hay que verificar en `PARAMS_METODOS_WEBSERV` el nombre real del parámetro registrado (`P_COD_CLIENTE`).

**D8. Bloqueo y alerta solo con el precompilador `PRJ_PLENITUD`.** El problema con la DIAN es de Plenitud. El trigger evalúa en este orden: (1) la comparación normalizada del NIT (D4), que es en memoria; (2) `SELECT EXISTE FROM PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')`, mismo patrón que ya se usa en la base (ver `db-scripts/generacion_servicios_sociales/aplicados/20260922-categoria-mensaje-renovacion-plenitud.sql`); (3) `PRV_GET_CLIENTE_TIENE_FE`. En los formularios, `confirmarCambioNombreConFE()` empieza por `existePrecompilador("PRJ_PLENITUD")` (`apiJKMT.js`, lee `_PRECOMPILADORES`) y, si no está, devuelve `true` sin comparar ni consultar. `PRV_GET_CLIENTE_TIENE_FE` y `PROC_VAL_CLIENTE_TIENE_FE` quedan sin condición: son el criterio y lo reutiliza Clientes CRM. Alternativa descartada: crear el trigger y los eventos solo en Plenitud. Un mismo script y un mismo formulario para todas las bases son más fáciles de mantener.

## Risks / Trade-offs

- [En bases con `PRJ_PLENITUD`, los procesos masivos que reescriben el NIT de clientes con FE van a fallar a partir de ahora] -> Es el comportamiento buscado. Si aparece un proceso legítimo (p. ej. `unir_clientes_repetidos`), se trata aparte. Rollback inmediato: `DROP TRIGGER TR_CLIENTES_BU_NIT_FE`.
- [Costo del trigger en cada UPDATE de CLIENTES] -> La comparación del NIT es en memoria. La consulta del precompilador y el `EXISTS` corren solo si cambió el NIT; el `EXISTS`, además, solo con `PRJ_PLENITUD`, y usa índices en `COMPROBANTES.COD_CLIENTE` y `FK_COMP_GEN_COMPROBANTES`.
- [Cambio de NIT y nombre a la vez: el usuario acepta la confirmación y después el trigger rechaza] -> Aceptado (lo pide el spec). En Clientes Resumido el domicilio ya se grabó en el `onBefore` antes del rechazo. Es comportamiento previo, no lo introduce este change.
- [Re-disparo de la grabación con un mecanismo distinto al del botón] -> La task obliga a verificar el mecanismo real en `form.html` de cada formulario antes de usarlo.
- [Clientes y Clientes Actualizar no están montados en esta instancia] -> Hay que tomarlos con `tomar_formulario_inspeccion` antes de tocarlos. Al editar el `FORM_ONBEFOREUPDATERECORD` de Clientes (3,4 KB), escribirlo completo y releerlo en frío.

## Migration Plan

1. Aplicar `db-scripts/clientes/pendientes/01-prv_get_cliente_tiene_fe.sql` y después `02-tr_clientes_bu_nit_fe.sql` (con confirmación explícita, flujo de `jkmate-apply`).
2. Crear el webservice y los eventos; compilar cada formulario.
3. Para llevarlo a otras bases, alcanza con los mismos dos scripts, en el mismo orden. Se aplican igual en todas, y el bloqueo y la alerta solo actúan donde está `PRJ_PLENITUD` (D8).
4. Rollback de base: `DROP TRIGGER TR_CLIENTES_BU_NIT_FE; DROP EXCEPTION EX_CLIENTE_NIT_CON_FE;` (los SP pueden quedar, porque no tienen efecto). Rollback de formularios: volver a la versión anterior del evento (`COD_MODIFICACION` previo).
