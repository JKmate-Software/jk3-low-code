## Context

Ver `proposal.md` — Why/What Changes para la motivación completa. Este documento cubre solo el
"cómo", apoyado en dos hallazgos de investigación sobre el formulario real
(`100384967-funeraria_des_fin`) que condicionan la implementación:

1. El panel "Vehículos" existente (`CONTROL_FORM_1123474`, con `txtCanCar`/`txtCanFur`/`txtCanPor`/
   `txtCanAco`/`txtCanRem`) y los dropdowns de Cortejo/Agenda (`ddlCor`/`ddlAgeCoc`) están todos
   anidados dentro de un mismo DIV de nivel superior, `CONTROL_FORM_10008357`
   ("Cortejo y Agenda de Vehículos"). En `eventos/100384967-FORM_ONLOAD.js` (líneas 93-97), cuando
   `existePrecompilador("PRJ_FUTURO")` es verdadero, ese DIV completo se oculta con
   `$("#CONTROL_FORM_10008357").hide()`. Es decir: hoy, los clientes `PRJ_FUTURO` no ven ninguno
   de los 5 campos de vehículos existentes ni Cortejo/Agenda.
2. El guardado (`eventos/100384967-FORM_SCRIPTS.js`, ~línea 399-403) no siempre llama al
   webservice `Insertar_Dest_Final`: bajo `existePrecompilador("PRJ_FUTURO")` cambia el nombre a
   `Insertar_Dest_Final_Futuro`. Confirmado por tool MCP (`consultar_webservice_por_nombre`) que
   ambos webservices envuelven el mismo procedure `PROC_INGRESAR_DATOS_SERV_CALLE` con el mismo
   set de parámetros (orden levemente distinto). `Insertar_Dest_Final_Futuro` no está declarado
   en `dependencias/dependencias.json` de este formulario pese a usarse activamente.

## Goals / Non-Goals

**Goals:**
- Que "Cantidad de Coronas" y "Utiliza Minibus" sean visibles y se guarden solo para clientes
  `PRJ_FUTURO`, reutilizando el panel existente "Cortejo y Agenda de Vehículos"
  (`CONTROL_FORM_10039383`) como contenedor — decisión explícita del desarrollador. Para esos
  mismos clientes, el resultado visual de que Vehículos/Kilometraje/Cortejo/Agenda queden ocultos
  se mantiene igual que hoy, aunque cambia el mecanismo (ver Decisión 1).
- Mantener ambos webservices (`Insertar_Dest_Final` e `Insertar_Dest_Final_Futuro`) alineados en
  firma, ya que envuelven el mismo procedure.

**Non-Goals:**
- No se cambia el resultado visual ya existente de que `PRJ_FUTURO` oculte Vehículos/Cortejo/Agenda
  — solo cambia el mecanismo de ocultación (de "ocultar el DIV padre completo" a "ocultar el DIV
  interno de contenido preexistente"), para poder reusar el panel como contenedor de los 2 campos
  nuevos.
- No se linkea `Insertar_Dest_Final_Futuro` en `dependencias/dependencias.json` (queda señalado
  como hallazgo para decisión del desarrollador, no se resuelve automáticamente).
- No se migra `PROC_INGRESAR_DATOS_SERV_CALLE` al contrato `RESULTADO`/`MENSAJE_ERROR` — el
  procedure ya es preexistente y usa su propio patrón `COD_ERROR`; tocar ese contrato excede el
  alcance de agregar 2 parámetros.

## Decisions

### 1. Reusar el panel existente `CONTROL_FORM_10039383` ("Cortejo y Agenda de Vehículos") como contenedor
**Decisión (ajustada a pedido explícito del desarrollador, reemplaza una decisión anterior de este
documento que optaba por un contenedor nuevo hermano de `CONTROL_FORM_10008357`):** los 2 controles
nuevos se crean en un DIV nuevo (`DIVCORMINI`), pero anidado **dentro** de
`CONTROL_FORM_10039383` (`COD_PROCESO_SIST_CONTROL_PADRE = 10039383`), como hermano del DIV
`CONTROL_FORM_1123468` que ya envuelve todo el contenido preexistente de ese panel (Cantidad de
Vehículos, Kilometraje, Cortejo, Agenda Coches).

**Cómo se resuelve la ocultación en cascada** (la razón por la que la decisión anterior descartaba
anidar acá): hoy `FORM_ONLOAD.js` oculta `CONTROL_FORM_10039383` incondicionalmente (línea 3) y,
dentro del bloque `PRJ_FUTURO`, oculta además su DIV padre `CONTROL_FORM_10008357` completo
(línea 96) — cualquier hijo nuevo de `CONTROL_FORM_10039383` heredaría esa ocultación para
exactamente los clientes a quienes estos 2 campos sí les tienen que quedar visibles. Se resuelve
así:
- Se elimina la línea `$("#CONTROL_FORM_10008357").hide();` del bloque `PRJ_FUTURO` — ya no hace
  falta ocultar el DIV padre.
- Dentro del mismo bloque `PRJ_FUTURO`, se agrega `$("#CONTROL_FORM_10039383").show();` (revierte
  el `.hide()` incondicional de la línea 3 para estos clientes) y
  `$("#CONTROL_FORM_1123468").hide();` (oculta de una sola vez las 4 secciones preexistentes:
  Cantidad de Vehículos, Kilometraje, Cortejo, Agenda Coches).
- `DIVCORMINI` no necesita mostrarse/ocultarse explícitamente: al ser hijo directo de
  `CONTROL_FORM_10039383`, hereda la visibilidad de ese panel.
- Para clientes sin `PRJ_FUTURO`: sin cambios de comportamiento — `CONTROL_FORM_10039383` sigue
  oculto por la línea 3 incondicional, ocultando con él a `DIVCORMINI` y a todo el contenido
  preexistente, exactamente igual que hoy.

**Trade-off aceptado:** el panel se sigue titulando "Cortejo y Agenda de Vehículos" pero, para
`PRJ_FUTURO`, mostrará únicamente los 2 campos nuevos (coronas/minibus) — el título queda
desalineado con el contenido visible para ese circuito. El desarrollador decidió aceptar este
trade-off en vez de crear un contenedor nuevo con su propio título (ver Risks).

### 2. Reusar el mismo bloque `if (existePrecompilador("PRJ_FUTURO"))` ya existente en `FORM_ONLOAD.js`
**Decisión:** en vez de agregar un segundo `if (existePrecompilador("PRJ_FUTURO"))`, se agrega
`$("#DIVCORMINI").hide();` junto al `$("#DIVMISA").hide();` existente (oculto por defecto para
todos), y `$("#DIVCORMINI").show();` dentro del bloque `PRJ_FUTURO` ya existente (líneas 93-113),
mismo patrón que ya usa esa función con `$("#chkMis").parent().show()`. Evita duplicar la
condición y mantiene toda la lógica de precompilador de este evento en un solo lugar.

### 3. Nombres de control
Siguiendo el patrón corto ya usado en este formulario (`txtCanCar`, `txtCanFur`, `chkMis`):
- "Cantidad de Coronas" → `txtCanCor` (INPUT INT, tipo de control 24, mismo tipo que
  `txtCanCar`/`txtCanFur`/etc.)
- "Utiliza Minibus" → `chkMinibus` (INPUT CHECK, tipo de control 2, mismo tipo que `chkMis`)

### 4. Ambos webservices reciben los 2 parámetros nuevos, aunque solo uno se use en la práctica
**Decisión:** agregar `CANTIDAD_CORONAS` y `UTILIZA_MINIBUS` tanto a `Insertar_Dest_Final` como a
`Insertar_Dest_Final_Futuro` (MCP `agregar_parametro_webservice` en ambos).

**Por qué:** ambos envuelven el mismo `PROC_INGRESAR_DATOS_SERV_CALLE` — si el procedure gana 2
parámetros nuevos, cualquier webservice que lo invoque sin pasarlos rompe. Como
`Insertar_Dest_Final_Futuro` es el que efectivamente usan los clientes `PRJ_FUTURO` (únicos que
ven los controles nuevos), `FORM_SCRIPTS.js` solo necesitaría enviarlos ahí en la práctica — pero
mantener ambos webservices alineados en firma evita que `Insertar_Dest_Final` quede con una firma
desincronizada de su propio procedure. `JKMT_DONDE_SE_USA('PROC_INGRESAR_DATOS_SERV_CALLE', ...)`
confirma que no hay otros consumidores fuera de este formulario.

### 5. Columnas y parámetros nuevos: tipos y naming
Siguiendo `firebird-conventions`: `CANTIDAD_CORONAS INTEGER DEFAULT 0` (mismo patrón que
`CANTIDAD_ACOMPANANTES`) y `UTILIZA_MINIBUS SMALLINT DEFAULT 0` (mismo patrón que
`GRABADO_PLACA`/`RETIRAR_CRISTO`, flag booleano `SMALLINT`). Ambos nombres están dentro del
límite de 31 caracteres y no son palabras reservadas. `PROC_INGRESAR_DATOS_SERV_CALLE` mantiene
su contrato de retorno actual (`COD_ERROR INTEGER`, sin `RESULTADO`/`MENSAJE_ERROR`) — no se
introduce un contrato nuevo para 2 parámetros agregados a un procedure ya existente.

## Risks / Trade-offs

- **[Riesgo] Agregar parámetros de entrada a `PROC_INGRESAR_DATOS_SERV_CALLE` es ALTO según la
  matriz de riesgo del equipo** (agregar parámetro de entrada = ALTO) → **Mitigación:** los 2
  parámetros nuevos van al final de la firma existente con posición nueva pero
  `JKMT_DONDE_SE_USA` confirmó que los únicos 2 consumidores (`Insertar_Dest_Final` e
  `Insertar_Dest_Final_Futuro`) se actualizan en el mismo change; no quedan llamadores huérfanos.
- **[Riesgo] `Insertar_Dest_Final_Futuro` no está en `dependencias/dependencias.json`** → ya se
  modifica en este change sin estar declarado como dependencia formal del formulario →
  **Mitigación:** se señala explícitamente en el resumen final de la propuesta para que el
  desarrollador decida si linkearlo (no se linkea automáticamente, siguiendo la regla de
  dependencias faltantes de `AGENTS.md`).
- **[Riesgo] Título del panel desalineado con su contenido para `PRJ_FUTURO`:** "Cortejo y Agenda
  de Vehículos" mostrará solo coronas/minibus para esos clientes, con Cortejo/Agenda/Vehículos
  ocultos dentro del mismo panel → **Mitigación:** ninguna aplicada — trade-off aceptado
  explícitamente por el desarrollador; queda como nota para una eventual revisión de UX futura,
  fuera de alcance de este change.
- **[Riesgo] Layout:** `DIVCORMINI` queda anidado dentro de `CONTROL_FORM_10039383` como hermano de
  `CONTROL_FORM_1123468` — su posición visual dentro del panel depende del `ORDEN` que se le
  asigne al crearlo. Hay que verificar visualmente con `compilar_y_previsualizar` +
  `capturar_vista_previa_formulario` que, para `PRJ_FUTURO`, el panel muestre los 2 campos nuevos
  con el contenido preexistente (`CONTROL_FORM_1123468`) correctamente oculto.

## Migration Plan

1. Redactar el script de `ALTER TABLE` + `CREATE OR ALTER PROCEDURE` en
   `db-scripts/funeraria_des_fin/pendientes/` (no ejecutar sin confirmación explícita).
2. Una vez aplicado el script en BD, crear el DIV nuevo `DIVCORMINI` (hijo de
   `CONTROL_FORM_10039383`) + `txtCanCor` + `chkMinibus` dentro de él (MCP `crear_control`).
3. Agregar los 2 parámetros a ambos webservices (MCP `agregar_parametro_webservice`).
4. Editar `FORM_ONLOAD.js` (quitar el hide de `CONTROL_FORM_10008357` del bloque `PRJ_FUTURO`;
   agregar ahí mismo el show de `CONTROL_FORM_10039383` y el hide de `CONTROL_FORM_1123468`) y
   `FORM_SCRIPTS.js` (sumar los 2 valores a `parametros` antes de `WebserviceJKMT.Ejecutar`).
5. `compilar_y_previsualizar` + verificación visual y de `form.json`.

No aplica rollback más allá de revertir el script de BD (columnas `DEFAULT 0`, no rompen filas
existentes) y deshacer los cambios de estructura/eventos si algo falla en verificación.
