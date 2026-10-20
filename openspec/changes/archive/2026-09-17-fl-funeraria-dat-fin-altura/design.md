## Context

Ver `proposal.md` - Why/What Changes para la motivación. Puntos de partida técnicos relevantes:

- `EXTINTOS.ALTURA_CM` (INTEGER) ya existe en la tabla — no hace falta DDL de columna, solo
  `ALTER PROCEDURE` sobre los dos SPs que hoy no la exponen.
- `PROC_GET_DETALLE_EXT` y `PROC_AM_EXTINTOS_FICHA` usan listas posicionales
  (`SELECT ... INTO ...` / `INSERT (...) VALUES (...)`), no hay binding por nombre.
- El panel "Condiciones físicas y sociales" (`CONTROL_FORM_1123459`) tiene controles con `ORDEN`
  no estrictamente correlativo entre sí (`ddlEstCiv`=1, `ddlProfesion`=1, `ddlOcupacion`=2,
  `txtPes`=3, `ddlCom`=4) — el orden visual real lo define el layout del compilador, no solo el
  campo `ORDEN`.
- `PROC_AM_EXTINTOS_FICHA` se invoca tanto para alta como modificación (`COD_EXTINTO_IN IS NULL` ⇒
  alta); cualquier parámetro nuevo debe cubrir ambas ramas del `IF`.

## Goals / Non-Goals

**Goals:**
- Agregar `ALTURA_CM` a ambos procedures sin romper el binding posicional existente.
- Ubicar el control Altura de forma visualmente contigua a Peso.

**Non-Goals:**
- No se valida rango/formato de Altura (ver proposal.md - Fuera de alcance).
- No se resuelve la inconsistencia general de `ORDEN` del panel — solo se posiciona el control
  nuevo de forma razonable dentro de ese esquema existente.

## Decisions

**Agregar `ALTURA_CM` al final de las listas posicionales, no en medio.**
`PROC_GET_DETALLE_EXT` y `PROC_AM_EXTINTOS_FICHA` usan `SELECT`/`INTO` e `INSERT`/`VALUES`
posicionales. Insertar el campo nuevo en medio de una lista larga (80+ columnas) obliga a
renumerar visualmente todo lo que sigue y aumenta el riesgo de un desalineamiento SELECT↔INTO que
Firebird no siempre detecta en tiempo de compilación de forma obvia. Agregarlo al final de cada
lista (`RETURNS`, `SELECT`, `INTO` en `PROC_GET_DETALLE_EXT`; parámetro de entrada, columna de
`INSERT`, asignación de `UPDATE` en `PROC_AM_EXTINTOS_FICHA`) es un cambio puramente aditivo y de
menor riesgo. Alternativa descartada: insertarlo junto a `PESO`/`TALLA` por prolijidad semántica —
se prioriza seguridad posicional sobre orden estético, dado que ningún consumidor depende del
orden de columnas de un `SELECT *`.

**Nuevo control Altura como control de texto simple (`COD_TIPO_CONTROL` 1), igual que Peso.**
Peso (`txtPes`) es `COD_TIPO_CONTROL` 1 con `RESPONSIVE: col-md-1`. Altura es conceptualmente el
mismo tipo de dato (numérico simple, sin validación especial, ver proposal.md - Fuera de alcance),
así que replica el mismo tipo de control y el mismo ancho.

**Posición del control:** se crea con un `ORDEN` que lo ubique entre `txtPes` (3) y `ddlCom` (4)
dentro de `CONTROL_FORM_1123459`. Dado que el compilador de JK3 resuelve el layout visual final al
compilar (no es un ORDEN estrictamente secuencial hoy en ese panel), la tarea de implementación
verifica el resultado visual con `compilar_y_previsualizar` + lectura de `form.html`/captura de
vista previa en vez de asumir que un valor de `ORDEN` alcanza por sí solo — si el control no queda
inmediatamente al lado de Peso, se ajusta con `mover_control`.

## Risks / Trade-offs

- **[Riesgo] Firebird no siempre falla en compilación si `SELECT`/`INTO` quedan desalineados en
  cantidad de columnas** → Mitigación: agregar el campo nuevo al final de ambas listas en el mismo
  cambio, y verificar el resultado con una lectura real de un extinto de prueba después de aplicar
  el script (no asumir éxito solo porque el `ALTER PROCEDURE` compiló).
- **[Riesgo] Otros 3 formularios (`funeraria_parcelas`, `pedido_placas`, `funeraria_reg_civ`) leen
  `PROC_GET_DETALLE_EXT` vía `select *`** (ver proposal.md - Impact) → Mitigación: el campo nuevo
  es aditivo (riesgo BAJO ya clasificado en Impact), ningún campo existente cambia de nombre/tipo/
  posición semántica; no se requiere tocar esos formularios.
- **[Riesgo] `crear_control` puede reportar `exitoso: false` con `RESULTADO`/`MENSAJE` nulos pese a
  crear el control igual** → Mitigación: no reintentar a ciegas; verificar con
  `obtener_estado_formulario` tras `compilar_y_previsualizar` antes de asumir que falló o de
  reintentar.
- **[Riesgo] El registro de parámetros de un webservice (`PARAMS_METODOS_WEBSERV`) es independiente
  de la firma del SP que invoca** — alterar `PROC_AM_EXTINTOS_FICHA` para que acepte `ALTURA_CM` no
  hace que el webservice `Insertar_Ext_Ficha` lo envíe ni lo reconozca; el SSQL registrado
  (`select * from PROC_AM_EXTINTOS_FICHA(@COD_EXTINTO_IN, ...)`) y la lista de 50 parámetros
  quedan desactualizados si no se tocan aparte → Mitigación: además del `ALTER PROCEDURE`,
  actualizar el SSQL del webservice con `modificar_webservice` y registrar el parámetro con
  `agregar_parametro_webservice` (ver tarea 2).

## Migration Plan

No aplica migración de datos (la columna `EXTINTOS.ALTURA_CM` ya existe y ya puede tener valores
cargados por fuera del formulario). Orden de aplicación:
1. Escribir y aplicar (con confirmación del desarrollador) el script de `ALTER PROCEDURE` sobre
   `PROC_GET_DETALLE_EXT` y `PROC_AM_EXTINTOS_FICHA`.
2. Crear el control Altura y actualizar `eventos/100384966-FORM_SCRIPTS.js`.
3. Compilar y verificar visualmente + funcionalmente (alta, modificación, ficha ya cargada) antes
   de dar la tarea por terminada.

Rollback: revertir el `ALTER PROCEDURE` a la versión anterior (ambos cambios son aditivos, así que
un rollback del SP no rompe el resto de la ficha) y eliminar el control Altura con
`eliminar_control`.
