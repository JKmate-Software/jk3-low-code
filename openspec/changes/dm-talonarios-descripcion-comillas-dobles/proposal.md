## Why

El campo `TALONARIOS.DESCRIPCION` (`VARCHAR(50) NOT NULL`) es texto libre y puede llegar a contener comillas dobles (`"`) escritas por un usuario. Ese valor se usa del lado cliente para armar un JSON, y una comilla doble sin escapar rompe ese formato. Hoy no hay ningún registro afectado (`SELECT COUNT(*) FROM TALONARIOS WHERE DESCRIPCION LIKE '%"%'` → 0), así que este es un fix preventivo/defensivo, no una corrección de una emergencia de datos en curso.

## What Changes

- Reemplazar, en los valores existentes de `TALONARIOS.DESCRIPCION`, cualquier comilla doble (`"`) por comilla simple (`'`), vía un script de `UPDATE` (ver Impact/Referencias en `design.md`).
- Explícitamente fuera de alcance (decisión del desarrollador durante la exploración): no se toca el proceso genérico que puede introducir el problema, ni el JS del lado cliente que arma el JSON a partir de este dato — solo se corrige el dato existente.

## Capabilities

Sin capabilities nuevas ni modificadas: no cambia ningún requisito de comportamiento de ningún formulario — es una corrección puntual de datos en una tabla transversal (`TALONARIOS`, consumida por más de 100 stored procedures en todo el sistema, sin dueño de un formulario particular). `skip_specs: true` en `.openspec.yaml`.

## Impact

- **Código/formulario afectado**: ninguno. No se edita ningún control, evento, webservice, browser ni reporte de JK3.
- **Tools MCP**: ninguna (no hay cambio estructural de formulario).
- **BD**: sin cambio de esquema — solo un `UPDATE` de datos existentes sobre `TALONARIOS.DESCRIPCION`. El script se escribe en `db-scripts/talonarios/pendientes/` (carpeta genérica por tema, no por formulario, confirmada con el desarrollador: `TALONARIOS` no pertenece a un formulario puntual) y queda pendiente de confirmación explícita antes de ejecutarse.
- **Dependencias**: ninguna nueva; no requiere tocar `dependencias/dependencias.json`.
