## Context

Ver `proposal.md` — Why. Esta es la tercera vuelta sobre el mismo mecanismo de pesificación iniciado
en `fl-pesificar-articulos-sepelio-uf` y ajustado en `fl-redondeo-montos-pesificados-uf`, pero sobre
un camino distinto: el monto que una cobertura por convenio/entidad cubre
(`COBERTURAS_ARTICULOS_FACTURAR` → `MONTO_CUBRE`), no el precio de un artículo cargado directamente.

`COBERTURAS_ARTICULOS_FACTURAR` es por artículo (`PK COD_COBERTURA, COD_ARTICULO`): una `COBERTURA`
puede cubrir varios artículos, cada uno con su propio `MONTO`/`DESCUENTO`. El alta de la cobertura
(`PROC_INSERT_COBERTURA_X_CODIGO` para servicio de sepelio, `PROC_INS_COB_LLAMADA_COMPL` para
llamadas) suma esos montos con `SUM(A.MONTO)` y los inserta directo en `MONTO_CUBRE`, sin ninguna
conversión de moneda — porque hoy no hay ningún campo de moneda en `COBERTURA` ni en
`COBERTURAS_ARTICULOS_FACTURAR`.

## Goals / Non-Goals

**Goals:**
- Pesificar `MONTO_CUBRE` en el alta automática de una cobertura de entidad, cuando la cobertura
  tiene una moneda configurada distinta de la local.
- Mantener compatibilidad total para coberturas sin moneda configurada (comportamiento actual,
  ningún cambio observable).
- Guardar `COD_MONEDA`/`COTIZACION` en la fila de cobertura insertada, para trazabilidad futura.

**Non-Goals:**
- No se cubre la edición manual posterior de `MONTO_CUBRE` (campo de texto libre en la grilla de
  `funeraria_cob_paq`/`llamada_cob_paq`) — si el operador tipea un valor después del alta, queda bajo
  su responsabilidad, sin pesificación ni validación de moneda.
- No se permite ni se diseña soporte para que una misma cobertura mezcle artículos en distintas
  monedas dentro de `COBERTURAS_ARTICULOS_FACTURAR` — por decisión del desarrollador, es una
  restricción de uso (política), no algo que valide este change con una constraint de base.
- No se toca `PROC_RECOTIZAR_ART_COBERTURA` ni los 9 puntos ya resueltos por los dos changes
  anteriores — es un mecanismo de pesificación independiente (artículos cargados directamente, no
  coberturas de convenio/entidad).
- No se centraliza en `PROC_COTIZAR_MONEDA` ningún cambio de comportamiento para sus otros
  consumidores (`PROC_BAJA_CONTRATOS_JK3`, `PROC_SET_SEMI_NC_FACTURA_JK3`,
  `PROC_UPD_SEMI_NC_FACTURA_JK3`) — se invoca tal cual, sin modificarlo.

## Decisions

**D1 — `COD_MONEDA` va en `COBERTURA`, no en `COBERTURAS_ARTICULOS_FACTURAR`.** Aunque
`COBERTURAS_ARTICULOS_FACTURAR` es la tabla por artículo (y el patrón de los dos changes anteriores
pone `COD_MONEDA` a nivel artículo, en `SERVICIO_SEPELIO_ARTICULOS`/`CALL_CENTER_LLAMADAS_ARTICULOS`),
acá el desarrollador definió una política de uso distinta: todos los artículos configurados para una
misma cobertura comparten una única moneda. Eso permite pesificar el `SUM(A.MONTO)` ya calculado en
una sola operación, sin tener que convertir fila por fila antes de sumar (que sí sería necesario si
se permitieran monedas mixtas dentro de la misma cobertura). Alternativa descartada: `COD_MONEDA` por
fila en `COBERTURAS_ARTICULOS_FACTURAR` — se descarta por ahora porque agrega complejidad
(conversión antes de sumar, UI por fila) sin un caso de uso real que la necesite.

**D1b — Orden de las operaciones: sumar → cotizar → redondear, una sola vez sobre el agregado (no por
artículo).** No es lo mismo: redondear cada fila de `COBERTURAS_ARTICULOS_FACTURAR` por separado y
sumar los redondeados puede dar un resultado distinto a sumar primero y redondear una sola vez el
total (el redondeo no es lineal — ejemplo: tres artículos de 0,15 UF a cotización 10 dan `ROUND(1,5)=2`
tres veces (suma 6) si se redondea por fila, contra `ROUND(4,5)=5` si se redondea una sola vez el
total). Se eligió redondear una sola vez el agregado porque `MONTO_CUBRE` es un valor único por
cobertura, y todo lo que ocurre después (`LIST_COBERTURA_ART_A_FACTURAR`) reparte ese mismo
`MONTO_CUBRE` ya calculado proporcionalmente entre artículos usando las proporciones originales sin
convertir — si se redondeara por artículo antes de sumar, ese reparto posterior partiría de un
`MONTO_CUBRE` distinto al que debería reconciliar, y `PROC_VALIDAR_FACT_DE_COBERTURA` compara ese
reparto contra `MONTO_CUBRE` con una tolerancia de solo `0.009`, que un redondeo por artículo podría
superar sin necesidad.

**D2 — Pesificar el total sumado, no agregar el `ROUND`/conversión dentro de `PROC_COTIZAR_MONEDA`.**
Mismo criterio que `fl-redondeo-montos-pesificados-uf`: el patrón puntual (`IF EXISTS
TABLA_PRECOMPILADORES ... THEN ROUND(...)`) se replica en los dos procedures tocados, sin modificar
`PROC_COTIZAR_MONEDA` ni afectar a sus otros consumidores.

**D3 — Guardar `COD_MONEDA`/`COTIZACION` en `SERVICIO_SEPELIO_ENTIDADES` y `CALL_CENTER_COBERTURAS`,
no solo depender del join a `COBERTURA`.** Decisión explícita del desarrollador tras plantear el
riesgo: si `COBERTURA.COD_MONEDA` se edita después de que existan coberturas ya dadas de alta con esa
configuración, el join perdería el rastro de con qué moneda/cotización se pesificó cada
`MONTO_CUBRE` histórico. Guardar ambos campos en la fila transaccional, igual que
`SERVICIO_SEPELIO_ARTICULOS`/`CALL_CENTER_LLAMADAS_ARTICULOS`, preserva esa trazabilidad
independientemente de cambios futuros en la configuración de la cobertura.

**D4 — `DESCUENTO` no se pesifica.** Confirmado por el desarrollador: el descuento configurado en
`COBERTURAS_ARTICULOS_FACTURAR.DESCUENTO` siempre está en moneda local, a diferencia de `MONTO`. Se
suma/resta tal cual, sin pasar por `PROC_COTIZAR_MONEDA`.

## Risks / Trade-offs

- **[Riesgo] `PROC_INSERT_COBERTURA_X_CODIGO` tiene más consumidores de los que contemplaba la
  exploración inicial** (`abm/facturacion_serv_sepelio` y `abm/funeraria_art`, además de
  `abm/funeraria_cob_paq`, todos vía el webservice `Insertar_Cob_Sep`) → Mitigación: el cambio es
  aditivo y condicionado (`IF COD_MONEDA IS NOT NULL ...`); para cualquier cobertura sin moneda
  configurada —que es el 100% de los casos existentes hoy, porque el campo es nuevo— el
  comportamiento no cambia en absoluto. El riesgo real es solo para coberturas que alguien configure
  con moneda extranjera después de este change, en cualquiera de los tres formularios.
- **[Riesgo] Política "una sola moneda por cobertura" no está forzada por constraint de base, solo
  por convención de uso.** Si en el futuro alguien carga artículos de distinta moneda en la misma
  `COBERTURAS_ARTICULOS_FACTURAR.COD_COBERTURA` (hoy imposible porque ese campo ni existe todavía; a
  futuro, si se agrega, sería posible por error de carga) → Mitigación: fuera de alcance de este
  change forzarlo con una constraint; queda documentado como supuesto de diseño. Si se vuelve un
  problema real, un change futuro puede agregar la validación.
- **[Riesgo] `MONTO_CUBRE` sigue siendo editable a mano después del alta, sin relación con la
  moneda configurada** → Mitigación: ninguna por este change (Non-Goal explícito); el desarrollador
  asumió esa responsabilidad como parte del alcance acordado.

## Migration Plan

1. Agregar `COBERTURA.COD_MONEDA` (nullable, FK a `MONEDAS`) — aditivo, sin impacto en filas
   existentes (quedan `NULL`).
2. Agregar `COD_MONEDA`/`COTIZACION` a `SERVICIO_SEPELIO_ENTIDADES` y `CALL_CENTER_COBERTURAS` —
   aditivo, mismo criterio.
3. Modificar `PROC_INSERT_COBERTURA_X_CODIGO` y `PROC_INS_COB_LLAMADA_COMPL` — cambio de lógica
   interna, sin tocar firma; aplicable en cualquier momento después de 1 y 2, sin backfill necesario
   (las coberturas existentes quedan con `COD_MONEDA = NULL`, comportamiento sin cambios).
4. Agregar el control de moneda en `abm/coberturas_servicio` (cambio de estructura vía MCP) — puede
   hacerse en paralelo a 1-3, ya que el control solo escribe un campo que hasta el paso 1 no existe.
5. Los tres cambios de BD son independientes entre sí (orden libre), pero los pasos 1 y 2 deben
   aplicarse antes que el paso 3 (los procedures nuevos referencian las columnas nuevas).

No requiere rollback más allá del estándar del repo (`db-scripts/<Formulario>/rollback/`, estado
previo de cada procedure modificado antes del cambio).
