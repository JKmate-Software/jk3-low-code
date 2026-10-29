# Tasks

## 1. Base de datos — `LIST_CONSULTA_PARCELAS`

- [x] 1.1 Respaldar el estado actual de `LIST_CONSULTA_PARCELAS` con `extract_ddl` (`jk3-DESARROLLO`,
  type `procedure`), envuelto en `SET TERM`, en
  `db-scripts/consultaDeParcelas/rollback/alterar-list-consulta-parcelas-costo-rollback.sql`.
  Verificar: el archivo existe y su `RETURNS` termina en `FECHA_COLOCACION DATE` (sin los campos
  nuevos). Antes de aplicar 1.2, anotar la cantidad de filas y el tiempo de
  `SELECT COUNT(*) FROM LIST_CONSULTA_PARCELAS(NULL, NULL, NULL, NULL, NULL)` (línea base para 1.3).
  Línea base (2026-10-29, DESARROLLO): 72.134 filas, ~3,4 s (medido entre llamadas, incluye overhead
  del MCP).
- [x] 1.2 Aplicar `db-scripts/consultaDeParcelas/pendientes/alterar-list-consulta-parcelas-costo.sql`
  (agrega `COSTO_PARCELA` y `FECHA_DESDE_COSTO` al final de la salida). Verificar en DESARROLLO con
  `firebird-desarrollo`: `SELECT FIRST 20 COD_PARCELA, PARCELA, COSTO_PARCELA, FECHA_DESDE_COSTO FROM
  LIST_CONSULTA_PARCELAS(NULL, NULL, NULL, NULL, NULL)` devuelve los campos nuevos, y para una parcela
  con más de una fila en `COSTOS_PARCELAS` el valor coincide con
  `PROC_GET_COSTOS_PARCELAS` (mayor `FECHA_DESDE`); una parcela sin costo devuelve ambos en `NULL`.
- [x] 1.3 Verificar que no cambian las filas ni las columnas existentes: misma cantidad de filas de
  `LIST_CONSULTA_PARCELAS(NULL, NULL, NULL, NULL, NULL)` antes (contada en 1.1) y después, y medir
  el tiempo de la consulta sin filtros antes/después (anotar ambos en la task).
  Resultado (2026-10-29): antes 72.134 filas / ~3,4 s; después 72.134 filas / ~2,6 s (sin
  degradación medible). Parcela 94408418 (2 filas de costo) → 200 desde 2024-01-01, igual a la de
  mayor `FECHA_DESDE`; 0 parcelas sin costo con valor.

## 2. Formulario `consultaDeParcelas` — grilla `GRILLA_PARCELAS`

- [x] 2.1 Agregar con `agregar_columna_grilla` a `GRILLA_PARCELAS` (formulario 111161051) la
  columna `CAMPO` `COSTO_PARCELA`, `TITULO` "Costo parcela", INPUT TEXT (`COD_TIPO_CONTROL` 1),
  `CLASE` `jk_Numero`, `EDITABLE` 0, `GRABAR` 0, `RESPONSIVE` `col-md-4`, al final de las columnas.
- [x] 2.2 Agregar con `agregar_columna_grilla` la columna `CAMPO` `FECHA_DESDE_COSTO`, `TITULO`
  "Costo desde", INPUT TEXT (1), sin clase, `EDITABLE` 0, `GRABAR` 0, `RESPONSIVE` `col-md-4`, a
  continuación de "Costo parcela".
- [x] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar con lectura fresca: en
  `form.json`, las dos columnas en `GRILLA_PARCELAS` con su `CAMPO`, `TITULO` y `"CLASE":
  "jk_Numero"` solo en `COSTO_PARCELA`; en `form.html`, los encabezados "Costo parcela" y "Costo
  desde" en la grilla.
  Resultado: columnas `CONTROL_GRID_111161097_17` (`COSTO_PARCELA`, `POSICION` 15) y `_18`
  (`FECHA_DESDE_COSTO`, `POSICION` 16); compilación OK. `POSICION` seteada explícita porque
  `agregar_columna_grilla` asignó 14 (duplicada con `FECHA_COLOCACION`; las 15/16 son columnas
  inactivas de 2023).

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): `consultaDeParcelas` ya está en
  `playwright/formularios.json`, lo cubre el smoke genérico; correr `npm test -- -g
  "consultaDeParcelas"` y verificar que pasa (smoke: abre y responde, no valida el costo).
- [x] 3.2 Testing con Claude in Chrome sobre DESARROLLO: abrir `consultaDeParcelas`, buscar por una
  manzana con parcelas con costo (incluida una con historial y una sin costo) y verificar contra
  `costos_parcelas` (solapa "Costos variables", misma manzana) que "Costo parcela" y "Costo desde"
  coinciden, que el importe usa el separador decimal del cliente y que la parcela sin costo muestra
  ambas columnas vacías.
  Resultado (2026-10-29): `CB1-24-18864` (historial 123 → 200) muestra 200 / 2024-01-01;
  `7-32-010239` muestra 500 / 2024-01-01; `7-32-010230..238` sin costo, ambas columnas vacías.
  Celda de costo con clase `jk_Numero`; el separador decimal no se pudo observar (los costos de
  DESARROLLO son enteros). "Costo desde" sale en ISO (`2024-01-01T00:00:00`): aceptado por el
  desarrollador, spec y design ajustados.
- [x] 3.3 Verificación manual: confirmar el desarrollador (con captura) que las dos columnas nuevas
  se ven bien en el layout de la grilla, al final y sin desbordar.
  Confirmado por el desarrollador (2026-10-29, captura `workspace/ConsultaParcela.png`, MANZANA 7):
  columnas al final, 500 / `2024-01-01T00:00:00` en `7-32-010239`, resto vacías. El ISO de
  "Costo desde" queda al borde y se ve completo con el scroll horizontal de la grilla.
