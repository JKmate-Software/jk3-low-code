## Context

Ver proposal.md (Why). Estado actual:

- `selectTiposVencimientos` (SELECTDATASET 17, selección simple) usa `SELECT * FROM PROC_GET_TIPOS_VENCIMIENTOS`
  (clave `COD_TIPO_VENCIMIENTO`, descripción `DESCRIPCION`). Ese procedure lo usan también
  `abm/cat_cuotas_periodicas`, `abm/contratosserviciossociales`, `abm/generacion_detalle_bases`,
  `abm/generar_base_campanas` y `abm/generador_archivos_recaudacion`.
- `actualizarTablaTemporal()` (`FORM_SCRIPTS`) manda el valor del control como `COD_TIPO_VENCIMIENTO` (INTEGER) a
  `LLENAR_TABLA_TEMP_VAR_SS_JK3`, que lo aplica en sus cuatro ramas de carga (CSV, plan, fecha de aniversario,
  resto) con `COALESCE(CC.COD_TIPO_VENCIMIENTO,-1) = COALESCE(:COD_TIPO_VENCIMIENTO, CC.COD_TIPO_VENCIMIENTO,-1)`.
  Ese procedure solo lo usa este formulario.
- `btnActualizarConFiltros` exige, con `PRJ_PLENITUD`, un contrato o un tipo de vencimiento: el valor `-14` no es
  vacío y pasa la validación.
- `PROC_GRABAR_ACTPREMAS_SS` en plenitud-test renueva solo contratos de tipo 1 o 4 (`IN (1,4)`). En DESARROLLO está
  desactualizado (solo tipo 1). No se toca.
- `LLENAR_TABLA_TEMP_VAR_SS_JK3` es igual en plenitud-test y DESARROLLO (7431 caracteres, 2026-12-10). En plenitud-test
  `TIPOS_VENCIMIENTOS` tiene 1 "Vencimiento 1", 2, 3, 4 "Vencimiento 4", 5 "Vencimiento 0", 6 "Vencimiento 5". En
  DESARROLLO no hay tipo 4.

## Goals / Non-Goals

**Goals:**
- Una opción combinada sin cambiar el tipo del control ni la firma de ningún procedure.
- Ningún efecto fuera de este formulario ni fuera de Plenitud.

**Non-Goals:**
- Multiselección en el control.
- Configurar qué tipos entran en la opción combinada (queda fijo 1 y 4, igual que la grabación).
- Igualar `PROC_GRABAR_ACTPREMAS_SS` (ni sus dependencias) en DESARROLLO.
- Cambiar el JS del formulario.

## Decisions

**1. Valor especial `-14` en la misma clave.** El control sigue mandando un INTEGER y `LLENAR_TABLA_TEMP_VAR_SS_JK3`
conserva su firma. `-14` no choca con códigos reales (positivos) ni con `-1`, que el procedure usa como "sin filtro"
en otros parámetros (`NULLIF(..., -1)`). Alternativa descartada: clave de texto `"1;4"`, que obliga a cambiar el tipo
del parámetro y del webservice. Cada lugar que usa `-14` lleva un comentario: "-14 = valor que incluye los tipos de
vencimiento 1 y 4".

**2. Procedure nuevo para el dataset, no una fila más en `PROC_GET_TIPOS_VENCIMIENTOS`.** La opción falsa aparecería
en ABMs que graban el tipo del contrato. `PROC_GET_TIPOS_VENC_ACT_IMP` (27 caracteres) devuelve primero la opción
combinada, solo si existe `PRJ_PLENITUD` en `TABLA_PRECOMPILADORES`, y después los registros de `TIPOS_VENCIMIENTOS`
ordenados por descripción, con las mismas columnas de salida que `PROC_GET_TIPOS_VENCIMIENTOS` (`DESCRIPCION` y
`TIPO_CONTRATO_SS` con largos fijos `VARCHAR(50)` y `VARCHAR(35)`, que entran en las dos bases: la columna
`TIPO_CONTRATO_SS` mide 15 en DESARROLLO y 35 en Plenitud). Primero se usó `TYPE OF COLUMN`, pero al publicarlo en
plenitud-test el DDL se regeneró con los largos de DESARROLLO (`VARCHAR(15)`) y el procedure falló con
`string right truncation` en el tipo "Empresarial Individual"; el script 03 lo corrige. Sin `RESULTADO`/`MENSAJE_ERROR`:
es un dataset de un select, sin caso de error, igual que el procedure que reemplaza en este control; agregarlos solo
sumaría columnas que el control ignora.

**3. Filtro por variable, sin reescribir las cuatro condiciones.** Al inicio de `LLENAR_TABLA_TEMP_VAR_SS_JK3`: si
`COD_TIPO_VENCIMIENTO = -14`, `VENC_1_Y_4 = 1` y `COD_TIPO_VENCIMIENTO = NULL`. Las cuatro ramas conservan su
condición actual (con `NULL` no filtra) y suman `AND (:VENC_1_Y_4 = 0 OR CC.COD_TIPO_VENCIMIENTO IN (1, 4))`. Con
`LEFT JOIN` a `CONTRATOS_SS`, una configuración sin contrato tiene `CC.COD_TIPO_VENCIMIENTO` nulo y queda afuera,
como pidió el desarrollador. La rama `PDESDE_TEMP = 1` (recarga desde la temporal) no filtra por tipo hoy y no
cambia. No depende de `PRJ_PLENITUD`: solo Plenitud recibe `-14`.

**4. Scripts desde plenitud-test.** Decisión del desarrollador: el `CREATE OR ALTER` parte del fuente de plenitud-test
y se aplica también en DESARROLLO. Hoy son iguales, así que no arrastra diferencias. Los comentarios del SQL van sin
tildes (el fuente de plenitud-test ya muestra un comentario con caracteres mal convertidos).

**5. Sin cambios de JS.** El valor del select viaja tal cual. El comentario sobre `-14` va en los procedures; en el JS
no aparece el literal, así que no hay dónde ponerlo.

**6. Pruebas en plenitud-test.** DESARROLLO no tiene tipo 4 y su `PROC_GRABAR_ACTPREMAS_SS` es viejo. En DESARROLLO
solo se verifica que los objetos compilan, que el select muestra la opción y que la carga con un tipo puntual sigue
funcionando. El circuito completo lo prueba el desarrollador en plenitud-test después de publicar ahí scripts,
webservice y formulario; el agente puede calcular las cantidades esperadas con `SELECT` de solo lectura.

## Risks / Trade-offs

- [El select AJAX (`JKSelect`) podría reordenar las opciones y la combinada no quedar primera] → Verificarlo en el
  navegador; si reordena, revisar las propiedades del control antes de cambiar el procedure.
- [`modificar_control` borra los campos de dataset que no se le envían] → Enviar `DATASET`, `CAMPO_CLAVE_DATASET` y
  `CAMPO_DESC_DATASET` juntos y verificar en `form.json`.
- [Webservice nuevo sin linkear en Plenitud] → Al publicar: aplicar los scripts, crear y linkear
  `PROC_GET_TIPOS_VENC_ACT_IMP` en Plenitud y recién después subir el formulario; si no, el select queda vacío.
- [Configuraciones sin contrato quedan fuera de la opción combinada aunque la grabación las trate como tipo 1] →
  Decisión explícita, mismo criterio que elegir "Vencimiento 1" hoy.

## Migration Plan

1. Respaldar `LLENAR_TABLA_TEMP_VAR_SS_JK3` en `rollback/`.
2. DESARROLLO: aplicar los dos scripts, crear y linkear el webservice, cambiar el dataset del control y compilar.
3. plenitud-test (a mano por el desarrollador): los dos scripts, el webservice linkeado y el formulario; probar.
4. Producción de Plenitud: el mismo orden del paso 3.

Rollback: volver a crear `LLENAR_TABLA_TEMP_VAR_SS_JK3` desde `rollback/`, volver el `DATASET` de
`selectTiposVencimientos` a `PROC_GET_TIPOS_VENCIMIENTOS` y, si se quiere, borrar `PROC_GET_TIPOS_VENC_ACT_IMP` y
su webservice.
