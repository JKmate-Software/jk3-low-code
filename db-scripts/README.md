# db-scripts

Scripts SQL de cambios de base de datos originados en changes de OpenSpec (creación o modificación
de objetos: tablas, procedures, vistas, triggers, índices, etc.).

## Estructura

```
db-scripts/
  <NombreFormulario>/
    pendientes/
    aplicados/
```

Una carpeta por formulario. Si un change puntual toca más de un formulario (caso raro), el agente
pregunta al desarrollador dónde ubicar el script en lugar de asumir una carpeta.

Dentro de la carpeta de un formulario puede haber subcarpetas por lógica/feature puntual (mismo
esquema `pendientes/`/`aplicados/` adentro), cuando el desarrollador pide mantener esa lógica
separada del resto de scripts del formulario. Ejemplo: `misTareas/etiquetas/` agrupa los scripts de
etiquetas personales, separados del resto de `misTareas/`.

## Flujo

1. Al proponer/aplicar un change de OpenSpec que requiere un cambio de BD, el agente escribe el
   script propuesto en `<Formulario>/pendientes/<nombre>.sql`.
2. El agente **nunca ejecuta DDL/INSERT sin confirmación explícita** del desarrollador humano.
3. Tras la confirmación:
   - Si el agente puede ejecutar el script (p. ej. vía la tool MCP `query_database`), lo corre y
     luego mueve el archivo a `aplicados/` con prefijo de fecha: `AAAAMMDD-nombre.sql`.
   - Si no puede ejecutarlo, le pide al desarrollador que lo corra manualmente. Recién cuando el
     desarrollador confirma que lo aplicó, el agente mueve el archivo a `aplicados/` con el mismo
     prefijo de fecha.

Ver también la regla "Seguridad de datos" en el `CLAUDE.md` raíz del repo.
