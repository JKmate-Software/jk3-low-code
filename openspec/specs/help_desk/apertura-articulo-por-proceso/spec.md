# apertura-articulo-por-proceso Specification

## Purpose

Permitir que el portal público de ayuda (formulario `helpDesk`) reciba un `codProcesoSistema` por
parámetro y abra directamente el o los artículos asociados a ese proceso, sin que el usuario tenga
que buscar manualmente por categoría.

## Requirements

### Requirement: Resolución de artículos por codProcesoSistema
El sistema SHALL leer un parámetro `codProcesoSistema` de la querystring en `initRouter` y, cuando
esté presente, SHALL invocar `HD_GET_ARTICULOS_XPROCESO` con `I_COD_PROCESO_SISTEMA` igual a ese
valor e `I_AUDIENCIA` resuelto de `usuarioAudiencia` (0 = Cliente, 1 = Dev), en vez de ejecutar el
flujo de navegación por categoría.

#### Scenario: Parámetro codProcesoSistema presente en la URL
- **WHEN** se abre el portal con `?codProcesoSistema=<cod>`
- **THEN** `initRouter` llama a `HD_GET_ARTICULOS_XPROCESO` con `I_COD_PROCESO_SISTEMA=<cod>` y
  `I_AUDIENCIA` según la audiencia del usuario actual, en lugar de mostrar la vista `home`

### Requirement: Redirección directa cuando hay un solo artículo
El sistema SHALL navegar directamente a la vista `articulo` del artículo devuelto (usando su `SLUG`)
cuando `HD_GET_ARTICULOS_XPROCESO` devuelve exactamente una fila, sin mostrar un listado intermedio.

#### Scenario: Un solo artículo asociado al proceso
- **WHEN** `HD_GET_ARTICULOS_XPROCESO` devuelve exactamente una fila para el `codProcesoSistema`
  recibido
- **THEN** el portal muestra directamente `?view=articulo&slug=<SLUG de esa fila>`, sin pasar por una
  vista de listado

### Requirement: Listado cuando hay múltiples artículos
El sistema SHALL mostrar una vista de listado con todos los artículos devueltos cuando
`HD_GET_ARTICULOS_XPROCESO` devuelve más de una fila, reutilizando el mismo patrón visual de tarjetas
ya usado por la vista `categoria` existente (título, categoría y fecha de publicación por artículo).

#### Scenario: Múltiples artículos asociados al proceso
- **WHEN** `HD_GET_ARTICULOS_XPROCESO` devuelve más de una fila para el `codProcesoSistema` recibido
- **THEN** el portal muestra una vista de listado con una tarjeta por artículo devuelto, cada una
  navegable a `?view=articulo&slug=<SLUG>`

### Requirement: Estado vacío sin artículos asociados
El sistema SHALL mostrar un estado vacío explícito, sin lanzar error ni dejar la vista en blanco,
cuando `HD_GET_ARTICULOS_XPROCESO` no devuelve ninguna fila para el `codProcesoSistema` recibido.

#### Scenario: Proceso sin artículos asociados
- **WHEN** `HD_GET_ARTICULOS_XPROCESO` no devuelve ninguna fila para el `codProcesoSistema` recibido
- **THEN** el portal muestra un mensaje de estado vacío claro (ej. "No hay artículos de ayuda para
  este proceso todavía"), sin error de consola ni vista en blanco
