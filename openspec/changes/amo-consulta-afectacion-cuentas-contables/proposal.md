**Tarea JKmate:** #D-6416 -- Desarrollar formulario de consulta de afectación de cuentas contables por entidad
**Ticket JKmate:** #74780 -- Arbol de desgloce de cuentas

## Why

Inmobiliaria de Cortés pidió ver qué entidades de configuración (artículos, alícuotas, conceptos, categorías,
cuentas de fondos) afectan a cada cuenta contable y, al revés, a qué cuentas apunta cada entidad. Hoy esa
información está repartida en decenas de columnas `COD_CUENTA_*` de nueve tablas y no hay forma de verla junta.

## What Changes

Alcance de la tarea #D-6416, con las decisiones del 2026-10-26 (sección siguiente):

- Formulario nuevo de solo consulta `abm/consulta_afectacion_cuentas` ("Consulta de Afectación de Cuentas
  Contables"), con una grilla plana: una fila por entidad y columna de cuenta con valor no nulo. La cuenta puede
  repetirse y no hay indentación.
- Filtros opcionales:
  - cuenta, elegida entre las cuentas imputables del plan, con coincidencia exacta;
  - tabla de origen;
  - texto de la entidad.
- Columna "Rol cuenta", que dice de qué columna sale la cuenta: la columna sin el prefijo `COD_CUENTA_` (ej.
  `COMPRA_2`, `IVA_ARTICULO`, `FIJA_DESCUENTO`).
- Botón para exportar a Excel con `WebapiJKMT.exportar`, con los filtros de la última búsqueda.
- SP nuevo de listado `PROC_LIST_AFECTACION_CUENTAS` y su webservice, con las columnas de salida que pide la
  tarea. Es también la base del reporte Stimulsoft, que es otra tarea (RGOMEZ).
- Columnas incluidas: 53 de las 63 que lista la tarea. Se excluyen las 10 `*_VENTA_DEBE_TRAS` /
  `*_VENTA_HABER_TRAS`, que son cuentas de fondos.
- Fuera de alcance, como en la tarea:
  - las columnas `*_NIF` y el plan `CUENTAS_NIF`;
  - las `*_VENTA_DEBE_TRAS` / `*_VENTA_HABER_TRAS` (decisión del 2026-10-26);
  - `ALICUOTAS.COD_CUENTA_FONDO_1`;
  - `CUENTAS_FONDOS.COD_CUENTA_PUNITORIOS`, `COD_CUENTA_REDONDEO` y `COD_CUENTA_FONDO_DEUDOR`;
  - `CONCEPTOS_FONDOS`, `MOVIMIENTOS_FONDOS_MODELOS` y las tablas de reglas condicionales;
  - asientos y movimientos reales, y la edición de la configuración;
  - el reporte Stimulsoft.

Mejoras técnicas que no cambian el alcance:

- `COD_ENTIDAD` es texto, porque `ARTICULOS.COD_ARTICULO` es `VARCHAR(50)`.
- `LEFT JOIN` contra `CUENTAS`, como pide la tarea para las columnas sin FK. Si el valor no existe en el plan,
  la fila se muestra con la cuenta "(No existe en el plan de cuentas)".

## Validaciones (DDL pendiente de confirmar)

El análisis dejó seis puntos para validar. El detalle y la evidencia están en `design.md`, sección
"Validaciones pendientes". Las consultas para cada responsable están en
`docs/changes/amo-consulta-afectacion-cuentas-contables-consultas.md`.

1. **`*_TRAS`: resuelto el 2026-10-26, se excluyen.** Son cuentas de fondos (FK a `CUENTAS_FONDOS`), igual que
   `COD_CUENTA_FONDO_1`.
2. **Entidades dadas de baja: resuelto el 2026-10-26.** Se listan todas, como pide la tarea. Son 343 de las
   4.859 asignaciones de DESARROLLO.
3. **Filtro por cuenta: resuelto el 2026-10-26.** El selector ofrece solo cuentas imputables y la búsqueda es
   por coincidencia exacta, sin subcuentas. Las asignaciones a cuentas no imputables (16 en DESARROLLO) se ven
   sin filtro de cuenta.
4. **Contrato de salida para RGOMEZ: conformidad provisoria el 2026-10-26.** Siete columnas, sin
   `RESULTADO` / `MENSAJE_ERROR` (apartamiento justificado en el design). RGOMEZ todavía no empezó el reporte; la
   compatibilidad se verifica cuando lo desarrolle (task 5.6).
5. **Excel**: `WebapiJKMT.exportar` no existe en el runtime de DESARROLLO (verificado el 2026-10-26) y no se pudo
   verificar en la base del cliente. Se pregunta cuándo se publica y si es la convención prevista.
6. **Categoría del formulario: aprobado el 2026-10-26.** 415 "Listados", subcategoría "Cuentas", módulo
   Contabilidad, como el "Plan de cuentas".

## Capabilities

### New Capabilities
- `consulta_afectacion_cuentas/afectacion-cuentas-contables`: listado de las cuentas que cada entidad de
  configuración tiene asignadas, cruzadas con el plan `CUENTAS`. Tiene filtros por cuenta, tabla y texto de
  entidad, y exportación a Excel.

### Modified Capabilities
- Ninguna.

## Impact

- **Formulario afectado**: nuevo, `JK3-ADA/Forms/111741714-consulta_afectacion_cuentas/`. Lo creó el
  desarrollador desde el IDE JK3: plantilla 1, sin `NOMBRE_TABLA`, categoría 415 "Listados", subcategoría
  "Cuentas", módulo Contabilidad (punto 6). No se toca ningún formulario existente.
- **Tools MCP para el cambio estructural**: `crear_formulario` (si no lo crea el desarrollador), `crear_control`,
  `agregar_columna_grilla`, `crear_webservice_desde_procedure`, `crear_evento_formulario`,
  `crear_evento_control` y `compilar_y_previsualizar`.
- **Cambios de BD**: un SP nuevo, `PROC_LIST_AFECTACION_CUENTAS`
  (`db-scripts/consulta_afectacion_cuentas/aplicados/20261026-01-proc-list-afectacion-cuentas.sql`, aplicado en
  DESARROLLO el 2026-10-26). No hay cambios de
  esquema ni se modifica ningún objeto existente. Con los puntos 1 a 4 cerrados (el 4 provisorio), el script
  pasa a revisión y confirmación del desarrollador.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**:
  - Webservice nuevo `PROC_LIST_AFECTACION_CUENTAS`.
  - `PROC_GET_CUENTAS_IMPUTABLES` (existente, sin cambios) se usa como `DATASET` del selector de cuenta, no como
    webservice.
- **Impacto sobre objetos existentes**: ninguno. No se modifica ningún SP, webservice, browser ni reporte, así
  que no aplica `JKMT_DONDE_SE_USA`.
- **Coordinación**: RGOMEZ dio una conformidad provisoria con las siete columnas. Cuando empiece el reporte
  Stimulsoft se verifica la compatibilidad (task 5.6).
- **Despliegue**: se desarrolla y prueba en DESARROLLO. Después se pasa a la base de Inmobiliaria de Cortés.
