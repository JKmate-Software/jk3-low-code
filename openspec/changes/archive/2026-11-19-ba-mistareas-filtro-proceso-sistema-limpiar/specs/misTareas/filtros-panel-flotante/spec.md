## MODIFIED Requirements

### Requirement: Ancho y legibilidad del panel flotante
El sistema SHALL limitar el ancho del panel `COLLAPSE_FILTROS` a un valor fijo entre 350px y 450px
cuando se muestra como popover, preservando la visibilidad de todos los campos de filtro existentes
(prioridad, desarrollador responsable, desarrollador, estado, tipo, empresa, fecha desde, fecha
hasta, código de tarea, proceso sistema). Si el contenido del panel excede la altura disponible, el
sistema SHALL mostrar scroll interno dentro del panel en lugar de recortar contenido.

#### Scenario: Panel angosto con scroll interno
- **WHEN** el panel `COLLAPSE_FILTROS` está abierto y su contenido excede la altura visible disponible
- **THEN** el panel mantiene su ancho fijo (350-450px) y muestra una barra de scroll interna,
  permaneciendo todos los campos accesibles mediante scroll

#### Scenario: Combo de Proceso Sistema visible junto al resto de filtros
- **WHEN** el usuario abre `COLLAPSE_FILTROS`
- **THEN** el combo de Proceso Sistema se muestra junto al resto de los campos de filtro existentes,
  con el mismo estilo (`RESPONSIVE: col-md-4`) y sin recortar ni ocultar ningún otro campo
