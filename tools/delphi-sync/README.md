# Código Delphi: sync local e índice

Copia local **de solo lectura** del código Delphi (JEDI VCS) más un índice de SPs y formularios, para
que los skills `jkmate-*` vean los consumidores Delphi de un SP
(`.claude/skills/_shared/donde-se-usa.md`) y puedan leer la lógica de un formulario Delphi
(`.claude/skills/_shared/delphi-referencia.md`). Es opcional: sin `DELPHI_SRC_PATH` (p. ej. programadores
externos, que no usan Delphi) los skills siguen como siempre, sin mencionar Delphi.

- `sync-delphi.ps1`: corre `jvcs` (solo `listproject`/`openproject`/`getmodule` sin destino), baja
  los `.pas`/`.dfm` nuevos o con otra versión y, si bajó algo, corre el indexador.
- `indexar-delphi.ps1`: genera `DELPHI_SRC_PATH\_indice\sp-usos.json`, `forms.json` y `meta.json`.

Nunca se escribe en JEDI VCS (nada de `checkin`, `checkout`, `undocheckout` ni `labelproject`) y el
código Delphi no se versiona en este repo.

## 1. Requisitos

- Cliente de línea de comando de JEDI VCS (`jvcs.exe`), instalado en el equipo: se baja de
  https://sourceforge.net/projects/jedivcs/files/latest/download y suele quedar en
  `C:\Program Files (x86)\JEDI\JVCS\`. El sync se probó con la versión 2.4.5.
- Un usuario JVCS **de solo lectura** (pedirlo al administrador del VCS).
- Cliente de Firebird con `isql.exe` (`C:\Program Files\Firebird\Firebird_*\`), para que el indexador
  lea la lista de SPs de DESARROLLO.
- `FIREBIRD_PASSWORD` definida como variable de usuario (ya la pide `tools/setup-entorno.ps1`).

## 2. Variables

En `.env` (ver `.env.example`):

| Variable | Qué es |
|---|---|
| `DELPHI_SRC_PATH` | Carpeta física **vacía y exclusiva** donde queda el código (ej. `D:\Desarrollo\_DelphiSrc`). **Fuera de `Z:` y fuera del repo**: el script aborta si no, o si ya tiene contenido que no generó el sync (borra de ahí lo que no sea `.pas`/`.dfm`). |
| `JVCS_EXE` | Ruta completa de `jvcs.exe` (ej. `C:\Program Files (x86)\JEDI\JVCS\jvcs.exe`), no la carpeta. |
| `JVCS_SERVER` | `host:puerto` del servidor JEDI VCS (ej. `10.0.0.10:2110`; el puerto es el `CurrentPort` del cliente gráfico, en `HKCU\Software\JEDI\JEDIVCS`). |
| `JVCS_USER` | Usuario de solo lectura. |
| `JVCS_PROYECTOS` | Proyectos separados por coma (ej. `jakemate_2017_delphi10.1.2_berlin`). Los project groups no están soportados. |

La password **nunca** va en `.env` ni en ningún archivo: es la variable de entorno de usuario
`JVCS_PASSWORD`. Para darla de alta sin que quede en el historial de la consola:

```powershell
$s = Read-Host -AsSecureString 'Password JVCS'
$b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
try { [Environment]::SetEnvironmentVariable('JVCS_PASSWORD', [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b), 'User') }
finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
```

Una variable de entorno de proceso con el mismo nombre que una clave de `.env` gana sobre `.env`.

Después de completar `DELPHI_SRC_PATH` y correr el primer sync, volvé a correr
`tools/setup-entorno.ps1`: agrega la carpeta a `permissions.additionalDirectories` de
`.claude\settings.local.json` para que Claude lea y busque ahí sin pedir permiso por archivo (o
agregala a mano). Reiniciá la sesión de Claude Code.

## 3. Cómo funciona el sync

`getmodule <id>` sin destino escribe en la ruta completa guardada por módulo en el VCS (`n:\...`).
Por eso (`design.md`, D1-D3):

1. Corre `listproject` de cada proyecto. Candidatos: módulos cuyo nombre termina en `.pas`/`.dfm` o
   viene cortado (`...`: `listproject` corta la ruta a 50 caracteres y el nombre a 30), fuera de
   `m:\configuraciones\`. Exige que los candidatos usen **una sola letra de unidad** (`N:`).
2. Compara contra `DELPHI_SRC_PATH\_indice\jvcs-estado.json` (ID → versión): solo pide los nuevos o
   con otra versión. Sin nada para pedir: código 3, no reindexa (salvo `-ForzarIndice`, útil después
   de crear SPs en DESARROLLO).
3. La letra tiene que estar libre en el equipo (quien programa en Delphi suele tener `N:` mapeada a
   su copia de trabajo: el script aborta en vez de tocarla). Un `subst` de esa letra que ya apunta a
   `DELPHI_SRC_PATH` (corrida anterior cortada) se quita.
4. Crea `subst N: <DELPHI_SRC_PATH>`, corre `jvcs <server> -user ... -password ... -input <archivo>`
   con `openproject <p>` y un `getmodule <id> noprompt` por módulo, y quita el `subst` al terminar,
   aunque falle. El archivo de comandos va a `%TEMP%\delphi-sync-*.jvcs` y se borra al final;
   contiene solo comandos de lectura (cualquier otro aborta antes de llamar a `jvcs`).
5. Borra de `DELPHI_SRC_PATH` lo que no sea `.pas`/`.dfm` (los nombres cortados traen de todo) y
   guarda en el estado la versión de cada módulo bajado sin error: no se vuelve a pedir hasta que
   cambie. Después corre `indexar-delphi.ps1`.

Sintaxis de `jvcs` 2.4.5: parámetros con `-` en la línea de comando y sin `-` dentro del archivo de
`-input`; `getmodule` exige `openproject` antes. `jvcs` sale con 0 aunque un comando falle: los
errores se detectan por `[Exception]` en la salida y el módulo se reintenta en la corrida siguiente.

La primera corrida baja ~8200 módulos (unos 8-10 minutos); después, solo lo que cambió. Para probar,
`-Limite <n>` pide como máximo `n` módulos.

Log: `DELPHI_SRC_PATH\_indice\sync.log`, con la password enmascarada (`****`) y solo las líneas de
error de `jvcs`.

Códigos de salida de `sync-delphi.ps1`: 0 sincronizado e indexado, 3 sin módulos para bajar, 1
configuración o validación (no se sincronizó), 2 error de `jvcs` durante la descarga (el estado
guarda lo bajado; no se reindexa), 4 falló el índice.

## 4. Índice

`indexar-delphi.ps1` (lo corre el sync; también a mano, con `-DelphiSrcPath` opcional):

- **Lista de SPs**: `SELECT TRIM(RDB$PROCEDURE_NAME) FROM RDB$PROCEDURES` de DESARROLLO con `isql`,
  en una transacción `READ ONLY`. Host, puerto, base, usuario y charset salen de los `args` de
  `firebird-desarrollo` en `.mcp.json`; la password, de `FIREBIRD_PASSWORD`, pasada a `isql` por
  `ISC_PASSWORD` (no aparece en la línea de comando). Usa el `isql.exe` de mayor versión en
  `Program Files\Firebird` (o `-IsqlExe <ruta>`). Para pruebas, `-ListaSps <archivo>` (un SP por
  línea) evita la base.
- **`sp-usos.json`**: `{ "<SP>": [ { unidad, archivo, formulario, componente, linea, texto, proyecto } ] }`,
  solo SPs con uso. Búsqueda de palabra completa sin distinguir mayúsculas (`PROC_X_DET` no cuenta
  como `PROC_X`). En `.dfm`, componente = `object` abierto más cercano y formulario = clase del objeto
  raíz; en `.pas`, componente = método (`TFrmX.Metodo`) y formulario = su clase.
- **`forms.json`**: `[ { clase, nombre, caption, pas, dfm, proyecto } ]` por cada `.dfm`, para ubicar
  un formulario por el título que ve el usuario.
- **`meta.json`**: fecha de indexado, origen de la lista de SPs y cantidades. Si tiene más de un día,
  los skills confirman con `rg -w -i`.

Rutas relativas a `DELPHI_SRC_PATH`; proyecto = carpeta de primer nivel. Los fuentes se leen como
Windows-1252.

Limitaciones: un SP armado por concatenación (`'PROC_' + x`) no aparece; nombres cortos o genéricos
pueden dar falsos positivos (por eso cada aparición trae la línea).

## 5. Tarea programada diaria

Registrala con tu usuario (toma `JVCS_PASSWORD` y `FIREBIRD_PASSWORD` de tus variables de usuario),
desde PowerShell parado en la carpeta real del repo (no en la unidad virtual `Z:`), ajustando la hora
si hace falta:

```powershell
$script = Join-Path (Get-Location) 'tools\delphi-sync\sync-delphi.ps1'
schtasks /create /tn "JKmate\Sync Delphi" /sc daily /st 13:00 /f /tr "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script"
```

- Corre en tu sesión, con la sesión iniciada: `N:` tiene que estar libre (si no, el sync aborta sin
  tocarla y lo anota en `sync.log`).
- Si a esa hora el equipo está apagado, esa corrida se pierde; los skills igual confirman con
  búsqueda directa cuando el índice tiene más de un día.
- Si la ruta del repo tiene espacios, registrá la tarea desde `cmd` con
  `/tr "powershell.exe ... -File \"<ruta>\sync-delphi.ps1\""`: PowerShell 5.1 pierde las comillas
  internas al pasarlas a `schtasks`.

Probarla y ver el resultado:

```powershell
schtasks /run /tn "JKmate\Sync Delphi"
schtasks /query /tn "JKmate\Sync Delphi" /v /fo list | Select-String 'Último resultado|Last Result'
```

"Último resultado" 0 o 3 es una corrida correcta; cualquier otro valor, mirar `sync.log`.

Para darlo de baja: `schtasks /delete /tn "JKmate\Sync Delphi" /f` y borrar `DELPHI_SRC_PATH`.
