## Context

Ver proposal.md - Why. `PROC_GET_CONTRATO_VENTASSTMP` existe en DESARROLLO y en Plenitud con cuerpos
distintos (Plenitud ya lee todas las marcas de `CONFIG_CLIENTE_SERV_ADIC_TEMP`; DESARROLLO lee algunas de
`CONFIG_CUOTA_PER_SERV_ADIC` y tiene un `EMAIL` fijo). El cambio parte del cuerpo vigente en
`plenitud-test` (extraído el 2026-11-04) y solo reemplaza el bloque que calcula `INCLUYE_PDF`.

## Goals / Non-Goals

**Goals:** corregir `INCLUYE_PDF` sin alterar ningún otro campo ni la firma del SP.

**Non-Goals:** unificar las versiones DESARROLLO/Plenitud del SP; tocar el `.mrt`; corregir
`INCLUYE_MESHADA1/2/3` o `VALOR_SEGURO_PDF`.

## Decisions

- **Criterio por `ABREVIATURA CONTAINING 'PDF'`** (decisión del desarrollador). En Plenitud lo cumplen
  exactamente 94, 150, 173 (`PDF`) y 204 (`PLANPDFP`). Alternativas descartadas: texto de la descripción
  (no cubre 150/173) y códigos fijos (un plan PDF nuevo exigiría tocar el SP). `CONTAINING` ya ignora
  mayúsculas.
- **Una sola consulta con dos `EXISTS`** (plan principal en `CONFIG_CUOTA_PER_CLI_TEMP` y adicionales en
  `CONFIG_CLIENTE_SERV_ADIC_TEMP`), asignando `'X'` o `NULL` explícito. Así el valor no arrastra el de una
  iteración anterior del `FOR` (hoy el `SELECT ... INTO` sin filas deja la variable como estaba).
- **Plan principal por `CONFIG_CUOTA_PER_CLI_TEMP.COD_PLAN_SERVICIO`** de cualquier integrante de la
  solicitud (no solo el titular): es la misma fuente que ya usa el SP para `PLAN_SERVICIO_SOCIAL`.
- **Script completo `CREATE OR ALTER`** con la firma de Plenitud (67 salidas, tipos de
  `RDB$PROCEDURE_PARAMETERS`/`RDB$FIELDS`) y el cuerpo copiado sin cambios salvo el bloque de
  `INCLUYE_PDF` y el encabezado de comentario de convenciones (`Nombre`/`Descripción`/`Última
  modificación`). Literales `'Año'`/`'Día'` verificados como tales en la base (el MCP los muestra como
  `AÃ±o`).
- **Aplicación manual en Plenitud** por el desarrollador: los scripts de `db-scripts/` no se aplican por el
  agente en bases de clientes. El agente verifica después con `firebird-clientes` (solo lectura).

## Risks / Trade-offs

- [Un plan futuro con "PDF" en la abreviatura que no sea Post Destino Final marcaría la X] → la abreviatura
  la administra Plenitud; queda documentado el criterio.
- [El script pisa el SP de Plenitud con lo extraído hoy; si alguien lo modificó después, se pierde] →
  re-extraer y comparar contra el respaldo justo antes de aplicar (task 1.2).
- [Consumidores compartidos (formularios CRM, `ReporteContratoJardinesTemp`)] → solo cambia
  `INCLUYE_PDF`; riesgo MEDIO, ver proposal.md - Impact.

## Migration Plan

1. Respaldo del SP actual de Plenitud en `rollback/`.
2. El desarrollador aplica el script en `plenitud-test`, verifica, y luego en producción de Plenitud.
3. Rollback: ejecutar el respaldo.
