## Context

Ver proposal.md - Why. `PROC_GET_CONTRATO_VENTASSTMP` existe en DESARROLLO y en Plenitud con cuerpos
distintos (Plenitud ya lee todas las marcas de `CONFIG_CLIENTE_SERV_ADIC_TEMP`; DESARROLLO lee algunas de
`CONFIG_CUOTA_PER_SERV_ADIC` y tiene un `EMAIL` fijo). El cambio parte del cuerpo vigente en
`plenitud-test` (extraído el 2026-11-04) y solo reemplaza el bloque que calcula `INCLUYE_PDF`.

## Goals / Non-Goals

**Goals:** corregir `INCLUYE_PDF` y que el encabezado muestre un único titular (el vigente) tras un cambio
de titular, sin alterar la firma del SP ni el resto de los campos.

**Non-Goals:** unificar las versiones DESARROLLO/Plenitud del SP; tocar el `.mrt`; corregir
`INCLUYE_MESHADA1/2/3` o `VALOR_SEGURO_PDF`; corregir el mismo criterio de titular en
`PROC_GET_CONTRATO_VENTASS` (no alimenta este encabezado).

## Decisions

- **Criterio por `ABREVIATURA CONTAINING 'PDF'`** (decisión del desarrollador). En Plenitud lo cumplen
  exactamente 94, 150, 173 (`PDF`) y 204 (`PLANPDFP`). Alternativas descartadas: texto de la descripción
  (no cubre 150/173) y códigos fijos (un plan PDF nuevo exigiría tocar el SP). `CONTAINING` ya ignora
  mayúsculas.
- **Una sola condición con tres `EXISTS`**: plan principal en `CONFIG_CUOTA_PER_CLI_TEMP`, adicionales de
  la solicitud en `CONFIG_CUO_PER_SERV_ADIC_TEMP` y adicionales por integrante en
  `CONFIG_CLIENTE_SERV_ADIC_TEMP`. `PROC_COPIAR_CUOTAPER_A_TEMPO` (al abrir una solicitud generada) copia a
  ambas tablas de adicionales; los PDF están casi todos en la de la solicitud (plenitud-test: 94 = 1.485 y
  173 = 2.182 filas, contra 1 en la de integrantes). La primera versión omitió esa tabla y la 475506 del
  ticket seguía sin X (detectado en la verificación manual). Se asigna `'X'` o `NULL` explícito. Así el valor no arrastra el de una
  iteración anterior del `FOR` (hoy el `SELECT ... INTO` sin filas deja la variable como estaba).
- **Plan principal por `CONFIG_CUOTA_PER_CLI_TEMP.COD_PLAN_SERVICIO`** de cualquier integrante de la
  solicitud (no solo el titular): es la misma fuente que ya usa el SP para `PLAN_SERVICIO_SOCIAL`.
- **Script completo `CREATE OR ALTER`** con la firma de Plenitud (67 salidas, tipos de
  `RDB$PROCEDURE_PARAMETERS`/`RDB$FIELDS`) y el cuerpo copiado sin cambios salvo el bloque de
  `INCLUYE_PDF` y el encabezado de comentario de convenciones (`Nombre`/`Descripción`/`Última
  modificación`). Literales `'Año'`/`'Día'` verificados como tales en la base (el MCP los muestra como
  `AÃ±o`).
- **Titular único con prioridad al vigente** (opción B, decisión del desarrollador 2026-11-11): el `FOR
  SELECT` principal pasa a `FIRST 1 ... ORDER BY IIF(CP.FECHA_SALIDA IS NULL, 0, 1), CP.FECHA_SALIDA DESC`.
  Descartada la opción A (`AND CP.FECHA_SALIDA IS NULL`): en un contrato dado de baja, con todos los
  integrantes con salida, dejaría el encabezado vacío. Al quedar una sola iteración, `BARRIO` (que se
  calcula con `SELECT ... INTO` sin limpiar) ya no arrastra el valor de otro titular.
- **Versión 3 del mismo script pendiente**: combina `INCLUYE_PDF` (versión 2, ya aplicada en
  `plenitud-test` y presente en `plenitud-or-test`) con el titular único, para no tener dos
  `CREATE OR ALTER` del mismo SP que se pisen.
- **Aplicación manual en Plenitud** por el desarrollador: los scripts de `db-scripts/` no se aplican por el
  agente en bases de clientes. El agente verifica después con `firebird-clientes` (solo lectura).

## Risks / Trade-offs

- [Un plan futuro con "PDF" en la abreviatura que no sea Post Destino Final marcaría la X] → la abreviatura
  la administra Plenitud; queda documentado el criterio.
- [El script pisa el SP de Plenitud con lo extraído hoy; si alguien lo modificó después, se pierde] →
  re-extraer y comparar contra el respaldo justo antes de aplicar (task 1.2).
- [Consumidores compartidos (formularios CRM, `ReporteContratoJardinesTemp`)] → solo cambia
  `INCLUYE_PDF` y, en contratos con cambio de titular, pasan de dos filas a una; riesgo MEDIO, ver
  proposal.md - Impact.
- [Un consumidor que esperaba varias filas del SP] → improbable (SP de cabecera de contrato); el caso
  normal (un titular) devuelve la misma fila que antes.
- [Dos titulares vigentes a la vez (dato inconsistente)] → se muestra uno de ellos; no se corrige el dato.

## Migration Plan

1. Respaldo del SP actual de Plenitud en `rollback/`.
2. El desarrollador aplica el script en `plenitud-test`, verifica, y luego en producción de Plenitud.
3. Rollback: ejecutar el respaldo.
