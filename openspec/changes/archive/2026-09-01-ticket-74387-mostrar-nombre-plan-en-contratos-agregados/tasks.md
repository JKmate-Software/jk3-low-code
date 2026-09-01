## 1. Modificar PROC_GET_CONTRATOS_AGREGADOS (script de BD)

- [x] 1.1 Redactar el `CREATE OR ALTER PROCEDURE PROC_GET_CONTRATOS_AGREGADOS` completo, agregando
  `NOMBRE_PLAN VARCHAR(80)` al final del `RETURNS`, poblado con `PS.DESCRIPCION` en las ramas 3 y 4
  ("Plan adicional") y con `CAST(NULL AS VARCHAR(80))` en las ramas 1 y 2 ("Agregado nuevo") — ver
  design.md - Decisions. Escrito como texto en
  `db-scripts/100841137-modificarcontratos/pendientes/agregar-nombre-plan-a-contratos-agregados.sql`
  (misma carpeta que los 3 scripts anteriores sobre este mismo procedure — ver proposal.md -
  Impact). NO se ejecutó contra la base. Verificado releyendo el script: las 4 ramas tienen el
  mismo orden y cantidad de columnas (24) en su `SELECT`/`INTO`, coincidente con el `RETURNS`
  (`NOMBRE_PLAN` agregado al final).
- [x] 1.2 Mostrado el script completo a Diego. Confirmó haberlo ejecutado él mismo.
- [x] 1.3 Verificado con `extract_ddl` sobre `PROC_GET_CONTRATOS_AGREGADOS`: el DDL en la base
  incluye `NOMBRE_PLAN VARCHAR(80)` con la lógica descrita (`PS.DESCRIPCION` en ramas 3/4,
  `CAST(NULL AS VARCHAR(80))` en ramas 1/2), idéntico al script. Archivo movido a
  `db-scripts/100841137-modificarcontratos/aplicados/20260831-agregar-nombre-plan-a-contratos-agregados.sql`.

## 2. Agregar columna NOMBRE_PLAN a GRILLA_AGREGADOS

- [x] 2.1 Usado `agregar_columna_grilla` + `modificar_columna_grilla` sobre `GRILLA_AGREGADOS`
  (formId `111741486`, `abm/contratos_agregados`) para agregar la columna `CAMPO=NOMBRE_PLAN`,
  `TITULO="Plan Adicional"`, `POSICION=9` (justo después de `TIPO_AGREGADO`, posición 8).
  **Nota**: Diego tomó el formulario con su desarrollador (DMEDINA) durante la implementación de
  este change, lo que revirtió esta columna (y el compilado); se rehizo el mismo paso después de
  confirmarlo con `obtener_estado_formulario`.
- [x] 2.2 Ejecutado `compilar_y_previsualizar` para `abm/contratos_agregados` — `exitoso: true`.
  Verificado releyendo `obtener_estado_formulario`: la columna nueva quedó persistida como
  `CONTROL_GRID_111748031_22` (`ORDEN=22`, `POSICION=9`, `CAMPO=NOMBRE_PLAN`), y confirmado además
  con `npm test -- specs/contratos_agregados.spec.js` (2/2 en verde) contra la app real ya
  recompilada.

## 3. Testing automatizado (Playwright) y con Claude in Chrome

- [x] 3.1 Extendido `playwright/specs/contratos_agregados.spec.js`: agregado header
  `th[data-campo="NOMBRE_PLAN"]` ("Plan Adicional") al smoke test, y en el test del caso de plan
  adicional (contrato `COD_CONFIGURACION=630347`, fila de "AGUILERA LOPEZ GLADIOLINA") una
  aserción de que la fila contiene el nombre del plan agregado. Verificado contra
  `PROC_GET_CONTRATOS_AGREGADOS(NULL,NULL,NULL,NULL,630347)` que el plan de este caso es
  "CREMACION PROMO PARQUE".
- [x] 3.2 Corrido `npm test -- specs/contratos_agregados.spec.js` — **los 2 casos pasan en verde**,
  con el formulario ya compilado (task 2.2).
- [x] 3.3 Testing con Claude in Chrome: abierto `abm/contratos_agregados` contra el mismo caso.
  **Confirmado por Diego**: la fila de plan adicional (AGUILERA LOPEZ GLADIOLINA, contrato 630347)
  muestra "CREMACION PROMO PARQUE" en la columna `NOMBRE_PLAN`, y en una fila de "Agregado nuevo"
  esa misma columna aparece vacía — coincide exactamente con lo esperado.
