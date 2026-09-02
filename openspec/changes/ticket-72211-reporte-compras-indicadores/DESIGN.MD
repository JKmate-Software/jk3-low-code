## Context

Ver `proposal.md` - Why. El formulario `111741696-reporte_proveedores` está vacío (sin controles
ni dependencias) — se construye desde cero.

Modelo de datos relevante (ver `docs/explorations/72211-reporte_compras_indicadores.md`):
- `COMPROBANTES_PROVEEDORES`: una fila por comprobante de cualquier etapa (Nota de Pedido, Orden
  de Compra, Recepción de Mercadería, Factura), tipificado por `COD_TIPO_COMPROBANTE` →
  `TIPOS_COMPROBANTES`.
- `DET_COMPROBANTES_PROV_ASOC`: trazabilidad `COD_COMPROBANTE_PROV_ORIGEN` →
  `COD_COMPROBANTE_PROV_DESTINO`, a nivel renglón/artículo.
- Solo las sucursales **CC** y **CDE** emiten Orden de Compra propia; el resto va directo de Nota
  de Pedido a Recepción de Mercadería.
- Los Browsers de JK3 son modales de búsqueda con límite duro de 100 filas (`FIRST 100` inyectado
  por `crear_browser`) — no sirven para listar/exportar el total de un reporte.
- Los Webservices de JK3 solo pueden invocar un stored procedure ya existente (`crear_webservice_desde_procedure`);
  no aceptan SQL crudo. Por eso el join/agregación de 4 etapas no puede resolverse a nivel browser.

## Goals / Non-Goals

**Goals:**
- Definir la fila base del reporte (qué comprobante "ancla" cada fila) de forma que cubra tanto
  circuitos completos como parciales (requisición pendiente de OC, OC pendiente de entrada, etc.).
- Definir con precisión el cálculo de `Dias Transc OC` y `Dias Transc EC`, incluida la regla de
  "fecha de origen más antigua" para comprobantes con más de un origen.
- Dejar identificadas las columnas, filtros y controles concretos a crear, para que `tasks.md` sea
  ejecutable sin decisiones pendientes.

**Non-Goals:**
- "Fecha Compromiso Entrega" (columna L del adjunto) — fuera de alcance, no existe ese dato hoy.
- Programar el reporte (envío automático por mail) — no fue pedido.
- Tocar el circuito de compras existente (Nota de Pedido, OC, Entrada, Factura) — este cambio es
  de solo lectura.

## Decisions

### 1. Fila base ("ancla") del reporte

**Decisión**: cada fila ancla en el comprobante de **mayor etapa alcanzada antes de la Entrada**:
- Sucursales CC/CDE: ancla en la **Orden de Compra**, si ya existe. Si la Nota de Pedido todavía
  no generó Orden de Compra (requisición pendiente), ancla en la **Nota de Pedido**, con las
  columnas G–K, M, N (Orden de Compra) vacías/NULL — a diferencia de la regla 4 de negocio (que
  pisa esas columnas con datos de la NP), acá no hay ningún dato de "OC" que pisar, porque la OC
  todavía no existe.
- Resto de sucursales (sin OC propia): ancla siempre en la **Nota de Pedido**, columnas G–K, M
  pisadas con los datos de esa misma Nota de Pedido y `Dias Transc OC = 0` (regla de negocio 4).

**Por qué**: es la única definición que evita ambigüedad cuando una Nota de Pedido financia más de
una Orden de Compra (fan-out 1→N) — cada Orden de Compra genera su propia fila, cada una
calculando su propio `Dias Transc OC` contra el origen (o el más antiguo, si la OC tiene más de un
origen). Resuelve además el caso de requisiciones pendientes (columna F "Estatus de Requisic"
sugiere que el reporte debe poder mostrar comprobantes en curso, no solo ciclos completos).

**Alternativa descartada**: anclar siempre en la Nota de Pedido y "resolver" el fan-out 1→N
mostrando una sola OC (ej. la más reciente). Se descarta porque oculta información (¿qué pasó con
la otra OC?) sin que el ticket ni el adjunto pidan ese recorte.

**A confirmar con el usuario antes de implementar** (no bloquea el resto del diseño): si además
deben listarse Notas de Pedido en sucursales CC/CDE que fueron **rechazadas/canceladas** sin llegar
nunca a generar Orden de Compra, o si el filtro de `Estatus de Requisic` alcanza para que el
usuario las excluya desde la UI.

**Fan-out aguas abajo del ancla (OC/NP → Entrada → Factura)**: confirmado con datos reales de la
instancia que una misma OC puede recibirse en **más de una Entrada** (entrega parcial — ej. OC
`O-0001-00002248` recibida en dos Entradas que suman su importe total) y una misma Entrada puede
facturarse en **más de una Factura** (facturación parcial — ej. Entrada `M-0004-00000078` con dos
Facturas parciales asociadas). **Decisión**: el reporte hace fan-out completo — una fila por cada
combinación ancla→Entrada→Factura, repitiendo las columnas A–N del ancla y de la OC en cada fila
igual que ya ocurre con el fan-out 1 NP → N OC. Es la extensión directa del mismo criterio ya
adoptado en la decisión de arriba (mostrar una sola opción "oculta información" sin que se haya
pedido ese recorte). Si el ancla no tiene ninguna Entrada, o una Entrada no tiene ninguna Factura,
las columnas correspondientes (O–T y/o U–W) quedan NULL en esa única fila (ver escenarios "Todavía
no se registró la Entrada" en `spec.md`; el caso análogo para Factura sin registrar aplica el mismo
criterio aunque no tenga columna de "Estatus" propia).

### 2. Cálculo de los indicadores de días

- **Dias Transc OC** = `FECHA(Orden de Compra) - FECHA(origen más antiguo entre las Notas de
  Pedido asociadas a esa OC vía DET_COMPROBANTES_PROV_ASOC)`. Si la fila ancla en una Nota de
  Pedido sin OC propia (sucursales sin OC), `Dias Transc OC = 0` (regla de negocio 4). Si la fila
  ancla en una Nota de Pedido de sucursal CC/CDE pendiente de OC, el campo queda NULL (no hay OC
  todavía, no aplica "0").
- **Dias Transc EC** = `FECHA(Entrada) - FECHA(origen más antiguo entre las OC/NP asociadas a esa
  Entrada vía DET_COMPROBANTES_PROV_ASOC)`. NULL si la Entrada todavía no ocurrió.
- Regla de "fecha de origen más antigua" (regla de negocio 2, definida para Dias Transc OC):
  se extiende de la misma forma a Dias Transc EC, porque ambos indicadores resuelven el mismo tipo
  de situación (un comprobante con más de un origen) sobre el mismo mecanismo de trazabilidad
  (`DET_COMPROBANTES_PROV_ASOC`). No hay motivo para que el criterio difiera entre etapas.

### 3. Objetos de BD y JK3 a crear

| Objeto | Nombre | Notas |
|---|---|---|
| Stored procedure | `PROC_SEL_COMPRAS_DIAS_TRANSC` | Solo lectura. Parámetros: `FEC_DESDE`, `FEC_HASTA` (obligatorios, filtran por la fecha del comprobante ancla), `COD_SUCURSAL` (opcional), `COD_PROVEEDOR` (opcional). `RETURNS` con las 22 columnas del adjunto (A–K, M–W; excluye L). |
| Webservice | `PROC_SEL_COMPRAS_DIAS_TRANSC` (mismo nombre, convención del proyecto) | Vía `crear_webservice_desde_procedure`, linkeado al form `111741696-reporte_proveedores`. |
| Control | `G_COMPRAS_DIAS_TRANSC` | Grid principal, 22 columnas (ver tabla de columnas en `proposal.md` / adjunto del ticket). |
| Control | `FEC_DESDE`, `FEC_HASTA` | Filtro de rango de fechas, obligatorio. Tipo **`INPUT DATE2`** (no `INPUT DATE` — el tipo `DATE` renderiza como `<input type="date">` nativo, cuyo `.val()` no es compatible con el parseo `moment()` usado en el resto del proyecto). |
| Control | `CB_SUCURSAL` | **`SELECT AJAX`**, opcional (incluye opción "Todas"). `DATASET`: `SELECT CODIGO, DESCRIPCION FROM PROC_GET_SUCURSALES` (procedure estándar ya existente en la instancia). |
| Control | `CB_PROVEEDOR` | **`SELECT AJAX`**, opcional. `DATASET`: `SELECT COD_PROVEEDOR, RAZON_SOCIAL FROM PROC_GET_PROVEEDORES` (procedure estándar ya existente en la instancia). |
| Control | `btnBuscar` | Ejecuta `WebserviceJKMT.Ejecutar()` y repuebla `G_COMPRAS_DIAS_TRANSC`. Los parámetros de fecha se formatean con `moment($("#FEC_DESDE").val()).format("YYYY-MM-DD")` (sin format de origen explícito — ver nota debajo). |
| Control | `btnExportar` | Exporta el contenido actual de `G_COMPRAS_DIAS_TRANSC` a Excel (patrón ya usado en otros formularios del proyecto, vía la función `generateAsExcel` declarada en el evento `SCRIPTS` del formulario). |

**Nota post-implementación**: el `DATASET` de un `SELECT`/`SELECT AJAX` debe apuntar a un procedure
ya existente (convención del proyecto para catálogos reutilizables como sucursales/proveedores),
no a una consulta ad-hoc contra la tabla — una consulta directa contra `SUCURSALES`/`PROVEEDORES`
no persistió como `DATASET` durante la implementación (probado con `crear_control` y
`modificar_control`, confirmado con `obtener_estado_formulario`).

### 4. Columna Sucursal (E)

Regla de negocio 3: se hereda de la Nota de Pedido; si el circuito arranca directo en una Orden de
Compra sin Nota de Pedido origen, se usa la sucursal configurada para ese tipo de comprobante. Con
la decisión de anclaje (#1), este segundo caso solo puede darse si algún día se permite cargar una
OC manual sin NP origen — hoy no debería ocurrir en la práctica, pero el procedure lo contempla
igual (`COALESCE` sucursal de la NP origen, sucursal propia de la OC).

## Risks / Trade-offs

- [El fan-out 1 NP → N OC genera N filas con la misma Nota de Pedido repetida] → esperado y
  documentado en la decisión #1; el usuario puede filtrar/agrupar por `Num de Requisic.` (columna
  A) si necesita deduplicar visualmente.
- [Rango de fechas obligatorio sobre grandes volúmenes de comprobantes podría ser lento si el
  procedure no tiene buenos índices sobre `FECHA`/`COD_TIPO_COMPROBANTE`] → verificar plan de
  ejecución durante el desarrollo del procedure; no se agregan índices nuevos sin confirmarlo antes
  con el desarrollador humano (regla de seguridad del proyecto).
- [Ambigüedad sobre requisiciones rechazadas/canceladas, ver decisión #1] → no bloquea el diseño;
  se resuelve por default incluyéndolas (visibles vía columna `Estatus de Requisic`), a confirmar
  antes de implementar.
