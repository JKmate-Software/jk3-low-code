# Design

## Context

Relevado en tepic-prod el 2026-11-18 (ver proposal.md, Why):

- Tipo 10941 'FCON' "Factura Construccion": `ES_CONSTRUCCION_DIOT` 1, `IVA_NO_COMPUTABLE` 1 y
  `COD_ASIENTO_ASOCIADO` 71. El change anterior lo creó con el 88; alguien lo cambió después. Hoy tiene 9
  comprobantes: los 8 de la planilla ya corregidos y 0-0000-00000406 (13615, cargado con IVA, fuera de la
  planilla).
- Cruce de la planilla (columna NRO_COMPROBANTE, con `TRIM`) contra `COMPROBANTES_PROVEEDORES`: aparecen los
  118, todos sin anular, de los proveedores 10352, 10436, 10155, 11422, 10712 y 13615. Ocho números se
  repiten en otros proveedores (9570, 12139, 14695, 15494, 15585, 16900, 19089, 22984). Por eso los scripts
  usan `COD_COMPROBANTE_PROVEEDOR` explícitos, no el número.
- Los 110 que faltan tienen 1 renglón cada uno, sin IVA y sin filas en `DET_COMPROBANTES_PROV_ALICUOTAS`:

  | Tipo actual | Concepto | Comprobantes | Total renglones | IVA esperado |
  |---|---|---|---|---|
  | 10432 | CPRO-0001 (riego) | 4 | 200101.37 | 27600.18 |
  | 10432 | CPRO-0002 (pasto) | 3 | 204000.00 | 0 (tasa 0%) |
  | 10432 | CPRO-0003 (tierra negra) | 3 | 145600.00 | 20082.75 |
  | 10432 | CPRO-0009 (supervisión) | 1 | 34800.00 | 4800.00 |
  | 10700 | CPRO-0004 (construcción) | 82 | 22063968.94 | 3043306.15 |
  | 10700 | CPRO-0009 | 16 | 467155.13 | 64435.19 |
  | 10700 | CPRO-0012 (adicionales) | 1 | 125918.00 | 17368.00 |
  | **Total** | | **110** | | **3177592.27** |

- Configuración actual de los conceptos frente a la planilla: `CPRO-0002` está al 16% (planilla 0%).
  `CPRO-0003` está al 0% (planilla 16%). `CPRO-0004` está 'No gravado' y sin alícuota (planilla 16%). El
  resto coincide.
- `TMP_CORREGIR_IVA_CONSTRUCCION(P_FECHA_DESDE)` existe en tepic-prod (6027 caracteres; fuente en
  `db-scripts/exportar_diot/otras-bases/tepic-prod-tmp-corregir-iva-construccion.sql`, paso 3). Recorre los
  comprobantes no anulados de tipos con `ES_CONSTRUCCION_DIOT` = 1, con fecha o pago >= la fecha desde, y
  corrige solo los renglones sin IVA y sin fila de alícuota cuyo artículo es 'Gravado' con una única
  alícuota 77 o 102. Los demás los cuenta en `RENGLONES_EXCLUIDOS`.
- `PROC_EXPORTAR_DIOT` y `PROC_EXPORTAR_DIOT_BORRADOR` no leen `ARTICULOS` ni `ARTICULOS_TIPOS_ALICUOTAS`:
  la DIOT sale de las filas de alícuota del comprobante. Cambiar la configuración del concepto solo influye
  en el SP descartable y en las facturas que se carguen después.

## Goals / Non-Goals

**Goals:**
- Dejar los 118 comprobantes de la planilla en el tipo 10941 con el IVA discriminado según la tasa de su
  concepto, con respaldo para revertir cada paso.

**Non-Goals:**
- Asientos: no se regeneran. El modelo del tipo es el mismo (71) y el SP no los toca.
- Cambiar el concepto (artículo) de un renglón, salvo 0-0000-1BDA3BD (D7).
- Modificar `TMP_CORREGIR_IVA_CONSTRUCCION`, la DIOT o el traslado de IVA.
- Aplicar en DESARROLLO ni en otras bases de Tepic.

## Decisions

**D1. Base destino tepic-prod, con la excepción DIOT.** Igual que el change anterior: los scripts de
`pendientes/` los aplica el agente por `firebird-clientes` (base `tepic-prod`) con el ok puntual del
desarrollador para cada grupo. Pasan a `aplicados/` con "Base: tepic-prod | Modo: firebird-clientes". No se
aplica en DESARROLLO: ahí no están estos comprobantes.

**D2. La configuración de los conceptos va antes del cambio de tipo y de la corrida.** El SP decide la
tasa por la alícuota del artículo al momento de correr. Con `CPRO-0004` 'No gravado', 82 renglones
quedarían excluidos. Con `CPRO-0002` y `CPRO-0003` sin corregir, pasto y tierra se invertirían. Un único
script deja los tres conceptos como en la planilla, con el mismo patrón que
`aplicados/20261118-02-articulos_cpro_alicuotas.sql`: `UPDATE` de la condición, `DELETE` de sus alícuotas
e `INSERT` de la fila única.

**D3. Cambio de tipo por `COD_COMPROBANTE_PROVEEDOR`, con guarda de tipo origen.** Son dos `UPDATE`, uno
por tipo origen (10432 con 11 códigos y 10700 con 99), con `AND COD_TIPO_COMPROBANTE = <origen>`. Así es
idempotente y el respaldo es exacto: el inverso es el mismo par de `UPDATE` hacia el tipo original.
Alternativa descartada: filtrar por número y proveedor. Es más frágil, por los espacios finales y los
números repetidos.

**D4. Corrida del SP a mano por el desarrollador, con fecha desde 2026-01-01.** El SP es seleccionable y
modifica datos. Por `execute-query`, cada llamada hace su propio commit y no deja verificar antes. Por eso
se corre en IBExpert/isql con revisión antes del `COMMIT`, igual que en el change anterior (script en
`otras-bases/`). La fecha 2026-01-01 cubre la primera factura (2026-01-10). El SP abarca todos los
comprobantes del tipo 10941, pero los 9 que ya lo tenían quedan fuera por tener IVA.

**D5. Respaldo de la corrida generado inmediatamente antes, acotado a los 110.** El paso de respaldo arma
los `DELETE` de las filas de alícuota con el `DETALLE` del SP ('IVA 16% AJUSTE T6831' / 'IVA 0% AJUSTE
T6831') y los `UPDATE` de renglón y cabecera con los valores previos. Se guarda en
`rollback/tepic-prod-tmp-iva-construccion-excel-<AAAAMMDD>-rollback.sql`. En la corrida anterior el
respaldo no se guardó. Esta vez es requisito antes del paso de corrección.

**D6. Redondeo del SP sobre la planilla.** Hay 8 diferencias. Seis son de 1 centavo (0-0000-00000320,
00000415, 00041428, 00022019, 00041938 y 6377DEE2). Dos son errores de la planilla, con base e IVA de otro
renglón: 0-0000-9FA08BE1, con total 32480, trae 368935.91 / 59029.75, y el SP da 28000.00 / 4480.00.
0-0000-72A3AE20, con total 10933, trae 18850 / 3016, y el SP da 9425.00 / 1508.00. Se respeta el total del
comprobante y se aplica `ROUND(T / 1.16, 2)`, como en las facturas ya corregidas.

**D7. 0-0000-1BDA3BD pasa a `CPRO-0009` (agregado el 2026-11-19 a pedido del desarrollador).** El renglón
(`COD_COMPROBANTE_PROVEEDOR` 10187, orden 1) usa `CPRO-0004` (cuenta 4243, construcción), pero la planilla
lo imputa a supervisión. Su asiento (582068) ya debita la 4244 (supervisión), así que el cambio alinea el
detalle con la contabilidad sin tocar el asiento. Los dos conceptos van al 16%: NETO, IVA y alícuota no
cambian. Se actualiza también `DETALLE` con la descripción de `CPRO-0009`. Script
`pendientes/03-concepto_1bda3bd_supervision.sql`, con guarda de artículo origen y su respaldo.

## Risks / Trade-offs

- [Alguien volvió a dejar `CPRO-0004` en 'No gravado' después de la corrida del 2026-11-18] → La task 1.1
  lo releva de nuevo antes de aplicar. Si alguien lo cambió adrede (otra necesidad del cliente), se frena y
  se consulta. El respaldo deja la configuración actual.
- [DIOT de meses ya presentados (enero a octubre)] → Cambian las columnas 12 y 38 de esos proveedores. Se
  avisa al cliente en el cierre. Regenerar o presentar complementarias es decisión suya.
- [Asiento del tipo 10941 cambiado de 88 a 71] → Fuera de alcance. Se informa como hallazgo, porque el
  change anterior lo dejó en 88 a propósito (neteado).
- [Corrida a mano: el SP abarca todo el tipo 10941 desde 2026-01-01] → El conteo previo (paso 1 del
  script) tiene que dar exactamente los 110 renglones. Si aparece otro, no se corre y se revisa.
- [Sin atomicidad entre scripts] → Cada script es idempotente y tiene su inverso. El orden es
  configuración → tipo → corrida, y la corrida no se hace si los anteriores no dieron los conteos esperados.

## Migration Plan

1. `pendientes/01` (conceptos) con su rollback. 2. `pendientes/02` (tipo) con su rollback. 3. Corrida a mano
del script de `otras-bases/`: conteo, respaldo, SP, verificación y `COMMIT`. Rollback en orden inverso:
respaldo de la corrida, `rollback/...02`, `rollback/...01`.
