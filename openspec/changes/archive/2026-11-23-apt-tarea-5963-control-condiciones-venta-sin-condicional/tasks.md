# Tasks

Base: **tepic-prod** (firebird-clientes, base `tepic-prod`), solo lectura. No hay scripts en
`db-scripts/`: el change no crea ni modifica objetos ni datos.

## 1. Consulta de control

- [x] 1.1 Crear `docs/auditorias/control-condiciones-venta-sin-condicional.md` con: para qué sirve (causa de
  `CONDICION_VENTA` vacía en `PROC_LIST_RECUPERO_IVA`), el `SELECT` de design.md D5 tal cual, cómo leer
  cada `TIPO` y qué hacer en cada caso (`CONDICION_SIN_CONFIGURAR` → mapear la condición a 1/2/3 en
  `COND_VENTAS_CONDICIONALES` y recalcular las facturas con `PROC_ACT_CONDICIONAL_COMP`;
  `FACTURA_SIN_CONDICIONAL` → recalcular esa factura con `PROC_ACT_CONDICIONAL_COMP`, con ok del
  desarrollador). Verificar que el `SELECT` del archivo sea idéntico al de D5.
- [x] 1.2 Verificar la sección `CONDICION_SIN_CONFIGURAR` corriéndola sola en tepic-prod por
  `firebird-clientes` (el filtro rechaza el `UNION ALL`): con la 349 ya mapeada a mano, devuelve 0 filas.
  Contrastar con
  `SELECT LIST(T.COD_CONDICIONAL) FROM COND_VENTAS_CONDICIONALES T WHERE T.COD_CONDICION_VENTA = 349`,
  que debe incluir 1, 2 o 3.
- [x] 1.3 Verificar la sección `FACTURA_SIN_CONDICIONAL` corriéndola sola: anotar la cantidad de filas
  (46 el 2026-11-23, antes de recalcular nada) y comprobar que todas tienen `COD_CONDICION_VENTA`
  mapeada y ninguna fila en `COMPROBANTES_CONDICIONALES` con condicional 1/2/3. Resumir en el `.md` del
  punto 1.1 los grupos encontrados (condición, tipo de propuesta, fecha).

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario (no hay
  entrada en `playwright/formularios.json` que correr). Dejar constancia.
  Constancia (2026-11-23): sin formulario tocado, no se corrió Playwright.
- [x] 2.2 Verificación manual: el desarrollador corre la consulta completa (con `UNION ALL`) en su cliente
  SQL contra tepic-prod y confirma que devuelve las dos secciones con las columnas de D5. Necesita
  confirmación explícita del desarrollador (captura o descripción de lo visto).

## Workflow follow-up

- Archivar con `jkmate-archive`.
