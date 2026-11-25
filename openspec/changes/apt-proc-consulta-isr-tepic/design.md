# Design

## Context

- La lógica validada está en `openspec/changes/apt-isr-intelsis-cruce-importes/sql-prod/21-tmp-proc-cobros-act-v10.sql`.
  Su historia (cambios a–l) está en el documento
  `docs/explorations/isr-intelsis-cruce-importes-diferencias.md`, "Resumen final".
- La v10 depende de `TMP_ABONOS_MIG_MOV` (script 13, v2) y de `TMP_ISR_AJUSTES` (scripts 18 + 20).
- Todo se hace en tepic-prod, bajo la excepción de la memoria `trabajo-en-tepic-prod` (≈ hasta
  2026-12-01): los scripts van a `db-scripts/`, el agente aplica en tepic-prod con ok puntual y no se
  sube nada al repositorio de migraciones.
- Los `TMP_` quedan en la base hasta ≈ 2026-11-28 y sirven de referencia para la verificación.

## Goals / Non-Goals

**Goals:**
- Que `PROC_CONSULTA_ISR_TEPIC` dé el mismo resultado que la v10 sin depender de ningún `TMP_`.
- Que las tablas `ISR_` sean la fuente permanente de los abonos migrados y de los ajustes del ejercicio.

**Non-Goals:**
- Cambiar reglas del cálculo. Los pendientes de la v10 quedan para un change posterior: descontar los
  ajustes de saldo del ejercicio E en los abonos de E+1, y redondear el saldo calculado.
- Eliminar `PROC_COBROS_ACT` (lo hace el desarrollador) o los `TMP_` (task 5.2 del change anterior).
- Generar una UI o un webservice para el reporte.

## Decisions

**D1. Copia literal de la v10, solo con renombres.** El cuerpo es el de la v10. Los cambios son:
`TMP_ABONOS_MIG_MOV` → `ISR_ABONOS_MIG`, `TMP_ISR_AJUSTES` → `ISR_AJUSTES`; las variables `TMP_AJ_*`
pasan a `AJ_*`, `TMP_ARTICULO` a `ARTICULO_CONTRATO` y `TMP_CANT_CUOTAS` a `CANT_CUOTAS`; y los
comentarios "TMP vN (cambio x)" pasan a "cambio x". Se suma un encabezado con Nombre, Descripción,
Última modificación y la lista de reglas a–l. *Alternativa:* aprovechar para limpiar código comentado
y reglas pisadas (el cambio f queda sin efecto por g). Se descarta: el objetivo es la equivalencia
exacta, y se verifica comparando resultados.

**D2. Misma firma que `PROC_COBROS_ACT` (sin prefijo `P_` ni contrato `RESULTADO`/`MENSAJE_ERROR`).**
El nombre lo eligió el desarrollador y no sigue el prefijo `PROC_LIST_` de las convenciones. Es un
listado que se corre a mano o desde reportes: con la misma firma, cualquier consulta existente se
pasa al SP nuevo cambiando solo el nombre. El contrato de retorno aplica a SPs que valida y llama la
app; este no tiene validaciones de negocio.

**D3. Importes en `DOUBLE PRECISION` (no `DECIMAL(18,3)`).** Es el tipo de las columnas de salida del
SP y de las `TMP_`. Los ajustes vienen del Excel con 4 decimales: con `DECIMAL(18,3)` el resultado
cambiaría en milésimos y la comparación con la v10 dejaría de ser exacta.

**D4. `ISR_ABONOS_MIG` como foto completa de `TMP_ABONOS_MIG_MOV`.** Se copian todas las filas y
columnas, incluidos Endoso, Reasignación y las filas sin crédito asignado, aunque el SP solo usa
Cobro, Aplicación y Nota Crédito sobre documentos `Documento` con `COD_CREDITO`. El resto sirve para
los cruces de la etapa siguiente. *Alternativa:* recalcularla desde `MIG_CXC`/`MIG_CXCD` en el
script. Se descarta: la asignación de crédito usaba `TMP_COBROS_ACT_RES`, que también se va a borrar,
y la fuente validada es la foto actual. Se agregan los 3 índices de la `TMP_` y un índice único en
(`ID_MOV`, `RENGLON`, `RENGLONSUB`), que valida que no haya duplicados (en Firebird 3, un índice único
admite varias filas con `NULL`).

**D5. Orden de las cargas.** Se crean las tablas vacías (01) y se carga `ISR_AJUSTES` (02, 3.444 filas,
por MCP). La carga de `ISR_ABONOS_MIG` y sus índices (03) es pesada (≈ 1,25 M filas) y la corre el
desarrollador en SQLHammer; los índices se crean después del `INSERT`. Al final va el SP (04), porque
su `CREATE` necesita las dos tablas. Nombres (≤ 31 caracteres): `PK_ISR_AJUSTES`,
`UQ_ISR_ABONOS_MIG_MOV`, `IX_ISR_ABONOS_MIG_DOC`, `IX_ISR_ABONOS_MIG_CRED`, `IX_ISR_ABONOS_MIG_PROP`.

**D6. Verificación contra la v10.** Mientras existan los `TMP_`, se compara la suma de cada columna de
importe y la cantidad de filas de los dos SPs para el corte 2025. Son dos corridas de ≈ 1,5 min: las
corre el desarrollador en SQLHammer, o el agente si el MCP no corta por tiempo (memoria
`consultas-pesadas-firebird`: ante la duda, se le pasa el SQL al desarrollador).

## Risks / Trade-offs

- [`ISR_ABONOS_MIG` queda congelada con la asignación de créditos de la corrida 15] → Es lo validado.
  Si un contrato migrado cambia de crédito en JK (refinanciación, cambio de titular), sus abonos
  migrados no lo siguen. Se documenta con `COMMENT ON TABLE`.
- [Los ajustes son solo del ejercicio 2025] → Para pedir el reporte de 2026 con las ventas migradas,
  falta la regla E+1 (Non-Goal); queda anotada en el comentario de la tabla y en el encabezado del SP.
- [Se borra `PROC_COBROS_ACT` y alguien lo seguía usando fuera del sistema] → `JKMT_DONDE_SE_USA` y
  `RDB$DEPENDENCIES` no encuentran consumidores. La firma del SP nuevo es la misma. (2026-11-23: esa
  búsqueda no ve `PANELES.CONSULTA_SQL` ni el SSQL de los webservices. El panel 913 y el ws 111741876
  sí lo usaban y se pasaron al SP nuevo en la task 5.1. Para un SP de reporte, buscar también en esas dos
  columnas.)

## Migration Plan

1. 01 → 02 (agente, con ok) → 03 (desarrollador en SQLHammer) → 04 (agente, con ok).
2. Verificación D6 mientras existan los `TMP_`.
3. Inverso (en el encabezado de cada script): `DROP PROCEDURE PROC_CONSULTA_ISR_TEPIC;`
   `DROP TABLE ISR_ABONOS_MIG;` `DROP TABLE ISR_AJUSTES;`. No se toca ningún objeto existente, así que
   no hace falta rollback.
4. Sin migración al repositorio central mientras dure la excepción. La subida la hace el desarrollador
   después.
