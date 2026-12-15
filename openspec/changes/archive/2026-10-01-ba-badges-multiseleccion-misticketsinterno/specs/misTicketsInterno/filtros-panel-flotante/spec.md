## REMOVED Requirements

### Requirement: Apertura del panel de filtros como panel flotante anclado a la derecha
**Reason**: El panel flotante se elimina por completo; los filtros secundarios pasan a mostrarse
siempre visibles en un layout fijo.
**Migration**: Ver `misTicketsInterno/filtros-siempre-visibles` (requisito "Filtros secundarios
siempre visibles sin panel flotante").

### Requirement: Cierre del panel de filtros
**Reason**: Sin panel flotante no hay nada que abrir ni cerrar; `BTN_FILTROS` deja de tener
función.
**Migration**: Ver `misTicketsInterno/filtros-siempre-visibles` (requisito "Botón \"Filtros\" sin
función").

### Requirement: Botón Limpiar dentro del panel flotante
**Reason**: `BTN_LIMPIAR` se reubica junto al buscador en vez de vivir dentro del panel flotante,
que deja de existir.
**Migration**: Ver `misTicketsInterno/filtros-siempre-visibles` (requisito "Ubicación de \"Limpiar
filtros\" junto al buscador").

### Requirement: Comportamiento responsive del panel flotante
**Reason**: Sin panel flotante no hay posicionamiento ni anclaje que resolver en resoluciones
angostas; los filtros fijos siguen el flujo normal del layout responsive del formulario.
**Migration**: Ver `misTicketsInterno/filtros-siempre-visibles` (requisito "Filtros secundarios
siempre visibles sin panel flotante").
