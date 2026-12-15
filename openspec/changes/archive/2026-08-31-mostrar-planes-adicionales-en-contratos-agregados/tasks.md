## 1. Modificar PROC_GET_CONTRATOS_AGREGADOS (script de BD)

- [x] 1.1 Redactar el `CREATE OR ALTER PROCEDURE PROC_GET_CONTRATOS_AGREGADOS` completo, agregando
  las ramas 3 (autorizado, `CONFIG_CLIENTE_SERV_ADIC`) y 4 (pendiente, `CONFIG_CLIENTE_SERV_ADIC_TEMP`
  con el anti-join preciso por clave completa, ver design.md - Decisions) y el campo de salida
  `TIPO_AGREGADO` (`'Agregado nuevo'` para ramas 1/2, `'Plan adicional'` para ramas 3/4), como texto
  en `db-scripts/100841137-modificarcontratos/pendientes/<fecha-o-nombre>-agregar-planes-adic-a-contratos-agregados.sql`
  (procedure compartido entre `abm/contratos_agregados` y `modificarcontratos`; se ubica en esta
  carpeta porque ya existe y tiene precedente de scripts sobre procedures relacionados — confirmar
  con Diego si prefiere otra ubicación). NO ejecutar contra la base todavía.
  Verificar releyendo el script que las 4 ramas tienen el mismo orden y cantidad de columnas en su
  `SELECT`/`INTO`, coincidente con el `RETURNS` (ahora con `TIPO_AGREGADO` agregado al final).
- [x] 1.2 Mostrarle el script completo a Diego y esperar confirmación explícita antes de aplicarlo.
  Diego prefirió correrlo él mismo manualmente.
- [x] 1.3 Diego confirmó haberlo aplicado. Verificado con `extract_ddl` sobre
  `PROC_GET_CONTRATOS_AGREGADOS`: el DDL en la base ya incluye las 4 ramas y `TIPO_AGREGADO`,
  idéntico al script. Archivo movido a
  `db-scripts/100841137-modificarcontratos/aplicados/20260828-agregar-planes-adicionales-a-contratos-agregados.sql`.

## 2. Agregar columna TIPO_AGREGADO a GRILLA_AGREGADOS

- [x] 2.1 Usar `agregar_columna_grilla` sobre `GRILLA_AGREGADOS` (formId `111741486`,
  `abm/contratos_agregados`) para agregar la columna de campo `TIPO_AGREGADO` (título ej. "Tipo de
  Agregado"), ubicada cerca de `NOMBRE_AGREGADO`/`ESTADO` para que sea visible sin scroll.
- [x] 2.2 Ejecutar `compilar_y_previsualizar` para `abm/contratos_agregados` y esperar
  `exitoso: true`. Releer `form.json` en frío buscando puntualmente el `ID` de la columna nueva
  (no listar el árbol completo) para confirmar que quedó persistida.

## 3. Reflejar la columna en el reporte reporteContratosAgregados

- [~] 3.1 **Omitida a pedido explícito de Diego** (fuera de alcance para este change). Investigación
  hecha antes de omitirla: el layout de `reporteContratosAgregados` es de columnas fijas (bandas
  `Header`/`Data` con un `Text` por columna, sin espacio libre — contenido ya llega al borde de
  página) y sí necesitaría el cambio para reflejar `TIPO_AGREGADO`. Quedó armado un borrador local
  (agregar la columna al `Dictionary`, angostar el margen derecho de 1.5 a 0.3 para ganar 1.2 de
  ancho, ensanchar `Header`/`Data` a 27.89 y agregar un `Text` nuevo en cada banda) pero **no se
  aplicó** — ni la base ni el reporte real fueron tocados.

## 4. Testing automatizado (Playwright) y con Claude in Chrome

- [x] 4.1 Crear `playwright/specs/contratos_agregados.spec.js` (no existe spec previo para este
  formulario) con un smoke test que abre `abm/contratos_agregados` y confirma que carga
  `GRILLA_AGREGADOS` con la columna `TIPO_AGREGADO` visible. **Pasa en verde** (corrido con
  `npm test -- specs/contratos_agregados.spec.js`); durante la corrida se confirmó que la grilla
  renderiza headers `<th data-campo="...">` vía DataTables (con un `<th>` clonado para el header
  fijo/scroll — los selectores usan `.first()`).
- [x] 4.2 Agregar caso: Diego generó el caso real contra el contrato `COD_CONFIGURACION=630347`
  (mismo usado en `playwright/local/DESARROLLO.json` para `100841137-modificarcontratos`) — un plan
  adicional individual para AGUILERA LOPEZ GLADIOLINA (doc. 5716653, integrante ya existente en el
  contrato) vía `clickPlanAdicInd()`, y la solicitud correspondiente en `PRE_CONFIG_PENDIENTES`
  (generada desde `abm/listadoContratos`, estado "Auditoria"). Verificado directo contra
  `PROC_GET_CONTRATOS_AGREGADOS(NULL,NULL,NULL,NULL,630347)`: devuelve la fila con
  `TIPO_AGREGADO='Plan adicional'`, `NOMBRE_AGREGADO='AGUILERA LOPEZ GLADIOLINA'` y
  `ESTADO='Auditoria'`. Test agregado a `contratos_agregados.spec.js` filtrando por fecha de hoy
  (la ficha no tiene filtro por `COD_CONFIGURACION` en el UI) y confirmando la fila.
- [x] 4.3 Corrido `npm test -- specs/contratos_agregados.spec.js` — **los 2 casos pasan en verde**
  (smoke test de 4.1 + caso de plan adicional de 4.2), con el formulario ya compilado (task 2.2).
- [x] 4.4 Testing con Claude in Chrome: como complemento, abrir `abm/contratos_agregados` con
  Claude in Chrome contra el mismo caso de 4.2 y confirmar visualmente que la fila del plan
  adicional se distingue con claridad de una fila de agregado nuevo (columna `TIPO_AGREGADO` +
  datos del integrante correctos). **Confirmado por Diego** (sesión aparte de Claude in Chrome,
  28/08/2026): filtrando por fecha 28/08/2026 en `abm/contratos_agregados` aparece la fila de
  "AGUILERA LOPEZ GLADIOLINA" con `Tipo de Agregado = "Plan adicional"` (no "Agregado nuevo") y
  `Estado = "Auditoria"` — coincide exactamente con lo esperado.
