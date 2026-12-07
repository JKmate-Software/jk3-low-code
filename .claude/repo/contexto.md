# Contexto del repo — jk3-low-code

Archivo que toda skill del plugin `flujo-openspec-jkmate` lee antes de su primer paso. Lo que figura
acá prevalece sobre lo general del plugin; las preferencias de un cliente prevalecen sobre esto.

**Este archivo se versiona**: lo leen todos los clones del repo y todos los desarrolladores. No
pongas acá nada de un clon (carpeta, unidad virtual, instancia), de un desarrollador (va en su
`.env`) ni de un cliente (va en `docs/informes-cliente/<cliente>/preferencias.md`).

## Repo y producto

- Repo: `https://github.com/JKmate-Software/jk3-low-code`. Cada desarrollador lo clona una o más
  veces, con el nombre de carpeta que prefiera (por ejemplo, un clon por instancia de cliente): el
  nombre de la carpeta no identifica al repo ni al cliente.
- Es el repo de planificación (OpenSpec) de los desarrollos sobre **JK3 low-code** para clientes
  JKmate. La fuente de verdad de formularios, eventos, webservices y procedures es la base de datos
  de la instancia, expuesta por el MCP `jk3-<Instancia>` (ver `CLAUDE.md`).
- La sesión puede correr en la unidad virtual `Z:\<Instancia>`: git se corre siempre contra la
  carpeta real (`REPO_REAL_PATH` del `.env`), nunca a través de `Z:` (ver `CLAUDE.md`).
- El repo lo comparte el equipo: hay changes de otros desarrolladores, de otros clientes e internos.

## Código fuera de git

- Los formularios montados (`JK3-ADA/`, gitignorado) son una proyección de la base: sus cambios no
  aparecen en `git log`. Los procedures y objetos de base tampoco, salvo como scripts en `db-scripts/`.
  Para saber qué se hizo en un período, relevar los changes, los scripts aplicados y las exploraciones,
  no suponer que los commits muestran el código.

## Rutas

| Qué | Dónde |
|---|---|
| Changes activos | `openspec/changes/` |
| Changes archivados | `openspec/changes/archive/<fecha>-<nombre>/` |
| Scripts de BD aplicados | `db-scripts/<Formulario u objeto>/aplicados/AAAAMMDD-*.sql` (la primera línea dice change, base y fecha de aplicación) |
| Respaldos / rollback | `db-scripts/<Formulario u objeto>/rollback/` (un rollback sobre la base de producción del cliente indica que la corrección se corrió en producción) |
| Otros scripts de producción | `db-scripts/<Formulario u objeto>/otras-bases/` (scripts sobre las bases de un cliente fuera del flujo de `pendientes/`, por ejemplo correcciones de datos con tablas `TMP_`); en changes archivados hasta el 23/11/2026, también `openspec/changes/**/sql-prod/` |
| Exploraciones y consultas al cliente | `docs/explorations/`; las consultas al cliente son `*-pregunta-*.md` |
| Documentos para el cliente | `docs/informes-cliente/<cliente>/` |

Los nombres de las bases de cada cliente (producción, pruebas) están en el `preferencias.md` del
cliente.

## Identificación del cliente

- El `proposal.md` abre con la tarea y/o el ticket JKmate; ante la duda, el ticket del MCP
  `tickets-jkmate-mcp` nombra al cliente.
- Los changes empiezan con las iniciales del desarrollador (`DEV_INITIALS` del `.env`); algunos
  desarrolladores suman una letra por cliente. El prefijo de los changes de un cliente, si lo hay,
  está en su `preferencias.md`. No asumir que un change es del cliente del informe sin verificarlo.
- Los scripts sobre las bases de un cliente son de ese cliente.

## Camino a producción

| Vía | Cómo se reconoce | Dónde queda registrado |
|---|---|---|
| Aplicado directo en producción | Script en `aplicados/` con la base de producción del cliente en el encabezado, o script de `otras-bases/` sobre esa base con su rollback | El propio script (fecha, base, verificación) y su rollback |
| Cambio de formulario pasado a mano a producción | Cambio de formulario (JK3-ADA, `FORM_SCRIPTS`) con una tarea de `tasks.md` "Verificación ... tras el pase a <base de producción>" marcada "Hecho (fecha)" | El `tasks.md` del change (fecha y cómo se verificó) |
| Aplicado en DESARROLLO y publicado por migración / actualización del sistema | Script en `aplicados/` sin base de producción, o cambio de formulario sin verificación en producción en su `tasks.md`; el change se archivó con `jkmate-archive` y su migración se subió a ClienteFlutterMigraciones | No queda en el repo cuándo llegó a cada cliente: preguntar al desarrollador; si no está confirmado, va como "Terminado (próxima actualización)" |

Antes de usar la última fila, revisá el `tasks.md` del change: si registra la verificación en la
base de producción, el ítem está "En producción" aunque no haya script.

## Datos del desarrollador

| Dato | De dónde sale | Si falta |
|---|---|---|
| Autor para relevar | `git config user.name` en la carpeta real | Preguntar |
| Firma de los documentos para el cliente | Variable `DEV_FIRMA_INFORMES` del `.env` en la raíz del repo (ver `.env.example`) | Preguntar y sugerir agregarla al `.env` |

## Carpeta de salida

- Archivos generados que no se versionan (PDF, HTML intermedio): `workspace/` (la ignora su propio
  `workspace/.gitignore`, salvo `README.md`).
