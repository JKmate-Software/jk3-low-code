# Tasks

## 1. Base de datos — `LIST_CONSULTA_PARCELAS` (para la migración a prod)

- [x] 1.1 Respaldar el estado actual de `LIST_CONSULTA_PARCELAS` en DESARROLLO con `extract_ddl`
  (`jk3-TEPIC`, type `procedure`), envuelto en `SET TERM`, en
  `db-scripts/consultaDeParcelas/rollback/list-consulta-parcelas-costo-rollback.sql`. Verificar: el
  archivo existe y su `RETURNS` termina en `COSTO_PARCELA`/`FECHA_DESDE_COSTO` (versión ya
  reaplicada el 2026-11-18). La versión sin costo (la de prod) queda en
  `rollback/20261029-alterar-list-consulta-parcelas-costo-rollback.sql`.
- [x] 1.2 Aplicar `db-scripts/consultaDeParcelas/pendientes/list-consulta-parcelas-costo.sql` con la
  etiqueta `change` de este change. Verificar con `firebird-desarrollo`:
  `SELECT COUNT(*), COUNT(COSTO_PARCELA) FROM LIST_CONSULTA_PARCELAS(NULL, NULL, NULL, NULL, NULL)`
  da lo mismo que antes (31.191 / 30.126 al 2026-11-18) y `DB_AUDITORIA_CAMBIOS` tiene la fila del
  `ALTER` de `LIST_CONSULTA_PARCELAS` con `NOMBRE_CHANGE` = `apt-tarea-6855-consulta-parcelas-ajustes-grilla`.

## 2. Formulario `consultaDeParcelas` — grilla y eventos

- [x] 2.1 Eliminar la columna "Color Web" (`CONTROL_GRID_111161097_10`, `CAMPO` `COLOR_WEB`) de
  `GRILLA_PARCELAS` con `eliminar_columna_grilla`. Verificar en 2.4.
- [x] 2.2 Crear el evento `SCRIPTS` (cod 1030, confirmado en `skills/esquema-eventos.json`) con
  `crear_evento_formulario`, con la función `prepararResultadosParcelas(resultados)` de `design.md`:
  arma `ESTADOF` (texto de `ESTADO` sobre `COLOR_WEB` con plantilla `[MARCADOR]` + `.replace()`, solo
  texto si no hay color) y formatea `FECHA_PEDIDO`, `FECHA_COLOCACION` y `FECHA_DESDE_COSTO` a
  DD/MM/YYYY con `moment`, dejando vacías las fechas sin valor. Devuelve el arreglo nuevo. Verificar
  releyendo el `.js` creado en `eventos/`.
- [x] 2.3 Reescribir `eventos/111161051-111161095-BTN_BUSCAR_CLICK.js` (evento existente, código
  completo): ambas ramas pasan `resultados` por `prepararResultadosParcelas` antes de llenar la
  grilla (Santa Rosa sigue con `GrillasJKMT.llenarGrillaConPost`, TEPIC con
  `FuncionesGrillas.llenarGrilla`); se quita el armado inline de `ESTADOF` de la rama Santa Rosa y
  `alert(error)` pasa a `BSAlert`. Verificar con relectura en frío contra el original: mismos
  webservices y parámetros, nada perdido.
- [x] 2.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar con lectura fresca: en
  `form.json`, `GRILLA_PARCELAS` no tiene `CONTROL_GRID_111161097_10` ni `CAMPO` `COLOR_WEB`, y sigue
  la columna `CONTROL_GRID_111161097_5` (`ESTADOF`); en `form.html`, sin encabezado "Color Web" y con
  la función `prepararResultadosParcelas` y su llamada desde `BTN_BUSCAR`.
  _Nota 2026-11-18: este `form.html` no embebe el JS de eventos; la función se verificó en
  `eventos/111161051-FORM_SCRIPTS.js` y su registro (cod 1030) en `eventos/eventos.json`/`form.json`._

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): `consultaDeParcelas` ya está en
  `playwright/formularios.json` (smoke genérico, no hace falta spec). Correr
  `npm test -- -g "consultaDeParcelas"` y verificar que pasa.
- [x] 3.2 Testing con Claude in Chrome sobre DESARROLLO: abrir `consultaDeParcelas`, buscar una
  manzana con parcelas en distintos estados, con y sin placa, con y sin costo. Verificar: "Estado"
  visible con el color de cada estado; sin columna "Color Web"; "Fecha Pedido", "Fecha Colocación" y
  "Costo desde" en DD/MM/YYYY y vacías (sin "Invalid date") cuando no hay dato; "Costo parcela"
  igual que antes; consola sin errores.
  _Nota 2026-11-18: MODULO XIV (77 filas, PROPIEDAD VENDIDA/OCUPADA con color, costo 2,228.36 desde
  01/01/2021) y SIN ASIGNAR (sin costo: columnas vacías). DESARROLLO no tiene parcelas con placa ni
  estados sin `COLOR_WEB`: esos casos se probaron llamando a `prepararResultadosParcelas` con datos
  sintéticos en la página (07/03/2025, vacías sin "Invalid date", estado sin color = solo texto).
  Única excepción en consola: `google is not defined` de `cMapJKMT.js` (plataforma, ajena al change)._
- [x] 3.3 Verificación manual: el desarrollador confirma (con captura) que la columna "Estado" se lee
  bien sobre los colores de los estados y que el layout de la grilla no se desarma sin "Color Web".

## Workflow follow-up

- Al archivar con `jkmate-archive`: adoptar el `ALTER` de `LIST_CONSULTA_PARCELAS` y subirlo a
  ClienteFlutterMigraciones para que llegue a tepic-prod.
- La corrección de datos de las parcelas "no disponibles" sin propuesta queda a cargo del
  desarrollador, fuera de este change.
