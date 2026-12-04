# Tasks

## 1. Convención de clientes

- [ ] 1.1 Agregar a `.claude/repo/contexto.md` la sección "Clientes y carpetas de `docs/`": tabla
  "nombre del cliente en el ticket → slug" (arranca con `tepic`; se completa con los clientes que
  resuelva la tarea 3.2), el slug `_interno`, la regla `docs/<tipo>/<cliente>/` con la lista de
  carpetas que se dividen y las que no, y la regla de subcarpeta por ticket con ≥ 3 archivos.
- [ ] 1.2 Actualizar la tabla "Rutas" de `contexto.md`: `docs/explorations/<cliente>/` (consultas al
  cliente `*-pregunta-*.md`) y las demás carpetas divididas.
- [ ] 1.3 Actualizar `docs/validaciones-cliente/README.md` y `docs/cotizaciones/README.md`: los
  documentos van en `<carpeta>/<cliente>/`; plantilla y README quedan en la raíz.

## 2. Skills

- [ ] 2.1 Lecturas con `**`: `jkmate-explore/SKILL.md:29`, `jkmate-propose/SKILL.md:37`,
  `jkmate-client-validate/SKILL.md:23`, `crear-tarea-dev/SKILL.md:29`,
  `crear-tarea-dev/references/plantilla-especificacion.md:48`, `jkmate-archive/SKILL.md:233` y
  `jkmate-client-quote/SKILL.md:20` pasan a `docs/<tipo>/**/<ticket>-*` (ej.
  `docs/explorations/**/<ticket>-*-validacion.md`).
- [ ] 2.2 Escrituras: `jkmate-ticket-validate/SKILL.md:144`, `jkmate-client-validate/SKILL.md:60` y
  `jkmate-client-quote/SKILL.md:93` guardan en `docs/<tipo>/<cliente>/`, resolviendo el cliente según
  la sección de 1.1 (ticket → tabla; sin ticket o cliente nuevo → preguntar) y aplicando la regla de
  subcarpeta por ticket.
- [ ] 2.3 Revisar con `grep` que no quede en `.claude/` (incluido `.claude/repo/jkmate-client-report/`)
  ninguna ruta fija a las carpetas divididas sin `<cliente>` o `**`.

## 3. Tabla de migración (gate humano)

- [ ] 3.1 Escribir `scripts/docs-por-cliente/armar-tabla.ps1` (solo lectura): recorre `explorations/`,
  `validaciones-cliente/`, `cotizaciones/`, `despliegues/`, `auditorias/`, `changes/`, las guías de
  ticket de `testing/`, `tickets/`, `informes/`, `manuales/`, `formularios-temas-item-config/`,
  `migraciones/` y `instructivo-imputar-nc-proveedor-a-facturas.md`; extrae número y tipo (ticket /
  tarea / ninguno) del nombre; genera `docs/_migracion-por-cliente.csv`
  (`origen;numero;tipo_numero;cliente;destino;estado`), excluyendo `plantilla.md` y `README.md`.
- [ ] 3.2 Completar `cliente` con `detalle_ticket` (una llamada por ticket distinto) o, para tareas,
  con su `NRO_TICKET`; mapear al slug de la tabla de 1.1 y calcular `destino` (incluida la
  subcarpeta por ticket con ≥ 3 archivos). Lo no resuelto queda `estado=pendiente`.
- [ ] 3.3 Mostrar al desarrollador la tabla (resumen por cliente + filas `pendiente`, incluidos
  `manuales/instalacion-alladio-2026-10-28.md`,
  `formularios-temas-item-config/formularios-variables-servicio-sepelio.md`,
  `migraciones/fl-encuesta-conformidad-servicio-sepelio-migracion-cliente.sql` y
  `despliegues/futuro64-test/`) y completarla con sus respuestas. **No se pasa a 4 hasta que no
  quede ninguna fila `pendiente` y el desarrollador dé el ok explícito sobre la tabla final.**

## 4. Movimiento y links (desde `REPO_REAL_PATH`)

- [ ] 4.1 Escribir `scripts/docs-por-cliente/aplicar-tabla.ps1`: con `-WhatIf` lista los `git mv` y,
  por archivo, los reemplazos de ruta (ruta completa vieja → nueva, en forma `docs/…` y relativa
  dentro de `docs/`) en `openspec/`, `docs/`, `db-scripts/` y `.claude/`; sin `-WhatIf` los ejecuta.
  Siempre con `git -C "<REPO_REAL_PATH>"`, nunca sobre `Z:`.
- [ ] 4.2 Correr `-WhatIf` y mostrar el resultado; ejecutar solo con ok del desarrollador.
- [ ] 4.3 Verificar: `git status` sin borrados no emparejados (todo como rename), ningún archivo
  suelto en la raíz de las carpetas divididas salvo `plantilla.md`/`README.md`, y un `grep` de cada
  ruta vieja de la tabla devuelve cero coincidencias.
- [ ] 4.4 Borrar `docs/_migracion-por-cliente.csv` y `scripts/docs-por-cliente/` y eliminar las
  carpetas vacías que quedaron (`tickets/`, `informes/`, y las que corresponda según la tabla).

## 5. Verificación manual

- [ ] 5.1 Con un ticket ya migrado, correr `jkmate-explore` y confirmar que encuentra su
  `*-validacion.md` en `docs/explorations/<cliente>/`. El desarrollador confirma lo visto.
- [ ] 5.2 Abrir al azar tres links reescritos (uno de un change archivado, uno de `docs/` y uno de
  `.claude/`) y confirmar que resuelven. El desarrollador confirma lo visto.
- [ ] 5.3 Testing automatizado (Playwright): no aplica, el change no toca formularios.
