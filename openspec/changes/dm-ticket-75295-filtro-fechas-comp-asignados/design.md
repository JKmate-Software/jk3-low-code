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
- Cambiar el JS del formulario.

## Decisions

1. **Partir del texto exacto de tepic-prod y cambiar solo los paréntesis.** En los 5 bloques, `AND :P_NRO_COMPROBANTE IS NULL OR X.NRO_COMPROBANTE = :P_NRO_COMPROBANTE` pasa a `AND (:P_NRO_COMPROBANTE IS NULL OR X.NRO_COMPROBANTE = :P_NRO_COMPROBANTE)`. Se agrega el encabezado de comentario de la casa dentro del cuerpo. Alternativa descartada: reescribir el `WHERE` completo. Cambia más cosas de las que pide el ticket y vuelve más difícil comparar contra la versión de producción.
2. **`CREATE OR ALTER` con la firma tomada de `RDB$PROCEDURE_PARAMETERS` de tepic-prod.** Mismos tipos y largos (por ejemplo `TOTAL_OPERACION DECIMAL(18,3)`, `DETALLE_OPERACION VARCHAR(500)`). En DESARROLLO crea el objeto; en Tepic, al migrar, reemplaza el cuerpo sin cambiar la firma, así que el webservice no se rompe.
3. **Sin script de rollback en DESARROLLO.** El objeto no existe ahí: el inverso es `DROP PROCEDURE PROC_LIST_COMPROBANTES_ASIG_JK3;`, anotado en el encabezado del script. La versión anterior de producción queda documentada en este change (hash y largo) y se puede volver a extraer de tepic-prod si hiciera falta.
4. **Linkear el webservice con `linkear_webservice_formulario`.** Hoy `btnExportar` lo usa sin que esté declarado en `dependencias.json`. Sin el link, el formulario podría viajar a otra base sin su webservice.

## Risks / Trade-offs

- [Al migrar a Tepic se pisa una versión que alguien pudo haber tocado en producción después de esta extracción] → Antes de subir la migración, comparar largo y hash de `RDB$PROCEDURE_SOURCE` en tepic-prod contra los valores de Context.
- [DESARROLLO tiene pocos o ningún dato de `HIST_ASIG_COMP_NO_EMITIDOS`, así que la prueba funcional ahí puede no ser representativa] → Verificar además con un `SELECT` de solo lectura sobre una copia de Tepic (tepic-local o tepic-test) que ejecute el texto corregido. Nunca se aplica DDL en bases de cliente desde el agente.
- [Caracteres fuera de ISO8859_1 en el script hacen fallar `DDL_AUDITAR_DB`] → El script se escribe solo con ASCII.

## Migration Plan

1. Aplicar el script en DESARROLLO (`jkmate-apply`, con confirmación).
2. Linkear el webservice y compilar el formulario.
3. Al archivar, adoptar la fila de auditoría y subir la migración a ClienteFlutterMigraciones (`jkmate-archive`), para aplicarla en tepic-test y después en tepic-prod desde la GUI.
4. Rollback en Tepic: volver a aplicar el cuerpo anterior (extraíble de tepic-test mientras no se migre ahí).

## Open Questions

- En "Pendientes de asignar", ¿el filtro del combo receptor debería usar `P_COD_RECEPTOR` en lugar de `P_COD_RECEPTOR_ASIGNADOR`? No cambia esta corrección; queda para confirmar con la cliente.
