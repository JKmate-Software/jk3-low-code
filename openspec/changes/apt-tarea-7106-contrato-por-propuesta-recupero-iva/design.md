# Design

## Context

`PROC_LIST_RECUPERO_IVA` llega al contrato con `CONTRATOS.COD_TALONARIO/NRO_COMPROBANTE = CREDITOS.COD_TALONARIO_FACTURA/NUMERO_FACTURA`
(CREDITOS y PUNITORIOS). Los créditos que no nacen de la factura del contrato (cesión de derechos, cripta)
no matchean. `CREDITOS.COD_PROPUESTA` sí está cargado en esos casos, y `CONTRATOS.COD_PROPUESTA` tiene
índice (`FK_CONTRATOS5`). En tepic-prod una propuesta puede tener varios contratos (51.395 propuestas con 2,
2.017 con 3, etc.). En octubre 2026 los créditos cobrados sin contrato por factura y con propuesta son 2
(148531 y 142303), y los dos tienen un solo contrato.

## Goals / Non-Goals

**Goals:** completar contrato, fecha y sucursal cuando el contrato de la propuesta no es ambiguo.

**Non-Goals:** elegir un contrato entre varios de la misma propuesta; tocar `CONDICION_VENTA` (dato de la
factura, mal cargado por el operador).

## Decisions

1. **Respaldo por propuesta solo con un contrato único** (`HAVING COUNT(*) = 1`). No hay en el modelo ni en
   el código un criterio para elegir entre varios contratos de una propuesta (el SP ya tiene el comentario
   "Revisar porque dos contratos tienen el mismo credito"); elegir "el último" o "el primero" sería inventar
   una regla. Con varios, las columnas quedan vacías como hoy.
2. **Mismo respaldo en CREDITOS y PUNITORIOS**, que comparten la búsqueda del contrato. Las secciones CTA CTE
   CONTADO, COMPROBANTES CONTADO y MANTENIMIENTO no informan contrato.
3. **Script 07 sobre la versión del script 06** (change `apt-tarea-7106-punitorios-sin-factura-hija`), para no
   pisar un cambio con el otro en el `CREATE OR ALTER` completo.

## Risks / Trade-offs

- [Un crédito toma el contrato equivocado porque su propuesta tiene un solo contrato que no es el suyo] → La
  propuesta es del mismo cliente y legajo; con un solo contrato no hay otro candidato. Lo valida la contadora
  en 2.2.
- [Tiempo de ejecución] → La búsqueda extra solo corre cuando no hubo contrato por factura (2 créditos en
  octubre) y usa índice.
- [Aplicar 07 antes que 06] → El 07 ya incluye el cambio del 06, pero su rollback asume la versión 06: la
  task 1.1 verifica `CHAR_LENGTH = 25546` y no avanza si el 06 no está aplicado.
