# Design

## Context

`PROC_GET_VENDEDORES_FUN` (sin parámetros, 24 columnas de salida) alimenta, directamente como
`DATASET` o a través del webservice `Get_Vendedores_Fun`, los combos de vendedor de seis formularios
del módulo Funeraria (lista en proposal.md - Impact). Hoy filtra solo `ES_VENDEDOR_FUNERARIA = 1`.

`VENDEDOR` modela la baja de dos formas: `FECHA_BAJA_ACTIVIDAD` (la que usa la mayoría de los SPs de
vendedores) y `COD_ESTADO` -> `ESTADOS_VENDEDORES.HABILITADO` (estado 2 = BAJA, `HABILITADO = 0`).

## Goals / Non-Goals

**Goals:**
- Que todo combo que use `PROC_GET_VENDEDORES_FUN` ofrezca solo vendedores de funeraria vigentes.
- No romper la carga de registros ya grabados con un representante hoy dado de baja.

**Non-Goals:**
- Filtrar por `COD_ESTADO` / `ESTADOS_VENDEDORES.HABILITADO`.
- Cambiar `Get_Vendedor_Usu` (`cargarVendedorUsu`), que preselecciona el vendedor asociado al usuario
  aunque esté dado de baja: es otro webservice y no forma parte del pedido.
- Cambiar los eventos JS de los formularios.

## Decisions

**1. Modificar el SP compartido en lugar de crear uno nuevo solo para `llamada_dat_per`.**
Se verificó que las seis pantallas cargan el valor grabado en edición con
`JKSelectInstances[...].selectItem(COD_VENDEDOR, NOMBRE)` desde otros webservices
(`Get_Call_Llamadas`, `Get_Serv_Sep_Fecha`, `Get_Contrato_Traspaso`, datos del artículo), sin depender
de la lista del combo. Filtrar en el SP no deja en blanco esos registros y corrige el problema en todo
el módulo con un único cambio.
Alternativa descartada: `PROC_GET_VENDEDORES_FUN_ACT` nuevo y repuntar solo `ddlVendedor` y
`FORM_ONLOAD` de `llamada_dat_per`. Más acotado, pero dejaba el mismo defecto en el resto del módulo y
sumaba cambios de formulario.

**2. Criterio de vigencia: `FECHA_BAJA_ACTIVIDAD IS NULL OR FECHA_BAJA_ACTIVIDAD >= CURRENT_DATE`.**
Elegido por el desarrollador. Es el criterio de `PROC_GET_VENDEDORES_ACT`: un vendedor con baja
programada sigue disponible hasta esa fecha inclusive.
Alternativas: `IS NULL` (como `PROC_GET_VEND_X_EQUIPO_ACT`), que ocultaría antes de tiempo una baja
futura; `IS NULL AND HABILITADO = 1` (como `PROC_GET_VENDEDORES_ACTIVOS`), descartada por ahora.

**3. Misma firma, `CREATE OR ALTER`, encabezado de convención.**
Es un SP selectable de consulta usado como dataset: no lleva el contrato `RESULTADO`/`MENSAJE_ERROR`
(agregarlo cambiaría la salida, riesgo ALTO para los seis consumidores). Se suma el encabezado
`Nombre` / `Descripcion` / `Ultima modificacion` y se conserva el resto del cuerpo tal cual, sin
`WHEN ... DO`.

## Risks / Trade-offs

- [Baja marcada solo por estado] Si el cliente da de baja con `COD_ESTADO = 2` sin cargar
  `FECHA_BAJA_ACTIVIDAD`, el vendedor seguirá apareciendo -> verificarlo con un caso real del cliente
  antes de cerrar; si ocurre, se amplía el criterio en un change aparte.
- [Preselección automática] La rama `resultados.length === 1` de `FORM_ONLOAD` (`llamada_dat_per`) y
  de `FORM_SCRIPTS` (`funeraria_dat_per`, alta) selecciona sola al único vigente. Es el comportamiento
  actual con un solo vendedor; con el filtro puede darse más seguido. Se acepta.
- [`abm/prospectos`] No se encontró JS que cargue su valor grabado: si dependiera del dataset, un
  prospecto con vendedor dado de baja podría mostrarse vacío -> verificación puntual en tasks.

## Migration Plan

1. Extraer el DDL actual a `rollback/` antes de tocar nada.
2. Aplicar `pendientes/proc-get-vendedores-fun-vigentes.sql` en DESARROLLO (con ok, vía `jkmate-apply`).
3. Llega a los clientes por la migración del archive (ClienteFlutterMigraciones).
4. Rollback: aplicar el respaldo de `rollback/` (restaura el filtro anterior).
