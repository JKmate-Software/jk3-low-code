## Purpose

Emitir, a una fecha de corte, el cuadro de evolución de bienes de uso y depreciación acumulada por subgrupo
(anexo contable de activo fijo), separar los bienes con datos de baja inconsistentes para revisarlos y
exportar ambos a Excel.

## ADDED Requirements

### Requirement: Fecha de corte y período del año
El formulario `evolucion_bienes_uso` SHALL pedir una fecha de corte en `txtFechaCorte`, con valor inicial el
31/12 del año anterior al actual. `PROC_LIST_EVOLUCION_BIENES_USO` SHALL tomar como año el de la fecha de
corte: el saldo inicial es al 31/12 del año anterior a ese año y el movimiento del año va del 01/01 de ese año
a la fecha de corte inclusive. Cualquier fecha de corte (de este año o de años anteriores) MUST ser válida.

#### Scenario: Valor inicial al abrir
- **WHEN** el usuario abre el formulario el 09/12/2026
- **THEN** `txtFechaCorte` muestra 31/12/2025

#### Scenario: Corte a mitad de año
- **WHEN** el usuario consulta con fecha de corte 30/06/2026
- **THEN** el saldo inicial es al 31/12/2025 y las altas, retiros y depreciación del año son los del
  01/01/2026 al 30/06/2026

#### Scenario: Fecha de corte vacía
- **WHEN** el usuario pulsa `btnConsultar` o `btnExcel` sin fecha de corte
- **THEN** se muestra "Ingrese la fecha de corte." y no se llama al webservice

### Requirement: Bienes incluidos en el cuadro
`PROC_LIST_EVOLUCION_BIENES_USO` SHALL incluir en el cuadro (`SECCION` 1) todo bien de `BIENES_USO` con
`FECHA_ALTA` menor o igual a la fecha de corte, salvo los retirados antes del año y los que van a revisión.
Un bien se considera retirado en una fecha solo si no está en estado ACTIVO (2) ni GASTO (4) y tiene
`FECHA_BAJA`. Los bienes en estado GASTO MUST incluirse.

#### Scenario: Bien retirado en un año anterior
- **WHEN** un bien en estado BAJA tiene `FECHA_BAJA` anterior al 01/01 del año de corte
- **THEN** no aparece en el reporte

#### Scenario: Bien retirado en el año
- **WHEN** un bien en estado BAJA tiene `FECHA_BAJA` entre el 01/01 del año de corte y la fecha de corte
- **THEN** aparece en el cuadro con su retiro de valor de origen y de depreciación

#### Scenario: Bien retirado después del corte
- **WHEN** un bien en estado BAJA tiene `FECHA_BAJA` posterior a la fecha de corte
- **THEN** aparece en el cuadro como vigente al corte, sin retiro

#### Scenario: Bien dado de alta después del corte
- **WHEN** un bien tiene `FECHA_ALTA` posterior a la fecha de corte
- **THEN** no aparece en el reporte

#### Scenario: Bien en estado GASTO
- **WHEN** un bien está en estado GASTO y su `FECHA_ALTA` es anterior o igual al corte
- **THEN** aparece en el cuadro como un bien vigente

### Requirement: Columnas del cuadro
Por cada bien, `PROC_LIST_EVOLUCION_BIENES_USO` SHALL devolver subgrupo, código, descripción, estado, fecha
de alta, fecha de baja y vida útil, y estos importes, con V = `ARTICULOS.PRECIO_COMPRA` del bien:
- `ORIGEN_INICIAL`: V si `FECHA_ALTA` es anterior al 01/01 del año; si no, 0.
- `ORIGEN_ALTAS`: V si `FECHA_ALTA` está en el año (hasta el corte); si no, 0.
- `ORIGEN_RETIROS`: V si el bien se retiró en el año; si no, 0.
- `ORIGEN_CORTE` = `ORIGEN_INICIAL` + `ORIGEN_ALTAS` - `ORIGEN_RETIROS`.
- `DEP_INICIAL`: suma de `BIENES_USO_DEPRECIACIONES.MONTO` con fecha hasta el 31/12 del año anterior.
- `DEP_ANIO`: suma de `MONTO` con fecha entre el 01/01 del año y el corte.
- `DEP_RETIROS`: si el bien se retiró en el año, `DEP_INICIAL` + `DEP_ANIO`; si no, 0.
- `DEP_CORTE` = `DEP_INICIAL` + `DEP_ANIO` - `DEP_RETIROS`.
- `VALOR_NETO` = `ORIGEN_CORTE` - `DEP_CORTE`.

#### Scenario: Bien comprado antes del año, vigente
- **WHEN** un bien activo con V = 1000, alta en 2024, tiene depreciaciones por 200 hasta el 31/12/2025 y por
  150 en 2026, y el corte es 30/11/2026
- **THEN** `ORIGEN_INICIAL` 1000, `ORIGEN_ALTAS` 0, `ORIGEN_RETIROS` 0, `ORIGEN_CORTE` 1000, `DEP_INICIAL`
  200, `DEP_ANIO` 150, `DEP_RETIROS` 0, `DEP_CORTE` 350 y `VALOR_NETO` 650

#### Scenario: Bien comprado en el año
- **WHEN** un bien activo con V = 500 tiene alta el 10/03/2026 y el corte es 30/11/2026
- **THEN** `ORIGEN_INICIAL` 0, `ORIGEN_ALTAS` 500 y `ORIGEN_CORTE` 500

#### Scenario: Bien retirado en el año
- **WHEN** un bien con V = 1000, alta en 2023, dado de baja el 15/05/2026, tiene depreciaciones por 400 hasta
  el 31/12/2025 y por 50 en 2026, y el corte es 30/11/2026
- **THEN** `ORIGEN_RETIROS` 1000, `ORIGEN_CORTE` 0, `DEP_RETIROS` 450, `DEP_CORTE` 0 y `VALOR_NETO` 0

### Requirement: Agrupación por subgrupo con subtotales
El cuadro SHALL ordenarse por subgrupo (`SUBGRUPOS.DESCRIPCION` del artículo; "Sin subgrupo" si no tiene) y,
dentro del subgrupo, por código de bien. Después de los bienes de cada subgrupo, el SP SHALL devolver una
fila de subtotal (`TIPO_FILA` 'S') con la suma de cada importe y, al final del cuadro, una fila de total
general (`TIPO_FILA` 'T'). Las filas de bien llevan `TIPO_FILA` 'D'.

#### Scenario: Subtotales y total
- **WHEN** el cuadro tiene bienes de dos subgrupos
- **THEN** `GRILLA_EVOLUCION` muestra los bienes del primer subgrupo, su subtotal, los del segundo, su
  subtotal y una fila de total general, y cada subtotal es la suma de las filas de su subgrupo

### Requirement: Bienes a revisar
`PROC_LIST_EVOLUCION_BIENES_USO` SHALL devolver aparte (`SECCION` 2, sin sumarlos en subtotales ni total)
los bienes con alta hasta el corte que cumplan alguna de estas condiciones, con su motivo en
`MOTIVO_REVISION`:
- Estado BAJA sin `FECHA_BAJA` y con depreciaciones en el año: "Baja sin fecha de baja con depreciación en el
  año".
- Estado ACTIVO o GASTO con `FECHA_BAJA` cargada: "Activo con fecha de baja cargada".
- V nulo o 0, en un bien que iría al cuadro: "Sin valor de compra".
Los bienes en estado BAJA sin `FECHA_BAJA` y sin depreciaciones en el año MUST excluirse (se toman como
retirados antes del año). En la sección a revisar, los importes se calculan como si el bien estuviera vigente
al corte. El formulario SHALL mostrarlos en `GRILLA_REVISAR`.

#### Scenario: Baja sin fecha depreciada en el año
- **WHEN** un bien en estado BAJA sin `FECHA_BAJA` tiene una depreciación con fecha en el año de corte
- **THEN** aparece en `GRILLA_REVISAR` con motivo "Baja sin fecha de baja con depreciación en el año" y no en
  `GRILLA_EVOLUCION`

#### Scenario: Baja sin fecha antigua
- **WHEN** un bien en estado BAJA sin `FECHA_BAJA` no tiene depreciaciones en el año de corte
- **THEN** no aparece en el reporte

#### Scenario: Activo con fecha de baja
- **WHEN** un bien en estado ACTIVO tiene `FECHA_BAJA` cargada
- **THEN** aparece en `GRILLA_REVISAR` con motivo "Activo con fecha de baja cargada" y no en
  `GRILLA_EVOLUCION`

#### Scenario: Bien sin valor de compra
- **WHEN** un bien activo tiene `PRECIO_COMPRA` 0 o nulo
- **THEN** aparece en `GRILLA_REVISAR` con motivo "Sin valor de compra"

### Requirement: Exportación a Excel
`btnExcel` SHALL descargar `evolucion_bienes_uso_<AAAAMMDD>.xlsx` (fecha de corte) con dos hojas: "Evolucion"
con las filas del cuadro (bienes, subtotales y total) y "A revisar" con los bienes a revisar y su motivo, con
encabezados en español y los importes como números.

#### Scenario: Descarga con datos
- **WHEN** el usuario pulsa `btnExcel` con fecha de corte 31/12/2025 y hay bienes en el cuadro
- **THEN** se descarga `evolucion_bienes_uso_20251231.xlsx` con las hojas "Evolucion" y "A revisar", y las
  columnas de importe suman en Excel

#### Scenario: Sin datos
- **WHEN** no hay bienes en el cuadro ni a revisar para la fecha de corte
- **THEN** se muestra "No hay bienes de uso para la fecha de corte." y no se descarga nada

### Requirement: Errores visibles
Si el webservice falla o el SP devuelve `RESULTADO` distinto de 1, el formulario SHALL mostrar el error con
`BSAlert` (el `MENSAJE_ERROR` del SP o el detalle del fallo) y no SHALL llenar las grillas ni descargar nada.

#### Scenario: Falla del webservice
- **WHEN** la llamada a `PROC_LIST_EVOLUCION_BIENES_USO` falla
- **THEN** se muestra un `BSAlert` con el detalle del error y las grillas quedan vacías
