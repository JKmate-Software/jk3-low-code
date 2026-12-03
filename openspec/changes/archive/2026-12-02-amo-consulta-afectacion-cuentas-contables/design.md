## Context

Motivación y alcance en `proposal.md`; comportamiento en
`specs/consulta_afectacion_cuentas/afectacion-cuentas-contables/spec.md`.

Estado relevado en DESARROLLO (2026-10-21 y 2026-10-26, con `query_database` y Playwright):

- **Columnas de la tarea**: las 63 existen. `CAT_GASTOS` no tiene `COD_CUENTA_COMPRA`; la tarea tampoco la lista.
- **Columnas sin FK a `CUENTAS`**:
  - `ARTICULOS.COD_CUENTA_COMPRA_4`, `_DEBE_ING_DIF` y `_HABER_ING_DIF`;
  - `CAT_DESCUENTOS.COD_CUENTA_FIJA_DESCUENTO`;
  - las 10 `*_TRAS`: 8 tienen FK a `CUENTAS_FONDOS` y 2 no tienen FK.

  `COMPRA_4` es contable: el ABM `abm/articulos` la carga con `PROC_GET_CUENTAS` y la usa
  `GENERAR_ASIENTO_PROV`. Las `*_ING_DIF` son INPUT INT (22) en el ABM, sin dataset. Ninguna de las cuatro tiene
  datos en DESARROLLO.
- **`ARTICULOS.COD_ARTICULO`** es `VARCHAR(50)`. Las demás PK de entidad son `INTEGER`.
- **Volumen sin filtros**: 4.859 asignaciones con el SELECT del script (53 columnas, sin las `_TRAS`). Por
  tabla:

  | Tabla | Asignaciones |
  |---|---|
  | `ARTICULOS` | 3.551 |
  | `CUENTAS_FONDOS` | 872 |
  | `CONCEPTOS_COMPRAS` | 389 |
  | `CAT_RECARGOS` | 15 |
  | `CAT_GASTOS` | 13 |
  | `CAT_DESCUENTOS` | 11 |
  | `ALICUOTAS` | 4 |
  | `GASTOS` | 4 |
  | `CONCEPTOS` | 0 |

  Con las `_TRAS` eran 4.867: 8 filas más, todas de categorías.
  - 343 asignaciones son de entidades con `FECHA_BAJA` (329 de `ARTICULOS`, 7 de `CAT_DESCUENTOS`, 7 de
    `CAT_RECARGOS`).
  - 16 apuntan a cuentas no imputables (rubros como "4.0.00.00 ACTIVO" o "3.0.00.00 ACTIVO CORRIENTE"), en
    `CAT_GASTOS`, `CAT_RECARGOS`, `CAT_DESCUENTOS` y `GASTOS`. Los ABM de esas categorías ofrecen todo el plan,
    no solo las imputables.
- **Descripción de cada entidad**: `DESCRIPCION`, o `CATEGORIA` en `CAT_DESCUENTOS`, `CAT_RECARGOS` y
  `CAT_GASTOS`.
- **Plan de cuentas**: 381 cuentas, jerarquía por `COD_CUENTA_PADRE`. `CODIGO_JERARQUICO` se repite entre
  hermanas.

### Asignaciones a cuentas no imputables (consecuencia de V3)

El 2026-10-26, en DESARROLLO, 16 asignaciones apuntan a cuentas con `DE_MOVIMIENTO = 0`. Se listaron con la
misma CTE, `LEFT JOIN` y `WHERE` del SP, con los parámetros en NULL:

| Tabla | Entidad (`COD_ENTIDAD`) | Roles | Cuenta |
|---|---|---|---|
| `CAT_DESCUENTOS` | DESCUENTO CRM 15% (1073741840) | `VENTA_DEBE` | 1671 · 4.5.05.00 ACTIVOS INTANGIBLES |
| `CAT_GASTOS` | PRUEBA 6335 MORA EXENTO (1073741834) | `COMPRA_2`, `COMPRA_3`, `VENTA_3`, `VENTA_4`, `VENTA_HABER` | 1652 · 4.0.00.00 ACTIVO |
| `CAT_GASTOS` | prueba (1073741830) | `COMPRA_2`, `COMPRA_3`, `VENTA_3`, `VENTA_4`, `VENTA_HABER` | 1652 · 4.0.00.00 ACTIVO |
| `CAT_RECARGOS` | CATEGORIA PRUEBA (4) | `COMPRA_3`, `VENTA_4` | 1653 · 3.0.00.00 ACTIVO CORRIENTE |
| `CAT_RECARGOS` | CATEGORIA PRUEBA (4) | `VENTA_HABER` | 1652 · 4.0.00.00 ACTIVO |
| `GASTOS` | PRUEBA 6335 INTERESES DE MORA EXENTO (1073741839) | `IVA_GASTO` | 1653 · 3.0.00.00 ACTIVO CORRIENTE |
| `GASTOS` | prueba 123 (1073741833) | `IVA_GASTO` | 1653 · 3.0.00.00 ACTIVO CORRIENTE |

- En DESARROLLO son casi todas datos de prueba. Solo "DESCUENTO CRM 15%" parece una categoría real.
- **Siguen apareciendo**: el `WHERE` del SP no filtra por `DE_MOVIMIENTO`. Las 16 salen sin filtros, y con el
  filtro de tabla o de entidad (se verificó fila por fila que pasan los dos). Solo dejan de verse si se filtra
  por cuenta, porque el selector no ofrece esas cuentas (1652, 1653 y 1671 no son imputables).
- **Después del pase:**
  - verificar si hay asignaciones así en la base del cliente (task 5.5);
  - confirmar con el responsable funcional si alcanza con el selector de imputables o si hace falta poder buscar
    también por esas cuentas (consulta 4 de `docs/changes/amo-consulta-afectacion-cuentas-contables-consultas.md`).

### Evidencia sobre las `*_VENTA_DEBE_TRAS` / `*_VENTA_HABER_TRAS` (excluidas, V1)

Con esta evidencia, el desarrollador decidió excluirlas el 2026-10-26. Son cuentas de fondos
(`CUENTAS_FONDOS`), no del plan contable `CUENTAS`:

1. **Relaciones**: 8 de las 10 tienen FK a `CUENTAS_FONDOS`; en `ARTICULOS` y `CAT_RECARGOS`, la de
   `*_VENTA_DEBE_TRAS` está duplicada. Las 2 restantes (`ARTICULOS.COD_CUENTA_VENTA_HABER_TRAS` y
   `CAT_RECARGOS.COD_CUENTA_VENTA_HABER_TRAS`) no tienen FK. Ninguna tiene FK a `CUENTAS`.
2. **Carga en los ABM JK3** (`PROCESOS_SISTEMAS_CONTROLES`, última versión de cada control):
   - En `abm/articulos`, `abm/alicuotas`, `abm/cat_descuentos`, `abm/cat_gastos` y `abm/cat_recargos`, las
     `*_TRAS` se eligen de `CUENTAS_FONDOS`, `PROC_GET_CUENTAS_FONDOS` o `PROC_GET_CUENTA_FONDO_IMP_CONT` (sobre
     `CUENTAS_FONDOS_IMPUTABLES`).
   - En esos mismos ABM, las demás columnas de cuenta se eligen de `CUENTAS`, `PROC_GET_CUENTAS` o
     `PROC_GET_CUENTASAGRUPADAS`.
3. **Uso funcional**:
   - `PROC_DAR_ASIENTO_TRASLADO` devuelve las `*_TRAS` de artículos, alícuotas y categorías.
   - `PROC_GEN_MOV_FONDOS_ASOC_VTA_SC` las graba en `DET_MOVIMIENTOS_FONDOS.COD_CUENTA` de un movimiento de
     fondos "TRAS. MOV.".
   - La FK de `DET_MOVIMIENTOS_FONDOS.COD_CUENTA` es a `CUENTAS_FONDOS`.
   - La cuenta contable que termina afectada es la `COD_CUENTA_CONTABLE` de ese fondo, no el valor de la
     columna.
4. **Datos en DESARROLLO**: de los 8 valores cargados, 6 existen solo en `CUENTAS_FONDOS`. El de `CAT_RECARGOS`
   (1073741830, en debe y haber) existe en los dos planes y significa cosas distintas:
   - en `CUENTAS_FONDOS`: "RETIRO DIRECTOR SR DAGLIO", cuya contable es la 1073742074;
   - en `CUENTAS`: "9.1.54.00 Reserva Legal GND".

   Cruzado contra `CUENTAS`, como pide la tarea, el listado muestra una cuenta contable equivocada.

## Goals / Non-Goals

**Goals:**
- Cumplir la tarea tal cual, dejando a la vista los puntos donde el análisis contradice lo que asume.
- Un solo SP de listado, con un contrato limpio para la grilla, el Excel y el reporte de RGOMEZ.

**Non-Goals:**
- Resolver las validaciones pendientes por cuenta propia.
- Árbol visual, filtro por subcuentas, filtro de bajas: ninguno está en la tarea.
- Cambiar `PROC_GET_CUENTAS`, `PROC_GET_ARBOL_CUENTAS` u otro objeto existente.

## Decisions

### D1 — Un SP público con una CTE de asignaciones unidas con `UNION ALL`
`PROC_LIST_AFECTACION_CUENTAS` arma la CTE `ASIGNACIONES`: un `SELECT` por columna incluida (53), cada uno con
`WHERE <columna> IS NOT NULL`, unidos con `UNION ALL`. Después hace `LEFT JOIN CUENTAS` y aplica los tres
filtros.

- Agregar o quitar una columna es tocar una o dos líneas. Así se sacaron las 10 `*_TRAS` (V1).
- Se probó el SELECT completo con `query_database`, con los parámetros reemplazados por literales: compila y da
  los volúmenes de Context.
- `TABLA` y `ROL_CUENTA` salen con `TRIM`, porque los literales de la unión salen como `CHAR` con espacios a la
  derecha.
- **Límite de Firebird:** 256 contextos por consulta. La CTE tiene 53 ramas y el `SELECT` final la referencia
  una sola vez (unos 54 contextos con el `JOIN`). Referenciarla varias veces en la misma consulta puede
  superarlo: con 63 ramas y cuatro referencias falló con "Too many Contexts".
- **Control del SELECT (2026-10-26, `query_database` sobre la CTE completa):**
  - *El JOIN no multiplica filas:* 4.859 asignaciones antes y después del `LEFT JOIN CUENTAS` (es por PK), y
    4.859 claves distintas `TABLA|COD_ENTIDAD|ROL_CUENTA`. Cada rama lee una tabla por su PK y aporta una sola
    columna. Con 63 ramas daba 4.867 / 4.867.
  - *Cuentas sin correspondencia:* 0 filas sin las `_TRAS` (eran 6, todas `_TRAS`).
  - *Filtro por cuenta:* la cuenta 1719 da 25 filas (22 de `ARTICULOS`, 2 de `CONCEPTOS_COMPRAS`, 1 de
    `CUENTAS_FONDOS`), las mismas que un conteo independiente columna por columna.
  - *Filtro por tabla:* `TABLA = CAST('ARTICULOS' AS VARCHAR(31))` da 3.551; la comparación ignora los espacios
    del `CHAR`.
  - *Filtro por entidad:* `CONTAINING 'cuota'` (minúsculas) trae 8 filas, de artículos cuya descripción tiene
    "CUOTA".
- *Alternativas descartadas:*
  - "Despivotear" con `CROSS JOIN` y `DECODE`: esconde el mapeo rol → columna.
  - `EXECUTE STATEMENT` armado desde `RDB$RELATION_FIELDS`: metería sin querer columnas NIF y de fondos.
  - Una vista: el acceso va vía SP.

### D2 — Contrato de salida: las siete columnas de la tarea, sin `RESULTADO` / `MENSAJE_ERROR`
| Columna de la tarea | Salida del SP | Tipo |
|---|---|---|
| `TABLA` | `TABLA` | `VARCHAR(31)` |
| `COD_ENTIDAD` | `COD_ENTIDAD` | `VARCHAR(50)` (por `COD_ARTICULO`) |
| `ENTIDAD` | `ENTIDAD` | `VARCHAR(100)` |
| `ROL_CUENTA` | `ROL_CUENTA` | `VARCHAR(31)` |
| `COD_CUENTA` | `COD_CUENTA` | `INTEGER` |
| `CODIGO_JERARQUICO` | `CODIGO_JERARQUICO` | `VARCHAR(50)` |
| `DESCRIPCION_CUENTA` | `DESCRIPCION_CUENTA` | `VARCHAR(50)` |

Los parámetros son los que pide la tarea, todos opcionales: `P_COD_CUENTA INTEGER`, `P_TABLA VARCHAR(31)` y
`P_ENTIDAD VARCHAR(100)`.

**Sin `RESULTADO` / `MENSAJE_ERROR`.** Es un apartamiento de `firebird-conventions`, que pide el contrato en
todo SP que invoca la app. Se justifica así:

- **El SP no tiene nada que validar.** Los tres filtros son opcionales. Una tabla o cuenta inexistente
  simplemente da cero filas: la lista de tablas es fija y la cuenta sale de un selector.
- **`WebapiJKMT.exportar` vuelve a ejecutar el SP en el servidor y exporta todas sus columnas de salida.** Con
  el contrato, el Excel traería `RESULTADO` y `MENSAJE_ERROR` en cada fila. `_ocultarCod_` y `_mapTitulo_` no
  tienen documentación ni fuente del servidor, y ningún formulario las usa.
- **La práctica real del repo acompaña.** En DESARROLLO hay 34 `PROC_LIST_*` con webservice: 24 no tienen el
  contrato. Los 10 que sí lo tienen validan un dato obligatorio, en general fechas (p. ej.
  `PROC_LIST_SALDOS_PASIVOS_CORTE`, `PROC_LIST_EGRESOS_MOTIVO`). Del mismo equipo, `PROC_LIST_TIPOS_COMP_EGRESOS`
  y `PROC_LIST_HIST_REASIG_SALDOS` tampoco lo tienen.
- **El reporte de RGOMEZ recibe un contrato sin columnas técnicas.**

Es la validación V5.

### D3 — Filtros
- `P_COD_CUENTA`: igualdad exacta, sin subcuentas (V3).
- `P_TABLA`: `UPPER(TRIM())`.
- `P_ENTIDAD`: `TRIM` y `CONTAINING`, sin distinguir mayúsculas.

Los textos vacíos valen como nulos. No se filtran bajas (V2).

### D4 — Columnas sin FK: `LEFT JOIN` y descripción marcadora
Como pide la tarea, todas las columnas se cruzan contra `CUENTAS` con `LEFT JOIN`. Si el valor no existe en el
plan, `DESCRIPCION_CUENTA` = `(No existe en el plan de cuentas)` y `CODIGO_JERARQUICO` viene nulo. Es la
"validación con datos" que pide la tarea, hecha visible en el listado. Las `*_TRAS`, que eran las que no
coincidían, quedaron excluidas (V1); hoy el caso aplica a `COMPRA_4`, `*_ING_DIF` y `FIJA_DESCUENTO`.

La marca se decide con `IIF(C.COD_CUENTA IS NULL, ...)`, por la ausencia de la fila en `CUENTAS`, y no con
`COALESCE(C.DESCRIPCION, ...)`. Hoy ninguna de las 381 cuentas tiene `DESCRIPCION` nula, pero la columna lo
admite, y una cuenta existente sin descripción no tiene que pasar por inexistente.

### D5 — Formulario y controles (según `abm/informe_egresos_motivo`, 111741713, y las preferencias del repo)
- **Formulario**: `abm/consulta_afectacion_cuentas`, plantilla 1, sin `NOMBRE_TABLA`. Categoría, subcategoría
  y módulo según V6.
- **`CUENTA`**: SELECT AJAX (17, CTRL-01). Solo cuentas imputables, filtro exacto (V3).
  - `DATASET` = `SELECT * FROM PROC_GET_CUENTAS_IMPUTABLES(NULL)`. El SP ya existe, lee la vista
    `CUENTAS_IMPUTABLES` (las 334 cuentas con `DE_MOVIMIENTO = 1`) y ordena por `DESCRIPCION`. Con `NULL` no
    filtra por texto; la búsqueda la hace el SELECT AJAX.
  - `CAMPO_CLAVE_DATASET` = `COD_CUENTA`, `CAMPO_DESC_DATASET` = `CODIGO_DESCRIPCION`, como los combos de cuentas
    de `amo-cuentas-fondos-combos-codigo-descripcion`. Así se busca por código o por nombre.
  - Las cuatro propiedades de dataset se pasan juntas: una no pasada queda en NULL.
- **`TABLA`**: SELECT (15) con "Todas" y las nueve tablas, cargadas en `onLoad`. Es la excepción de CTRL-01:
  lista fija y corta.
- **`ENTIDAD`**: INPUT TEXT (1).
- **`BTN_BUSCAR` y `BTN_EXPORTAR`**: botón (25), como en 111741713.
- **`GRILLA_AFECTACION`**: SELGRID (20, GRID-01). Seis columnas INPUT TEXT (1), en el orden del mockup:

  | Campo | Título |
  |---|---|
  | `TABLA` | Tabla |
  | `COD_ENTIDAD` | Cód. entidad |
  | `ENTIDAD` | Entidad |
  | `ROL_CUENTA` | Rol cuenta |
  | `CODIGO_JERARQUICO` | Cód. jerárquico |
  | `DESCRIPCION_CUENTA` | Cuenta |

  No hay columnas numéricas con formato. `COD_CUENTA` no se muestra, porque el mockup no la tiene, pero sí sale
  en el Excel.
- Anchos solo con `RESPONSIVE`. Layout del mockup: fila 1 con Cuenta y Tabla; fila 2 con Entidad y los botones;
  debajo, la grilla.

### D6 — Eventos
- `SCRIPTS` (`crear_evento_formulario`, tipo 1030) con:
  - variables `ultimosFiltros` y `ultimaCantidad`;
  - `limpiarResultado`;
  - `armarFiltros`: omite los vacíos (`undefined`, convención de webservices);
  - `buscarAfectacion`: `WebserviceJKMT.Ejecutar('PROC_LIST_AFECTACION_CUENTAS', ...)` y
    `FuncionesGrillas.llenarGrilla`. Sin filas o con error, `BSAlert`. Si hay filas, guarda la copia de los
    filtros;
  - `exportarExcel`: ver D7.
- `onLoad`: carga las opciones de `TABLA`.
- `click` (evento 2, el que admite el botón 25 en `relaciones_controles`) de `BTN_BUSCAR` y `BTN_EXPORTAR`, con
  `crear_evento_control`. Cada uno solo llama a su función.

### D7 — Excel con `WebapiJKMT.exportar`
La tarea lo pide así. `exportarExcel` llama a:

```js
WebapiJKMT.exportar('PROC_LIST_AFECTACION_CUENTAS', <copia de ultimosFiltros>,
  { _nombreArchivo_: 'Afectacion de cuentas contables' }, ok, error)
```

- **Respeta los filtros**: se envían los de la última búsqueda con filas, no los controles en ese momento.
- **Sin columnas técnicas**: el servidor exporta las columnas de salida del SP, que son las siete del contrato
  (D2).
- **Siempre se pasa `callbackError`**: sin él, `exportar` llama a `armarExcel` sin `this.` y tira
  ReferenceError.
- **Sin una búsqueda con filas**: `BSAlert` y no se llama al servidor.
- **Runtime sin `exportar`**: antes de llamar se controla `typeof WebapiJKMT.exportar`. Si no es una función,
  avisa con `BSAlert` que la exportación todavía no está disponible en el servidor. Así no aparece el error de JS
  "is not a function" que se vio en saldos pasivos. Es un control, no una exportación alternativa (V4).
- **Títulos del Excel**: serán los nombres de columna del SP (`TABLA`, `COD_ENTIDAD`…). No hay forma documentada
  de mapearlos.
- **Disponibilidad**: ver V4.

## Validaciones pendientes

Las consultas listas para enviar a cada responsable están en
`docs/changes/amo-consulta-afectacion-cuentas-contables-consultas.md`. El agente no las envía.

Solo se aplica lo que está resuelto. V5 tiene conformidad provisoria, así que el DDL pasa a revisión del
desarrollador. V4 se cierra antes de probar el Excel.

| # | Punto | Estado (2026-10-26) | Propuesta | Quién valida |
|---|---|---|---|---|
| V1 | `*_TRAS` | **Resuelto: se excluyen** (decisión del desarrollador). Aplicado en el script | — | — |
| V2 | Entidades dadas de baja | **Resuelto**: se listan todas (decisión del desarrollador) | — | — |
| V3 | Filtro por cuenta | **Resuelto: solo cuentas imputables, coincidencia exacta** (decisión del desarrollador). Aplicado en `CUENTA` | — | — |
| V4 | `WebapiJKMT.exportar` | Pendiente. No está publicado en DESARROLLO | Usarlo cuando se publique; sin alternativa hasta saber la convención | Responsable del runtime (consulta 3) |
| V5 | Contrato del SP (siete columnas, sin `RESULTADO`/`MENSAJE_ERROR`) | **Conformidad provisoria** (RGOMEZ): todavía no empezó el reporte; avisará si necesita otra columna | Avanzar con las siete, sin agregar por anticipado | RGOMEZ, cuando desarrolle el reporte (task 5.6) |
| V6 | Categoría, subcategoría y módulo | **Aprobado** (desarrollador, 2026-10-26) | 415 "Listados", subcategoría "Cuentas", módulo Contabilidad | — |

Detalle:

- **V1.** Evidencia en Context. Se eligió excluirlas (opción a, la recomendada). Se sacaron 10 ramas de la CTE
  y el contrato no cambió. Las opciones descartadas eran dejarlas (salían "(No existe en el plan de cuentas)" o
  con una cuenta equivocada) o traducirlas a la contable del fondo (una regla nueva).
- **V3.** El selector ofrece solo las 334 cuentas imputables y el SP filtra por igualdad. Así nunca se elige un
  rubro que dejaría la grilla vacía, y no hace falta recorrer subcuentas.
  - Consecuencia: las 16 asignaciones que apuntan a cuentas no imputables (Context) se ven sin filtro de
    cuenta, pero no se pueden buscar por esa cuenta.
  - Al excluir las `*_TRAS` desaparece también el caso de un fondo cuyo número coincide con una cuenta contable
    (1073741830).
- **V4. Cómo se publica.** `exportar` vive en el JS del runtime web, no en el formulario. Lo verificado el
  2026-10-26 con Playwright en DESARROLLO:
  - `http://telemedicina.jakemate.net:7950/js/cWebapiJKMT.js?nocache=5` tiene Last-Modified del 04/09/2025 y
    7.075 bytes. Solo trae `llamada` y `capturarDebug`, sin `exportar` ni `GenerarExcel`.
  - La versión con `exportar` (10.969 bytes) es la que proyecta el ADA VFS en `api/` de cada formulario
    (`C:\Jakemate\ADA_VFS\Resources\api\cWebapiJKMT.js`). Que esté en el VFS no significa que esté publicada.
  - El servidor (`Export/GenerarExcel`) es la API de cada instancia (`:7951/api` en DESARROLLO). En Plenitud
    existe, pero necesita la carpeta `temp` en `FilesConfig.FolderAttachments`.

  Para que funcione, cada servidor necesita las dos cosas: el JS del runtime publicado y la API con el
  controlador y la carpeta configurados. Diagnóstico completo del 2026-10-26, pedido por el desarrollador (sin
  cambios en archivos compartidos): `docs/changes/amo-consulta-afectacion-cuentas-contables-diagnostico-exportar.md`.
  - `GET :7951/api/Export/GenerarExcel` da 404 igual que una ruta inexistente: probablemente falta el controlador
    en la API de DESARROLLO.
  - El `cWebapiJKMT.js` del VFS cambia además el manejo de errores de `cLlamadaWebapiJKMT`, que usan todas las
    llamadas de la instancia.
  - El `api/` del VFS no está alineado con lo publicado (11 de 14 archivos difieren, algunos publicados son más
    nuevos).
  - Recomendación: que publiquen el runtime y la API sus responsables; no copiar el archivo del VFS. El procedimiento para verificarlo en el cliente está en la consulta 3.
  Ya hay formularios que lo usan (`abm/consulta_saldos`, `abm/mayor_contabilidad`, `abm/consulta_saldos_pasivos`,
  `abm/consulta_reasignaciones_saldos`), y en DESARROLLO su Excel tampoco funciona. Por otro lado,
  `abm/informe_egresos_motivo`, del 2026-10-20, usa `XLSX` en el navegador. Hay dos patrones vigentes: por eso se
  pregunta cuál es la convención, en vez de implementar la alternativa.
- **V5.** No existe todavía un reporte JK3 de esta consulta (`listar_reportes` con filtro "afectacion": 0).
  RGOMEZ dio una conformidad provisoria el 2026-10-26: no es una validación definitiva del reporte. Si después
  necesita algo más, se agrega con un cambio del SP que ya va a existir (`CREATE OR ALTER`, con respaldo en
  `rollback/`).
- **V6.** 415 es la categoría "Listados" (791 formularios). Ahí están el "Plan de cuentas" (100841388), "Listado
  Plan de Cuentas WEB" y "Saldos de Cuentas", con subcategoría "Cuentas" y módulo Contabilidad, igual que el
  Informe de Egresos con Motivo y el Informe Control Contable Módulos.
  - *Alternativa:* 421 "Consultas" (43 formularios, p. ej. `abm/consulta_saldos_pasivos`). Es menos usada para
    lo contable.
  - Los ABM de las entidades consultadas están en 413 "Herramientas" (alícuotas, cuentas contables) y 414
    "Archivo" (artículos, categorías). No corresponden a un listado.
  - La tool `listar_categorias_proceso` falla en DESARROLLO (no existe el procedure `disCatProcesosJK3`); se
    consultó `CAT_PROCESOS` con `query_database`.

## Risks / Trade-offs

- [Asignaciones a cuentas no imputables (16 en DESARROLLO): no se pueden buscar con el filtro de cuenta] → Se
  ven sin filtro y con el filtro de tabla o entidad. Es consecuencia de V3. Si el cliente necesita buscarlas, se
  evalúa en otro change.
- [Sin `exportar` publicado, el botón Excel no exporta] → `exportarExcel` avisa con `BSAlert` en vez de tirar
  "is not a function". La task 5.3 queda abierta hasta que se resuelva V4.
- [Las cuatro columnas sin FK no tienen datos en DESARROLLO] → Se revisan con datos del cliente tras el pase
  (task 5.5).
- [El reporte depende del contrato] → V5 antes del DDL. Un cambio posterior se le avisa a RGOMEZ.
- [Columnas `COD_CUENTA_*` nuevas no aparecen solas] → Es a propósito (D1).

## Migration Plan

1. V1, V2, V3 y V6 resueltos; V5 con conformidad provisoria. El script pasa a revisión del desarrollador.
2. Aplicar el script en DESARROLLO (flujo de `jkmate-apply`, con confirmación). Es un objeto nuevo: el inverso
   es `DROP PROCEDURE PROC_LIST_AFECTACION_CUENTAS`, en el encabezado. **Hecho el 2026-10-26** (manual):
   `aplicados/20261026-01-proc-list-afectacion-cuentas.sql`.
3. Crear el formulario, el webservice, los controles y los eventos, y compilar.
4. Pase a la base del cliente: correr `aplicados/<fecha>-01-proc-list-afectacion-cuentas.sql`, llevar el
   formulario, verificar el webservice y verificar `exportar` en ese runtime (V4).
