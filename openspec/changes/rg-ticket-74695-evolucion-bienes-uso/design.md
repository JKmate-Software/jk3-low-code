## Context

Ver proposal.md (Why) y la validación `docs/explorations/74695-reporte-depreciaciones-validacion.md`.
Estado actual relevante:

- No hay en JK3 un reporte ni un SP de evolución de bienes de uso. Hay `PROC_GET_SUBGRUPOS_BIENES_USO`
  (subgrupos de la agrupación "Bienes de uso") y `PROC_GET_BIENES_USO`; ninguno resuelve el cuadro.
- Modelo: `BIENES_USO` (`COD_BIEN_USO` = `ARTICULOS.COD_ARTICULO`, `FECHA_ALTA`, `FECHA_BAJA`, `VIDA_UTIL`,
  `COD_ESTADO_BIEN_USO`), `BIENES_USO_DEPRECIACIONES` (PK `COD_BIEN_USO` + `FECHA`, `MONTO`),
  `ARTICULOS.PRECIO_COMPRA` (NUMERIC 18,2) y `ARTICULOS.COD_SUBGRUPO` → `SUBGRUPOS.DESCRIPCION`.
- `ESTADOS_BIENES_USO` no es igual en todas las bases: en Honduras 2 ACTIVO, 3 BAJA, 4 GASTO; en DESARROLLO
  el 4 es "BAJAS".
- DESARROLLO tiene 884 bienes y **ninguna depreciación**: los importes de depreciación solo se pueden validar
  en `honduras-nueva-test` (81.722 depreciaciones, última 2026-10-01).
- Respuestas del cliente (msj 26930): cortes de años anteriores sí; inconsistentes aparte; valor neto sí;
  GASTO se incluye.

## Goals / Non-Goals

**Goals:**
- Toda la lógica de clasificación, importes, subtotales y total en un único SP (BD-01); el JS solo pide,
  reparte las filas en dos grillas y exporta.
- Los totales del cuadro cuadran fila a fila: subtotales = suma de sus bienes, total = suma de subtotales.

**Non-Goals:**
- Corregir los datos de bajas del cliente (fechas faltantes, activos con fecha de baja). El reporte solo los
  expone.
- Depreciación NIF (`BIENES_USO_DEPRECIACIONES_NIF` está vacía en Honduras).
- Reporte Stimulsoft/PDF: la salida es la grilla y el Excel.
- Filtros adicionales (subgrupo, estado, sucursal): no los pidió el cliente.

## Decisions

### D1. Formulario nuevo no ABM `evolucion_bienes_uso`
Se crea con `jkmate-form-catalogo` (`crear_formulario`), título "Evolución de bienes de uso". El módulo y la
categoría se eligen al crearlo con `listar_modulos_disponibles` / `listar_categorias_proceso`, buscando dónde
están los formularios de bienes de uso (contabilidad); si no es evidente, se pregunta al desarrollador.
Alternativa descartada: agregar el cuadro a un formulario existente de bienes de uso: no hay uno montado y
el cuadro es una consulta independiente.

### D2. Un solo SP con `SECCION`, `TIPO_FILA` y `ORDEN`
`PROC_LIST_EVOLUCION_BIENES_USO(P_FECHA_CORTE)` devuelve en una sola llamada el cuadro (`SECCION` 1, filas
'D'/'S'/'T') y los bienes a revisar (`SECCION` 2, filas 'D' con `MOTIVO_REVISION`), en el orden de `ORDEN`.
Contrato `RESULTADO`/`MENSAJE_ERROR` solo para la validación de `P_FECHA_CORTE` nula (fila única con
`RESULTADO` 0). SQL completo en `db-scripts/evolucion_bienes_uso/pendientes/proc-list-evolucion-bienes-uso.sql`.
Alternativas descartadas:
- Subtotales en el JS o con `rowGroup` de DataTables: pone lógica en el formulario y el Excel tendría que
  recalcularlos.
- Dos SPs (cuadro y revisión): duplica la clasificación, que tiene que ser una sola para que un bien no
  aparezca en las dos secciones ni en ninguna.

### D3. Clasificación por código de estado
Un bien es **retirable** si `COD_ESTADO_BIEN_USO` es 3 (BAJA) o nulo; 2 (ACTIVO) y 4 (GASTO en Honduras) son
siempre vigentes. Orden de reglas (la primera que aplica):

```
 FECHA_ALTA > corte ...................................... fuera (filtro del SELECT)
 retirable, FECHA_BAJA < 01/01 del año ................... fuera
 retirable, sin FECHA_BAJA, con depreciación en el año ... revisar "Baja sin fecha de baja con depreciación en el año"
 retirable, sin FECHA_BAJA, sin depreciación en el año ... fuera
 vigente (2/4) con FECHA_BAJA ............................ revisar "Activo con fecha de baja cargada"
 PRECIO_COMPRA 0 o nulo .................................. revisar "Sin valor de compra"
 retirable, FECHA_BAJA <= corte .......................... cuadro, con retiro
 resto (vigente, o retirable con baja posterior al corte)  cuadro, sin retiro
```

Se usa el código y no el texto de `ESTADOS_BIENES_USO.ESTADO`, igual que el resto del sistema. Riesgo de que
el 4 signifique otra cosa en otra base: ver Risks.

### D4. Importes
Valor de origen = `ARTICULOS.PRECIO_COMPRA` (mismo criterio que los análisis de los tickets 74905/74907).
Depreciación = suma de `BIENES_USO_DEPRECIACIONES.MONTO` por rango de fecha (saldo inicial hasta el 31/12 del
año anterior; del año, del 01/01 al corte). El retiro de depreciación es la acumulada hasta el corte
(inicial + del año), con lo que un bien retirado queda con depreciación al corte 0 y valor neto 0.
Alternativa descartada: acumulada hasta `FECHA_BAJA`. Solo difiere si hay depreciaciones posteriores a la
baja (3 casos en Honduras, todos activos con fecha de baja, que van a revisar) y dejaría saldo residual en
bienes ya retirados. En la sección a revisar, los importes se calculan como vigente al corte (sin retiro),
como referencia.

### D5. Bienes sin valor de compra van a revisar
Supuesto propio, no confirmado por el cliente (37 activos y 6 bajas con `PRECIO_COMPRA` 0 en Honduras): en
el cuadro aportan 0 al valor de origen y podrían tener depreciación, lo que daría valor neto negativo. Se
mandan a revisar junto con las otras inconsistencias. Revertirlo es quitar una rama del SP.

### D6. Pantalla
- `txtFechaCorte`: INPUT DATE2, valor inicial 31/12 del año anterior (en `FORM_ONLOAD`, con `moment`).
- `btnConsultar` y `btnExcel`: BUTTON. Los dos validan la fecha antes de llamar al webservice.
- `GRILLA_EVOLUCION` y `GRILLA_REVISAR`: SELGRID (GRID-01), IDs en mayúsculas, inicializadas vacías en
  `FORM_ONLOAD` con `FuncionesGrillas.llenarGrillaConPost(id, [], ...)`. Se llenan filtrando la respuesta por
  `SECCION`, sin reordenar (el orden lo da el SP).
- Columnas de `GRILLA_EVOLUCION`: Subgrupo, Código, Descripción, Estado, Fecha alta, Fecha baja, Vida útil,
  Origen al 31/12 año ant., Altas, Retiros, Origen al corte, Depreciación al 31/12 año ant., Depreciación del
  año, Depreciación retiros, Depreciación al corte, Valor neto. `GRILLA_REVISAR`: Motivo + las mismas.
  Columnas de importe INPUT TEXT con `jk_Numero` (GRID-02, CTRL-03); fechas formateadas en `ONPINTARCELDA`
  con control de vacío (EVT-03). Las filas de subtotal y total se distinguen por el texto de Descripción
  ("Subtotal ...", "Total general"), sin formato por código (EVT-01).
- Errores: `BSAlert` en `callbackError`, en `RESULTADO` distinto de 1 y con respuesta vacía ("No hay bienes de
  uso para la fecha de corte.").

### D7. Excel con SheetJS (`XLSX`), dos hojas
Mismo mecanismo que `reporte_consumo_bodega` (change `jr-tarea-7108-reporte-consumo-bodega-excel`):
`btnExcel` llama al webservice (no depende de haber consultado antes), arma las filas con encabezados en
español e importes con `Number(...)`, `XLSX.utils.json_to_sheet` por sección, hojas "Evolucion" y
"A revisar", y `XLSX.writeFile(libro, "evolucion_bienes_uso_" + AAAAMMDD + ".xlsx")`. Las fechas van como
texto DD/MM/YYYY.

## Risks / Trade-offs

- [El código de estado 4 significa "BAJAS" en DESARROLLO y "GASTO" en Honduras] → El SP lo trata como vigente
  (criterio de Honduras, el único cliente del pedido). En una base donde el 4 sea una baja, esos bienes
  aparecen como vigentes o, si tienen fecha de baja, en revisar. Se deja documentado en el encabezado del SP;
  antes de ofrecerlo a otro cliente, revisar su `ESTADOS_BIENES_USO`.
- [DESARROLLO no tiene depreciaciones] → La verificación de importes se hace en `honduras-nueva-test`: el
  desarrollador aplica el SP a mano en esa base de testing y el agente compara con `SELECT`
  (`firebird-clientes`, solo lectura). En DESARROLLO se verifica la pantalla, el Excel y el valor de origen.
- [Rendimiento: tres subconsultas por bien sobre 81 mil depreciaciones] → Usan la PK (`COD_BIEN_USO`,
  `FECHA`); con 3.745 bienes debería responder en segundos. Se mide en la verificación; si es lento, se pasa
  a un `LEFT JOIN` agrupado.
- [Bajas con fecha mal cargada] → Un bien en BAJA con `FECHA_BAJA` errónea cae en la sección equivocada sin
  aviso. Es un dato del cliente; el reporte no puede detectarlo.
- [Presupuesto de 1 h] → El alcance lo supera; queda fuera de este change, a definir internamente antes de
  implementar.

## Migration Plan

1. Aplicar `proc-list-evolucion-bienes-uso.sql` en DESARROLLO (`jkmate-apply`, con confirmación).
2. Crear formulario, webservice, controles y eventos; compilar y verificar.
3. Para Honduras: el SP y el webservice viajan con la migración del archive (ClienteFlutterMigraciones) y el
   formulario con el envío al VCS. Rollback: `DROP PROCEDURE PROC_LIST_EVOLUCION_BIENES_USO` (después de quitar
   el webservice) y dar de baja el formulario; no toca datos.

## Open Questions

- Módulo y categoría del formulario (D1): se resuelve al crearlo.
