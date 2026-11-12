# Design

## Context

- `ENTIDADES.COD_PROVEEDOR` (INTEGER, nullable, FK `FK_ENTIDADES_PROV` → `PROVEEDORES`) ya existe;
  el formulario no tiene control para él.
- La solapa "Datos generales" (`container_datos`, TAB 13) tiene dos columnas: `CONTROL_FORM_111121708`
  (izquierda, datos de contacto) y `CONTROL_FORM_111121709` (derecha), que ya aloja los SELECT AJAX
  `CONTROL_FORM_111749436` (Empleado responsable, `ORDEN` 6) y `CONTROL_FORM_111831444` (Lista de
  Precios, `ORDEN` 5), ambos `col-md-12`.
- Preferencia del repo CTRL-01: desplegable con datos de BD → SELECT AJAX (17) con `DATASET` a un SP.

## Goals / Non-Goals

**Goals:**
- Cargar y ver el proveedor de la entidad con el mismo patrón que los otros desplegables de la solapa.

**Non-Goals:**
- Lógica de negocio que use `COD_PROVEEDOR` (validaciones, filtros por categoría de proveedor).
- Eventos `onSelectItem` o cambios en otros controles.

## Decisions

- **SP del `DATASET`: `PROC_GET_PROVEEDORES_X_NOM(NULL, 0)`**, clave `COD_PROVEEDOR`, descripción
  `RAZON_SOCIAL`. Es un SP existente de listado de proveedores; su `RAZON_SOCIAL` ya viene armada
  como "razón social | subcategoría | MP | COD", útil para distinguir homónimos.
  `DATASET` (antes de base64): `SELECT P.COD_PROVEEDOR, P.RAZON_SOCIAL FROM PROC_GET_PROVEEDORES_X_NOM(NULL, 0) P`.
  - Alternativas: `PROC_GET_TODOS_LOS_PROVEEDORES` / `PROC_GET_PROVEEDORES` (devuelven ~110 columnas,
    innecesariamente pesados); `PROC_GET_PROVEEDOR_X_FILTRO` (requiere filtro); crear un SP nuevo
    (no hace falta, ya hay uno que resuelve).
  - `SOLO_HABILITADOS = 0`: no se encontró una regla de negocio que restrinja el proveedor de una
    entidad a habilitados, y filtrar haría que una entidad con proveedor ya inhabilitado se muestre
    con el desplegable vacío al editarla. **Supuesto a confirmar en la revisión**; pasar a `1` es un
    cambio de una sola propiedad.
  - El SP hace `INNER JOIN SUBCATEGORIAS_PROVEEDORES`; en DESARROLLO los 2845 proveedores tienen
    subcategoría, así que no se pierde ninguno.
- **Ubicación**: hijo de `CONTROL_FORM_111121709`, `RESPONSIVE` `col-md-12`, `ORDEN` 7 (debajo de
  Empleado responsable), `TITULO` "Proveedor", `REQUERIDO` 0. Se crea con `crear_control`; como
  `crear_control` puede pisar el `ORDEN`, se verifica y se corrige con `mover_control` si hace falta.
- **Sin eventos**: el formulario está ligado a `ENTIDADES` y graba los campos ligados por el
  mecanismo estándar del ABM.

## Risks / Trade-offs

- [Proveedor inhabilitado seleccionable] → aceptado por el supuesto de `SOLO_HABILITADOS = 0`;
  ajustable si el cliente lo pide.
- [El `DATASET` sin parámetro de búsqueda trae todos los proveedores] → es el mismo patrón que los
  otros SELECT AJAX del formulario; el control filtra al tipear.
