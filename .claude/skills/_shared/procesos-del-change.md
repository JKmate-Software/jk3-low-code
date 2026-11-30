# Procesos de los formularios de un change

Cómo se obtienen los `COD_PROCESO_SISTEMA` de los formularios que toca un change. Lo usan
`jkmate-archive` (paso 7.3, `--cod-proceso` de `--subir`; paso 8.1, formularios tomados), los skills
que consultan migraciones pendientes (`_shared/migraciones-pendientes.md`, `--cod-proceso` de
`--pendientes`) y `jkmate-apply` (formularios no montados, al arrancar).

## Formularios

- El primer tramo de cada spec del change: `specs/<formulario>/...` (en `jkmate-archive`, los que
  vinieron del change archivado: `openspec/changes/archive/<fecha>-<name>/specs/<formulario>/...`).
- Más las carpetas `db-scripts/<Formulario>/` de los scripts del change (en `jkmate-archive`, los
  `archivo` que devolvió `objetos-del-change.ps1`; en los demás skills, los `.sql` del change en
  `pendientes/`).
- Sin duplicados (sin distinguir mayúsculas). Se excluyen `flujo-agente` y cualquier tramo que no sea
  un formulario (p. ej. una carpeta de `db-scripts/` con nombre de procedure).

## Código de cada formulario

En este orden:

1. Carpeta montada `JK3-ADA/Forms/<cod>-<nombre>/` cuyo `<nombre>` coincide sin distinguir
   mayúsculas (Glob `JK3-ADA/Forms/*-<nombre>`): `<cod>` es el código.
2. Si no está montada: `SELECT COD_PROCESO_SISTEMA, PROCESO, NOMBRE FROM PROCESOS_SISTEMAS WHERE
   UPPER(PROCESO) = UPPER(?)` con `params: ["abm/<nombre>"]` por `firebird-desarrollo` (sin
   `change`).
3. Sin resultado o con más de uno: queda **sin resolver**. Se avisa y no bloquea.

- No se valida contra el repositorio central: el código es el mismo en todas las instancias.
- Sin formularios (p. ej. solo `flujo-agente`): no se pasa `--cod-proceso` ni se mencionan procesos.
- Al mostrar los procesos: cada formulario con su código y de dónde salió (carpeta montada o
  `PROCESOS_SISTEMAS`), y los sin resolver marcados como tales.
