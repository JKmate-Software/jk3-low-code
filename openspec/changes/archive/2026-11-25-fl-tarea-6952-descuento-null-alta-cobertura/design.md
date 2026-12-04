# Design

## Context

`PROC_INS_COB_LLAMADA_COMPL` y `PROC_INSERT_COBERTURA_X_CODIGO` toman el monto y el descuento de
la cobertura con dos subselects `SUM(...)` sobre `COBERTURAS_ARTICULOS_FACTURAR` y los guardan en
`MONTO_CUBRE`/`MONTO` (`NUMERIC`, admite `NULL`) y en `V_DESCUENTO` (dominio `T_MONEDA`,
`NOT NULL DEFAULT 0`). Sin filas, `SUM` devuelve `NULL` y el `INTO` a `V_DESCUENTO` falla. Ver
proposal.md (Why).

## Goals / Non-Goals

**Goals:**
- Cambio mínimo en los dos subselects, con la misma firma y sin tocar el resto de la lógica.

**Non-Goals:**
- Adecuar los SPs al resto de las convenciones Firebird actuales (contrato
  `RESULTADO`/`MENSAJE_ERROR VARCHAR(500)`, prefijo `P_` en parámetros, público/privado). Se agrega
  solo el encabezado de comentario obligatorio.
- Validar que una cobertura de entidad tenga artículos a facturar (sería una regla de negocio
  nueva).

## Decisions

- **`COALESCE(SUM(...), 0)` dentro del subselect**, y no `COALESCE` después del `INTO` ni cambiar
  el tipo de `V_DESCUENTO`. El error ocurre en la asignación del `INTO`, así que hay que resolverlo
  antes. Cambiar la variable a `NUMERIC` sin dominio evitaría el error, pero insertaría `NULL` en
  `DESCUENTO` (`T_MONEDA`), que tiene la misma restricción.
- **`MONTO` también a 0** (decisión del desarrollador). Así no se inserta una cobertura con
  `MONTO_CUBRE` vacío, que después rompería sumas y comparaciones contra el total de artículos.
  `PROC_COTIZAR_MONEDA` con monto 0 devuelve 0, así que la rama de pesificación no cambia.
- **Los dos SPs en el mismo change**: tienen el mismo patrón y el mismo origen (changes
  `fix-descuento-cobertura-articulos-facturar` y `fl-pesificar-cobertura-convenio-entidad`). Un
  script por formulario dueño en `db-scripts/`.

## Risks / Trade-offs

- [Una cobertura de entidad mal configurada, sin artículos, ahora se agrega con monto 0 en
  silencio, en vez de fallar] -> Es el comportamiento pedido. El usuario puede editar el monto en la
  grilla de `abm/llamada_cob_paq`. Si después se quiere bloquear, va en un change aparte.
- [Los scripts reemplazan el SP entero (`CREATE OR ALTER`)] -> Antes se respalda la versión vigente
  en `rollback/`, y el script parte del DDL actual extraído de DESARROLLO.

## Migration Plan

Se aplica en DESARROLLO por el flujo de `db-scripts/` (con `jkmate-apply`). A la base del cliente
llega por ClienteFlutterMigraciones al archivar. Para volver atrás, se corre el
`rollback/*-rollback.sql` correspondiente.
