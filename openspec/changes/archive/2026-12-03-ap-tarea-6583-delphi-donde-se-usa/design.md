# Design

## Context

Ver proposal.md (Why). Restricciones que dan forma al enfoque:

- La unidad virtual `Z:` (WinFsp) corrompe escrituras masivas: el código Delphi no puede vivir ni
  pasar por ahí, ni dentro del repo (no se versiona).
- `jvcs` 2.4.5 (cliente de línea de comando de JEDI VCS): `jvcs server:port -user U -password P
  -<comando>`, con `-input <archivo>` para encadenar comandos (dentro del archivo, sin `-`).
  `syncproject` no acepta destino ni filtro por extensión; `getmodule <id>` sin `dest` escribe en la
  ruta completa guardada por módulo y exige `openproject` previo.
- `JKMT_DONDE_SE_USA` ya define una tabla de riesgo por tipo de cambio; la parte Delphi la reutiliza.
- Datos de entorno todavía pendientes (ver Open Questions): no cambian el enfoque, sí bloquean la
  primera corrida real.

## Goals / Non-Goals

**Goals:**
- Copia local de solo lectura, desatendida y diaria, del código Delphi.
- Respuesta rápida (índice JSON) a "¿qué Delphi usa este SP?" y "¿dónde está el formulario X?".

**Non-Goals:**
- Análisis estructural de Delphi (parser de Pascal, grafo de llamadas): es búsqueda de texto.
- Detectar SPs invocados con nombre armado dinámicamente.
- Soporte de `.dfm` binarios (el desarrollador confirmó que son texto).

## Decisions

### D1. Destino del sync: `subst` (opción A)
Se mapea con `subst N: <DELPHI_SRC_PATH>` la raíz de código que el VCS guarda por módulo. En
`jakemate_2017_delphi10.1.2_berlin` hay dos raíces: `n:\` (9021 módulos, todo el código) y
`m:\configuraciones\` (48 `.sql`/documentos), que se excluye. La letra tiene que estar libre: quienes
usan esto no programan en Delphi y no tienen `N:` mapeada; el script valida que `listproject` no
traiga otra raíz de código y que `N:` esté libre (o ya apunte a `DELPHI_SRC_PATH`), y aborta si no.

Opción B (`getmodule <id> dest="..."`) descartada tras la primera corrida real (2026-12-03):
`listproject` tiene columnas de ancho fijo (ruta cortada a 50 caracteres y nombre a 30 con `...`,
también con consola ancha), así que no se puede reconstruir el `dest` y archivos homónimos de
carpetas distintas se pisarían.

El `subst` se crea y se quita en la misma corrida (`try/finally`) para no dejar una unidad colgada
que confunda a otras herramientas.

### D2. `getmodule` incremental de `.pas`/`.dfm`, comandos por `-input`
Por cada proyecto de `JVCS_PROYECTOS`:
1. `listproject <p>`: se parsean las filas (la salida trae un NUL después del ID; se normaliza) en
   ID, ruta, nombre y versión.
2. Candidatos: filas bajo `n:\` cuyo nombre termina en `.pas`/`.dfm`, o está cortado (`...`, extensión
   no visible: 2840 de 9021). Se comparan contra `_indice\jvcs-estado.json` (ID → versión): solo se
   piden los nuevos o con versión distinta.
3. Archivo de comandos en `%TEMP%` con `openproject <p>` y un `getmodule <id> noprompt` (sin `dest`)
   por candidato; se borra al terminar.
4. Lo que no es `.pas`/`.dfm` se borra de `DELPHI_SRC_PATH` y cada módulo bajado sin error queda con
   su versión en el estado, así no se vuelve a pedir mientras no cambie (`getmodule` no informa qué
   archivo escribió, y con nombres cortados no se puede asociar cada ID a su archivo). Por eso
   `DELPHI_SRC_PATH` es exclusiva del sync: el script aborta si tiene contenido que no generó.

Errores: `jvcs` sale con 0 aunque un comando de `-input` falle; se detectan por `[Exception]` en la
salida. La password va en la línea de comando de `jvcs` leída de `$env:JVCS_PASSWORD`; el log
enmascara la línea invocada. Alternativa descartada: password dentro del archivo `-input` (queda en
disco).

### D3. Sin módulos para bajar no se reindexa
Código 3 = ningún candidato nuevo o con otra versión (lo calcula el script; `extexitcode` es propio de
`syncproject` y ya no se usa) → no se corre `indexar-delphi.ps1`. Un error → log y código de salida no
cero (para que `schtasks` lo registre); el estado solo se actualiza para los módulos bajados sin
error. `-ForzarIndice` permite reindexar igual (p. ej. tras crear SPs nuevos en DESARROLLO).

### D4. Índice por búsqueda de palabra completa
`indexar-delphi.ps1` obtiene la lista de SPs de `RDB$PROCEDURES` de DESARROLLO y recorre `.pas`/`.dfm`
una vez, tokenizando identificadores (regex `\b[A-Z_][A-Z0-9_$]*\b`, sin distinguir mayúsculas) y
cruzándolos contra el conjunto de SPs. Una pasada por archivo en vez de una búsqueda por SP: con miles
de SPs, `rg` por SP sería N recorridos.

La conexión a DESARROLLO desde PowerShell desatendido no puede usar MCP: se lee con `isql` o el
proveedor .NET de Firebird ya instalado (a resolver en la task 2.1 según lo disponible en el equipo),
con credenciales de variables de entorno, en modo solo `SELECT`. Alternativa: una lista de SPs
exportada a mano; descartada porque queda vieja.

Contexto por aparición: en `.dfm`, el componente es el `object <Nombre>: <Tipo>` abierto más cercano
y el formulario es el objeto raíz; en `.pas`, el método (`procedure TFormX.Metodo`) más cercano hacia
arriba. Proyecto: carpeta de primer nivel bajo `DELPHI_SRC_PATH` (proyecto del VCS).

### D5. `forms.json` desde el objeto raíz de cada `.dfm`
Clase y `Caption` del `object` raíz; el `.pas` es el homónimo. Sin `Caption`, se guarda vacío.

### D6. Consulta desde los skills por `donde-se-usa.md`
No se crea skill nuevo: sección "Consumidores Delphi" en `donde-se-usa.md` (leída por los cuatro
skills que ya la usan), con lectura de `sp-usos.json`, respaldo `rg -w -i` (D7), misma tabla de
riesgo y la nota de recompilar y redistribuir. `delphi-referencia.md` se referencia desde
`jkmate-explore` (pedidos de migrar un formulario) y desde `jkmate-explore` y `jkmate-propose` cuando
el pedido nombra un archivo o formulario Delphi como referencia: ubicación por `Glob` del nombre en
`DELPHI_SRC_PATH` o por `Caption` en `forms.json`; con varios candidatos o ninguno, se pregunta. Se
lee la versión de la última sincronización, no cambios sin enviar al VCS.

### D8. Acceso del agente por `additionalDirectories`
`tools/setup-entorno.ps1`, en su sección de `.claude\settings.local.json` (que ya maneja
`enabledMcpjsonServers`), agrega `DELPHI_SRC_PATH` a `permissions.additionalDirectories` con la misma
lógica idempotente (solo si falta, confirmación salvo `-Si`). Es un archivo local y gitignorado: cada
desarrollador tiene su propia ruta. Alternativa descartada: junction dentro del repo (se proyectaría
en `Z:`, exige `.gitignore` y ensucia las búsquedas sobre el repo).

### D7. Frescura del índice
`_indice\meta.json` guarda fecha de indexado y cantidad de SPs. Si tiene más de un día o el SP no
figura, el skill confirma con `rg`.

## Risks / Trade-offs

- [SQL armado por concatenación parte el nombre del SP] → limitación documentada en
  `donde-se-usa.md`; el resultado es evidencia fuerte, no prueba de ausencia.
- [Falsos positivos con SPs de nombre corto o genérico] → igual que `JKMT_DONDE_SE_USA`; se muestran
  con la línea para que el desarrollador juzgue.
- [Otra raíz de código o `N:` ocupada] → D1 aborta antes de escribir (la opción B no es viable).
- [Nombres cortados en `listproject`] → se bajan y se descartan si no son `.pas`/`.dfm` (D2); el
  estado evita repetirlo.
- [Primera corrida larga] → ~8200 candidatos a ~60 ms por módulo (medido: 20 en 1,2 s), unos 8-10 min;
  después, solo lo que cambió.
- [Módulo borrado u oculto en el VCS] → queda en la copia local; aceptable para un índice de consulta.
- [`subst` colgado si el proceso muere] → `try/finally` y, al arrancar, quitar un `subst` previo de
  esa letra solo si apunta a `DELPHI_SRC_PATH`.
- [Tamaño del código] → sync incremental por versión; índice en una pasada.

## Migration Plan

Opt-in por desarrollador: sin `DELPHI_SRC_PATH` los skills siguen como hoy (una línea de aviso). Sin
rollback especial: borrar la tarea programada y la carpeta.

## Open Questions

Todas resueltas el 2026-12-03 (primera corrida real):
1. `jvcs.exe` en `C:\Program Files (x86)\JEDI\JVCS\jvcs.exe` (2.4.5); servidor `10.0.0.10:2110`.
2. Usuario JVCS `Claude`, nivel de acceso 1 (read-only); password en `JVCS_PASSWORD`.
3. Proyecto `jakemate_2017_delphi10.1.2_berlin`: 9069 módulos (9021 en `n:\`, 48 en
   `m:\configuraciones\`).
4. Rutas: dos raíces (`n:\` código, `m:\` excluida) y columnas de ancho fijo en `listproject` → D1/D2.
