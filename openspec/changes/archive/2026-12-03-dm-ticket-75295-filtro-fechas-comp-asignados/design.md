## Context

- `PROC_LIST_COMPROBANTES_ASIG_JK3` existe solo en las bases de Tepic (tepic-prod y tepic-test, misma versión: 10431 caracteres, hash `160621872482879520`). En DESARROLLO existen el webservice (cod 170182, mismo SSQL), el formulario `100841184` y todas las tablas y columnas que usa el SP (verificado), pero no el SP.
- El formulario en DESARROLLO es igual al de tepic-prod: los mismos controles y los mismos 6 eventos, del mismo largo.
- Motivo y evidencia: ver proposal.md (Why).

## Goals / Non-Goals

**Goals:**
- Que el SP corregido viva en DESARROLLO y llegue a Tepic por el circuito normal de migraciones.
- Una corrección mínima y verificable: solo la precedencia de la condición de `P_NRO_COMPROBANTE`.

**Non-Goals:**
- Reescribir el SP (pasar los `COALESCE` a `(:P IS NULL OR ...)`, dividirlo en privados `PRV_*`, ampliar `MENSAJE_ERROR` a 500).
- Tocar `FORM_SCRIPTS` (incluida `generateAsExcel`) u otros eventos que no sean `BTNEXPORTAR_CLICK`.

## Decisions

1. **Partir del texto exacto de tepic-prod y cambiar solo los paréntesis.** En los 5 bloques, `AND :P_NRO_COMPROBANTE IS NULL OR X.NRO_COMPROBANTE = :P_NRO_COMPROBANTE` pasa a `AND (:P_NRO_COMPROBANTE IS NULL OR X.NRO_COMPROBANTE = :P_NRO_COMPROBANTE)`. Se agrega el encabezado de comentario de la casa dentro del cuerpo. Alternativa descartada: reescribir el `WHERE` completo. Cambia más cosas de las que pide el ticket y vuelve más difícil comparar contra la versión de producción.
2. **`CREATE OR ALTER` con la firma tomada de `RDB$PROCEDURE_PARAMETERS` de tepic-prod.** Mismos tipos y largos (por ejemplo `TOTAL_OPERACION DECIMAL(18,3)`, `DETALLE_OPERACION VARCHAR(500)`). En DESARROLLO crea el objeto; en Tepic, al migrar, reemplaza el cuerpo sin cambiar la firma, así que el webservice no se rompe.
3. **Sin script de rollback en DESARROLLO.** El objeto no existe ahí: el inverso es `DROP PROCEDURE PROC_LIST_COMPROBANTES_ASIG_JK3;`, anotado en el encabezado del script. La versión anterior de producción queda documentada en este change (hash y largo) y se puede volver a extraer de tepic-prod si hiciera falta.
4. **Linkear el webservice con `linkear_webservice_formulario`.** Hoy `btnExportar` lo usa sin que esté declarado en `dependencias.json`. Sin el link, el formulario podría viajar a otra base sin su webservice.
5. **Llamada asincrónica en `BTNEXPORTAR_CLICK`.** Con `WebserviceJKMT.Ejecutar(..., false)` la llamada es sincrónica y el navegador queda bloqueado hasta la respuesta: un spinner mostrado antes de la llamada no llega a dibujarse. Por eso se saca el quinto parámetro (asincrónica por defecto) y el `spinner` se muestra antes y se oculta en los dos callbacks. Alternativa descartada: mantenerla sincrónica y mostrar el spinner con un `setTimeout` antes de llamar. Funciona, pero la pantalla igual queda congelada durante la consulta.
6. **Spinner con el control "Pantalla de cargando" (`COD_TIPO_CONTROL` 38), ID `spinner`, en la raíz del formulario.** Es el control que ya existe en `TIPOS_CONTROLES` para esto: un overlay `position: fixed` que se maneja con `$("#spinner").show()`/`.hide()`. Como es fijo, su ubicación en el árbol no afecta el layout.
7. **Filtrar `RESULTADO` y `MENSAJE_ERROR` en el evento, no en `generateAsExcel`.** Se arma una copia de las filas sin esas dos propiedades y se pasa a `generateAsExcel`. Así no se toca la función de `FORM_SCRIPTS`.
8. **Validaciones con `moment(valor, "DD/MM/YYYY", true)`.** El modo estricto rechaza fechas como 32/10/2026, que el modo normal acomoda o deja como "Invalid date" y terminan en un error de conversión del SP. Las fechas vacías no se validan (el SP ya usa 1900/3000 por defecto). Los mensajes van con `BSAlert`, como el resto del formulario.

## Risks / Trade-offs

- [Al migrar a Tepic se pisa una versión que alguien pudo haber tocado en producción después de esta extracción] → Antes de subir la migración, comparar largo y hash de `RDB$PROCEDURE_SOURCE` en tepic-prod contra los valores de Context.
- [DESARROLLO tiene pocos o ningún dato de `HIST_ASIG_COMP_NO_EMITIDOS`, así que la prueba funcional ahí puede no ser representativa] → Verificar además con un `SELECT` de solo lectura sobre una copia de Tepic (tepic-local o tepic-test) que ejecute el texto corregido. Nunca se aplica DDL en bases de cliente desde el agente.
- [Caracteres fuera de ISO8859_1 en el script hacen fallar `DDL_AUDITAR_DB`] → El script se escribe solo con ASCII.
- [Al ser asincrónica, un doble clic en `btnExportar` dispara dos exportaciones] → `btnExportar` se deshabilita al empezar y se habilita en los dos callbacks.
- [Al editar el `.js` de `BTNEXPORTAR_CLICK` se pierde código sin que la compilación lo avise] → Se escribe el evento completo y se relee en frío contra el original antes de compilar.
- [El formulario ya fue enviado: para modificarlo hay que retomarlo, y la solicitud puede quedar pendiente de aprobación] → Las tasks de formulario quedan bloqueadas hasta que esté montado de nuevo.

## Migration Plan

1. Aplicar el script en DESARROLLO (`jkmate-apply`, con confirmación).
2. Linkear el webservice y compilar el formulario.
3. Al archivar, adoptar la fila de auditoría y subir la migración a ClienteFlutterMigraciones (`jkmate-archive`), para aplicarla en tepic-test y después en tepic-prod desde la GUI.
4. Rollback en Tepic: volver a aplicar el cuerpo anterior (extraíble de tepic-test mientras no se migre ahí).

## Open Questions

- En "Pendientes de asignar", ¿el filtro del combo receptor debería usar `P_COD_RECEPTOR` en lugar de `P_COD_RECEPTOR_ASIGNADOR`? No cambia esta corrección; queda para confirmar con la cliente.
