## Context

Ver proposal.md (Why). Estado por base al 25/11/2026:

| Base | `ReporteCuotasCredito` | `PROC_GET_DET_CRE_X_COD.DIRECCION_MEDIO_COBRO` |
|---|---|---|
| DESARROLLO | v1 del 24/08 con Text62/Text105 ("Domicilio Medio de Cobro") | `FIRST 1` de `LUGAR_COBROS_CLIENTES(CR.COD_CLIENTE)` `ORDER BY COD_MEDIO_COBRO DESC`: último medio del cliente (bug) |
| `tepic-test` / `tepic-remote-test` | v7 del 05/06, sin el campo | `LUGAR_COBROS_CLIENTES(CR.COD_CLIENTE)` filtrado por `CR.COD_MEDIO_COBRO`: correcto, pero `NULL` si el medio no tiene `COD_CLIENTE` (1.678 medios a domicilio en Tepic) |

`LUGAR_COBROS_CLIENTES` recorre `MEDIOS_COBROS` por `COD_CLIENTE` (inner join `CLIENTES`) y devuelve, por
medio, el `DETALLE` de `LUGAR_COBRO_SEGUN_MEDIO`. Es un rodeo: `LUGAR_COBRO_SEGUN_MEDIO` ya recibe el
`COD_MEDIO_COBRO` y lo usan unos 15 SPs de cobranza. Para tipo DOMICILIO arma `DETALLE` con
`DATOS_DOMICILIOS(MEDIOS_COBROS_DOMICILIOS.COD_DOMICILIO)` (máx. 300; la salida es `VARCHAR(301)`).

## Goals / Non-Goals

**Goals:**
- Que `DIRECCION_MEDIO_COBRO` refleje el medio de cobro del crédito en todos los casos de domicilio.
- Llevar a Tepic el reporte de DESARROLLO y el SP corregido.

**Non-Goals:**
- Cambiar "Domicilio" (Text11) o reemplazarlo por el de cobro (decisión del desarrollador: ambos domicilios).
- Corregir datos de `MEDIOS_COBROS` sin `COD_CLIENTE`.
- Tocar `PROC_GET_DET_CRE_X_COD_DESC`, `PROC_GET_DET_CRE_TEPIC` u otros SPs con la misma lógica copiada.

## Decisions

1. **Fuente: `LUGAR_COBRO_SEGUN_MEDIO(CR.COD_MEDIO_COBRO)`** en lugar de `LUGAR_COBROS_CLIENTES`.
   Alternativas: filtrar `LUGAR_COBROS_CLIENTES` por `COD_MEDIO_COBRO` (versión de Tepic) → sigue
   fallando sin `COD_CLIENTE`; campo nuevo `DOMICILIO_ESTADO_CUENTA` → duplica un campo que ya existe y
   el reporte ya consume.
2. **Solo `TIPO = 'DOMICILIO'`, si no `NULL`** (confirmado con el desarrollador). Evita mostrar CBU o
   número de tarjeta bajo una etiqueta de domicilio y respeta la regla del cliente (si no es a domicilio,
   vale el particular, que ya está en "Domicilio").
3. **Misma firma, `CREATE OR ALTER`**: no se agrega contrato `RESULTADO`/`MENSAJE_ERROR` (es un SP de
   consulta existente consumido por reportes; cambiarlo rompería los 4 reportes). Se suma el encabezado
   `Nombre`/`Descripción`/`Última modificación` de `firebird-conventions`.
4. **Reporte sin cambios**: se migra la versión vigente de DESARROLLO. El diff normalizado (sin GUIDs)
   contra Tepic v7 contiene solo el cambio de este ticket (columna del datasource, Text62, Text105,
   `WordWrap` en Text11, Text101 angostado y alturas +0.2).

## Risks / Trade-offs

- [Otros reportes que consumen `getDetalleCreditoXCod`] → ninguno muestra `DIRECCION_MEDIO_COBRO` en su
  versión vigente en DESARROLLO; la columna cambia de valor sin efecto visible.
- [Créditos con medio no domicilio dejan de mostrar el detalle (cuenta/tarjeta)] → solo
  `ReporteCuotasCredito` lo mostraba, y en DESARROLLO desde el 24/08; en Tepic nunca se mostró.
- [Rendimiento: `LUGAR_COBRO_SEGUN_MEDIO` se ejecuta 3 veces por fila (cobrador, zona, dirección)] → un
  solo crédito por llamada; impacto despreciable.
- [El SP de Tepic difiere del de DESARROLLO] → la migración pisa la versión de Tepic con la nueva, que
  cubre también su caso.

## Migration Plan

1. DESARROLLO: respaldo del SP en `rollback/`, aplicar `pendientes/rg-73852-proc-get-det-cre-x-cod.sql`
   (flujo de `jkmate-apply`) y probar.
2. Al archivar, el DDL queda adoptado en ClienteFlutterMigraciones (repositorio central) para aplicarlo
   en Tepic con la herramienta de migraciones.
3. Reporte: migrar `ReporteCuotasCredito` (1008414) de DESARROLLO a Tepic por el circuito habitual de
   publicación de reportes (fuera de `db-scripts/`; nunca escritura directa en la base del cliente).
4. Validar en `tepic-remote-test`. Rollback: script de `rollback/` y versión v7 del reporte.
