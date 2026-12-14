# crear-tarea-dev: verificar objetos en este repo (JK3 low-code)

Se suma al paso 3 de la skill `crear-tarea-dev` (plugin `mcp-integraciones-jkmate`).

- Usá el MCP `jk3-*` de este checkout (el único que declara el `.mcp.json`, p. ej. `jk3-DESARROLLO`;
  ver la skill `jk3-vfs-mcp`):
  - `search_objects` para ubicar el objeto por nombre aproximado;
  - `consultar_browser_por_nombre` / `consultar_reporte_por_nombre` /
    `consultar_webservice_por_nombre` para confirmar que existe y traer su nombre o código exacto;
  - `get_dependencies` si es relevante mostrar qué otras cosas tocan ese objeto.
- La carpeta del formulario en `JK3-ADA/Forms/<codProceso>-<nombre>/` da el código de proceso exacto.
- Si hace falta un `SELECT` puntual, va por `firebird-desarrollo` según
  `.claude/skills/_shared/firebird-mcp.md`.
- Una tarea de herramienta interna es cualquier repo propio fuera de `JK3-ADA/` (en
  `D:\Desarrollo\_Repos\`, `D:\Desarrollo\Delphi` u otra ruta).
