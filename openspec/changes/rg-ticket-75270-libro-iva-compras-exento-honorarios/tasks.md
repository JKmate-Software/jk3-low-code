## 1. Base de datos: total de Exento en el PDF

- [x] 1.1 Extraer el DDL actual de `LIST_LIBRO_IVA_COMPRA_ARG_FMT` en DESARROLLO con `extract_ddl` de
  `jk3-DESARROLLO` (envuelto en `SET TERM ^ ;` / `SET TERM ; ^`) a
  `db-scripts/LibroIVACompras/rollback/LIST_LIBRO_IVA_COMPRA_ARG_FMT-total-exento-rollback.sql`. Verificar que el
  archivo existe y que su banda 4 (`TIPO_BANDA = 4`) no asigna `EXENTO`.
- [ ] 1.2 Aplicar `db-scripts/LibroIVACompras/pendientes/LIST_LIBRO_IVA_COMPRA_ARG_FMT-total-exento.sql`
  en DESARROLLO (dentro de `jkmate-apply`, con confirmación). Verificar con
  `SELECT TIPO_BANDA, RAZON_SOCIAL, EXENTO, TOTAL FROM LIST_LIBRO_IVA_COMPRA_ARG_FMT('2026-11-01', '2026-11-30', 23, NULL, NULL, NULL, NULL, 0) WHERE TIPO_BANDA = 4`
  que `EXENTO` no es NULL y coincide con la suma del exento de los comprobantes del período
  (empresa 23 tiene 2 comprobantes con exento en nov-2026). Si el filtro de seguridad bloquea la
  consulta por el INSERT interno, verificarlo desde el PDF (tarea 3.2).

## 2. Formulario: libro de honorarios en Exportar

- [ ] 2.1 Leer `AGENTS.md` del formulario `abm/LibroIVACompras` (1008010180) y ubicar el `.js` del
  evento `click` de `BTN_EXPORTAR` (`COD_PROCESO_SISTEMA_CONTROL` 11185189) en `eventos/`. Si el
  formulario no está montado en `JK3-ADA/Forms/`, montarlo antes (está tomado por RGOMEZ desde otra
  instancia; ofrecer `jkmate-form-checkout`).
- [ ] 2.2 En `BTN_EXPORTAR_CLICK`, después del bloque de `USAR_AGRUPADOR`, agregar:
  `if (!existePrecompilador("PRJ_FUTURO") && $('#rbLibroHonorario').is(':checked')) { parametros.ES_LIBRO_HONORARIOS = 1; }`.
  Escribir el evento completo (Edit sobre el `.js` existente) y releerlo en frío contra el original:
  el resto del código queda idéntico.
- [ ] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar con lectura fresca de
  `form.html`/el JS compilado que `BTN_EXPORTAR_CLICK` contiene `ES_LIBRO_HONORARIOS`.

## 3. Verificación

- [ ] 3.1 Testing automatizado (Playwright): el formulario `LibroIVACompras` (1008010180) ya está en
  `playwright/formularios.json`; el smoke genérico lo cubre: `npm test -- -g "LibroIVACompras"`.
  Verificar que pasa.
- [ ] 3.2 Verificación manual (PDF, visual): en DESARROLLO (`PRJ_ARGENTINA` → `SR_Libro_IVA_Compra_ARG`),
  empresa 23, período nov-2026, "Libro de IVA", botón Imprimir: la fila "Total General:" muestra el
  total de Exento. Confirmación del desarrollador con captura.
- [ ] 3.3 Verificación del webservice con honorarios: en DESARROLLO, invocar
  `PROC_GET_LIBRO_IVA_COMPRAS` con `ES_LIBRO_HONORARIOS = 1`, empresa 23, jul-2026, y comprobar que
  devuelve solo comprobantes de tipos con `LIBRO_HONORARIOS = 1` (2 en ese mes).
- [ ] 3.4 Verificación manual (rama Chile del Exportar, no ejercitable en DESARROLLO porque tiene
  `PRJ_FUTURO`): en una instancia con `PRJ_CHILE` (base de testing de VU o PF), tildar
  "Libro de Honorario", Exportar y confirmar que el Excel trae solo comprobantes `BH`; con
  "Libro de IVA", que trae los de IVA. Confirmación del desarrollador con captura o descripción.
