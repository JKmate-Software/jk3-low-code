## Context

Ver `proposal.md` (Why). Estado relevado el 2026-11-19:

- La reactivación es del change archivado `2026-11-13-dm-ticket-75335-reactivacion-masiva-solicitudes`. Versiones
  vigentes en DESARROLLO: `PROC_IMP_CSV_SEMI_REACT_MASIVA` = `aplicados/20261113-06-...`, `PROC_SET_REACTIVACION_MASIVA`
  = `aplicados/20261113-13-...`. En `plenitud-test` ya están aplicadas (script `plenitud-test/plenitud-test-dm-ticket-75335.sql`);
  el largo del fuente difiere un poco (8561 vs 8346 y 3744 vs 3622 caracteres), probablemente por fin de línea CRLF.
- Contactos = `MENSAJES_CLIENTES` (`MENSAJE` es BLOB de texto; `COD_MENSAJE_CLIENTE` lo asigna `CRE_MENSAJES_CLIENTES`;
  `FECHA_HORA_CREO` la pone `TR_MENSAJES_CLIENTES_INS`). En `plenitud-test` además `TR_MENSAJES_CLIENTES_BI` (before
  delete) lanza `EXC_BORRAR_MENSAJE`; en DESARROLLO ese trigger no existe.
- Precedente: `PROC_INS_CONTACTO_MOD_CUOTA` (change `dm-modificarcuota-contacto-mod-cambio-cuota`) y la macro
  `CATM_MODCU`: `TIPO_DATO 'Entero'`, `TABLA_REFERENCIA CAT_MENSAJE`, `LEIDO = 1`.
- Categoría 2177 "REACTIVACION MASIVA DE CONTRATOS": existe en `plenitud-test` (y en producción); no en DESARROLLO,
  donde para probar se usa una categoría existente (148 "Recupero de Ventas").

## Goals / Non-Goals

**Goals:**
- Contacto por solicitud atómico con la reactivación, set-based.
- Misma firma en los dos SPs: el formulario no cambia.

**Non-Goals:**
- Contacto por integrante o por empresa (`COD_CONTRATO_SS`).
- Registrar en el contacto las cuotas anuladas (quedan en `REACTIVACIONES_SOL_CUOTAS`).
- Borrar contactos al revertir un lote a mano.

## Decisions

### D1. Macro `CATM_REACM` y bloqueo si falta
`INSERT` idempotente con el patrón de `CATM_MODCU` (`MODULO 'MOD_VENTAS'`, `'Entero'`, `CAT_MENSAJE` /
`COD_CATEGORIA_MENSAJE` / `CATEGORIA`). Ambos SPs leen `VALOR_ENTERO` y, si es NULL o no existe en `CAT_MENSAJE`,
devuelven `RESULTADO = 0` con "No está configurada la categoría de mensaje de la reactivación masiva (macro CATM_REACM) o
no existe." La validación va junto a la de `ESTREACORI`/`ESTREACDES` (antes de generar `FILTRO` en el análisis y antes de
crear el lote en el proceso).
*Alternativa descartada*: macro vacía = no registra (como `CATM_MODCU`): el desarrollador pidió bloquear. *Descartada*:
2177 fijo en el SP: no existe en DESARROLLO ni necesariamente en otra base.

### D2. Inserción set-based dentro de `PROC_SET_REACTIVACION_MASIVA`
Nuevo paso 5, después de reactivar las solicitudes (paso 4) y antes de actualizar las cantidades del lote:
`INSERT INTO MENSAJES_CLIENTES (COD_CLIENTE, FECHA_HORA, COD_CATEGORIA_MENSAJE, COD_USUARIO, MENSAJE, LEIDO,
COD_CONFIGURACION) SELECT C.COD_CLIENTE, L.FECHA_HORA, :V_COD_CATEGORIA, :P_COD_USUARIO, '...', 1, D.COD_CONFIGURACION
FROM REACTIVACIONES_SOL_DETALLES D JOIN REACTIVACIONES_SOLICITUDES L ... JOIN CONFIG_CUOTAS_PERIODICAS C ...` del lote.
Parte del historial, igual que los demás pasos: lo registrado es exactamente lo que se reactivó. `FECHA_HORA` se toma del
lote para que coincida con el historial.
*Alternativa descartada*: llamar a un SP de contacto desde el JS por cada solicitud (como ModificarCuota): N llamadas al
webservice y no atómico. *Descartada*: SP nuevo `PRV_INS_CONTACTO_REACT` para una sola sentencia: no aporta.

### D3. Versionado y respaldo
`CREATE OR ALTER` de los dos SPs partiendo del texto vigente; respaldo previo en `rollback/` extraído de la base, no
copiado de `aplicados/`. Para `plenitud-test` un script aparte en `plenitud-test/` (macro + `UPDATE` a 2177 + los dos
SPs) con su rollback extraído de esa base, que corre el desarrollador a mano.

## Risks / Trade-offs

- [Los contactos no se pueden borrar en Plenitud] → revertir un lote a mano deja el contacto. El mensaje nombra el lote,
  así que se puede identificar; queda documentado en el ticket al cerrar.
- [Pruebas en DESARROLLO dejan contactos en 652201] → en DESARROLLO no hay trigger que lo impida: la restauración de la
  prueba borra los contactos del lote (`DELETE ... WHERE MENSAJE CONTAINING 'Lote <n>'` sobre la solicitud).
- [Lotes grandes] → un único `INSERT ... SELECT` por lote; costo despreciable frente a la validación.
- [Plenitud con la macro sin configurar al desplegar] → el formulario no analiza y muestra el mensaje que nombra
  `CATM_REACM`; el script de `plenitud-test` la deja en 2177 y el aviso de despliegue lo repite.

## Migration Plan

1. DESARROLLO: respaldo en `rollback/`, scripts 14 a 16 de `pendientes/` con confirmación en `jkmate-apply`, y fixture
   `datos-prueba/reactivacion-masiva-catm-reacm-desarrollo.sql` (categoría 148).
2. `plenitud-test`: `plenitud-test/plenitud-test-dm-ticket-75335-contacto.sql` a mano por el desarrollador.
3. Producción Plenitud: migración por ClienteFlutterMigraciones al archivar y `CATM_REACM = 2177`.
4. Rollback: los `-rollback.sql` restauran los dos SPs; la macro se borra con el `DELETE` del encabezado.
