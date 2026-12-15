## Context

Ver `proposal.md` - Why/What Changes para la motivación. Puntos de partida técnicos relevantes:

- `EXTINTOS.RESOLUCION_SANITARIA` **no existe todavía** — a diferencia del precedente
  `ALTURA_CM` (change `fl-funeraria-dat-fin-altura`), acá hace falta DDL de columna nueva además
  del `ALTER PROCEDURE` sobre los dos SPs.
- `PROC_GET_DETALLE_EXT` y `PROC_AM_EXTINTOS_FICHA` usan listas posicionales
  (`SELECT ... INTO ...` / `INSERT (...) VALUES (...)` / `UPDATE ... SET`), no hay binding por
  nombre — confirmado via `extract_ddl`.
- El panel "Datos de certificado y acta de defunción" (`CONTROL_FORM_1123454`) tiene un único DIV
  contenedor (`CONTROL_FORM_111747241`) con los controles de certificado/acta en `RESPONSIVE:
  col-md-3`, `ORDEN` 1 a 10 y 12 (`ORDEN` 11 está libre, de un control eliminado previamente):
  `txtCerPor`(1), `txtNroCer`(2), `txtCodBra`(3), `selRegistroCivil`(4), `fechaIngresoActa`(5),
  `txtActaDefuncion`(6, Tomo), `txtSerieDefuncion`(7), `txtNroActaDefuncion`(8),
  `txtAnioActaDefuncion`(9), `fechaEntregaActa`(10), `txtEntregado`(12).
- `PROC_AM_EXTINTOS_FICHA` se invoca tanto para alta como modificación (`COD_EXTINTO_IN IS NULL` ⇒
  alta); cualquier parámetro nuevo debe cubrir ambas ramas del `IF`.

## Goals / Non-Goals

**Goals:**
- Agregar `RESOLUCION_SANITARIA` de punta a punta (tabla, ambos procedures, ambos webservices,
  control) sin romper el binding posicional existente de los SPs.
- Ubicar el control Resolución Sanitaria de forma visualmente contigua a los demás datos de
  certificado/acta de defunción, como fila completa dado que es texto libre de hasta 200
  caracteres (ver mockup en `proposal.md`).

**Non-Goals:**
- No se valida formato/estructura de la Resolución Sanitaria más allá del límite de 200 caracteres
  (ver proposal.md - Fuera de alcance).
- No se replica el campo en otros formularios que también leen `EXTINTOS`/`PROC_GET_DETALLE_EXT`
  (ver proposal.md - Fuera de alcance).

## Decisions

**Agregar `RESOLUCION_SANITARIA` al final de las listas posicionales, no en medio.**
`PROC_GET_DETALLE_EXT` y `PROC_AM_EXTINTOS_FICHA` usan `SELECT`/`INTO` e `INSERT`/`VALUES`/`UPDATE`
posicionales con 90+ campos. Insertar el campo nuevo en medio obliga a renumerar visualmente todo
lo que sigue y aumenta el riesgo de un desalineamiento `SELECT`↔`INTO` que Firebird no siempre
detecta en tiempo de compilación de forma obvia (mismo criterio aplicado en `ALTURA_CM`). Agregarlo
al final de cada lista (`RETURNS`, `SELECT`, `INTO` en `PROC_GET_DETALLE_EXT`; parámetro de
entrada, columna de `INSERT`, asignación de `UPDATE` en `PROC_AM_EXTINTOS_FICHA`) es un cambio
puramente aditivo y de menor riesgo. Alternativa descartada: insertarlo junto a los demás campos de
certificado/acta por prolijidad semántica — se prioriza seguridad posicional, dado que ningún
consumidor depende del orden de columnas de un `SELECT *`.

**Columna `EXTINTOS.RESOLUCION_SANITARIA VARCHAR(200)`, nullable, sin default.**
Coincide con el tipo/longitud pedido en la tarea (#6323) y con el límite de 200 caracteres del
control del formulario. Nullable porque la mayoría de los extintos ya cargados no van a tener este
dato retroactivamente, y el criterio de aceptación exige que la ficha existente sin el campo siga
funcionando sin romperse.

**Nuevo control Resolución Sanitaria como control de texto simple (`COD_TIPO_CONTROL` 1),
`RESPONSIVE: col-md-12`, al final del DIV (`ORDEN` 13).**
Es texto libre de hasta 200 caracteres (no un dato corto tipo Tomo/Serie), por lo que se le da el
ancho completo de la fila en vez de `col-md-3` como el resto de los campos cortos del panel — así
queda legible sin truncar visualmente, igual que se ve en el mockup de `proposal.md`. Se usa
`ORDEN` 13 (después de `txtEntregado`=12) en vez de reutilizar el `ORDEN` 11 libre, porque ese
hueco corresponde a un control eliminado y no hay garantía de que esté realmente vacío en el layout
compilado; evita asumir sobre un ORDEN history.

## Risks / Trade-offs

- **[Riesgo] Firebird no siempre falla en compilación si `SELECT`/`INTO` quedan desalineados en
  cantidad de columnas** → Mitigación: agregar el campo nuevo al final de ambas listas en el mismo
  cambio, y verificar el resultado con una lectura real de un extinto de prueba después de aplicar
  el script (no asumir éxito solo porque el `ALTER PROCEDURE`/`ALTER TABLE` compiló).
- **[Riesgo] El registro de parámetros de un webservice (`PARAMS_METODOS_WEBSERV`) es independiente
  de la firma del SP que invoca** — alterar `PROC_AM_EXTINTOS_FICHA`/`PROC_GET_DETALLE_EXT` para
  que acepten/devuelvan `RESOLUCION_SANITARIA` no hace que `Insertar_Ext_Ficha`/`Get_Dat_Fin` lo
  envíen ni lo reconozcan automáticamente → Mitigación: además del `ALTER PROCEDURE`, actualizar el
  SSQL de ambos webservices y registrar el parámetro/columna de salida con `agregar_parametro_
  webservice` (ver tasks.md).
- **[Riesgo] `crear_control` puede reportar `exitoso: false` con `RESULTADO`/`MENSAJE` nulos pese a
  crear el control igual** (ver memoria de proyecto) → Mitigación: no reintentar a ciegas; verificar
  con `obtener_estado_formulario` tras `compilar_y_previsualizar` antes de asumir que falló o de
  reintentar.
- **[Riesgo] `ORDEN` 11 libre en el panel puede confundir al posicionar el control nuevo** →
  Mitigación: usar `ORDEN` 13 (al final) y verificar el resultado visual real con
  `compilar_y_previsualizar` + lectura de `form.html`/captura de vista previa, ajustando con
  `mover_control` si no queda donde se espera.

## Migration Plan

1. Escribir y aplicar (con confirmación del desarrollador) el script de `ALTER TABLE` (columna
   nueva) y `ALTER PROCEDURE` sobre `PROC_GET_DETALLE_EXT` y `PROC_AM_EXTINTOS_FICHA`.
2. Actualizar los webservices `Get_Dat_Fin` e `Insertar_Ext_Ficha` (SSQL + parámetro/columna
   nuevos).
3. Crear el control Resolución Sanitaria en `abm/funeraria_dat_fin` y linkearlo al dataset.
4. Compilar y verificar visualmente + funcionalmente (alta, modificación, ficha ya cargada) antes
   de dar la tarea por terminada.

Rollback: revertir el `ALTER PROCEDURE`/quitar la columna a la versión anterior (todos los cambios
son aditivos, así que un rollback no rompe el resto de la ficha) y eliminar el control con
`eliminar_control`.
