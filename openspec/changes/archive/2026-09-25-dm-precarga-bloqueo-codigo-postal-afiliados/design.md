## Context

Ver proposal.md (Why). Estado actual en `1002011645-crm_datos_afiliados`:

- `codigo_postal` (TEXT, `COD_PROCESO_SISTEMA_CONTROL` 1117410113) se oculta en `inicializarControles()` y solo se
  muestra en `inicializarCamposMexico()` (`FORM_SCRIPTS.js`). `CONTROL_FORM_100202497_CLICK.js` también lo oculta
  cuando se muestran los domicilios de beneficiarios.
- `COD_BARRIO_ONSELECTITEM.js` está entero comentado. Es un intento previo, con `PRJ_TEPIC` y `alert`.
- La colonia se completa de forma programática con `JKSelectInstances["COD_BARRIO"].selectItem(...)` en
  `CONTROL_FORM_100202534_CLICKBUSCAR` y en `CHECKBARRIOTITULAR_CLICK`. `COD_LOCALIDAD_ONSELECTITEM` la limpia con
  `.clean()`. No hay documentación de si `selectItem()`/`clean()` disparan `onSelectItem`
  (`skills/api/api-selectores.md` no lo aclara).
- `PROC_GET_BARRIOS_X_LOCAL_PROV(COD_BARRIO, COD_LOCALIDAD, COD_PROVINCIA)` devuelve `CODIGO_POSTAL VARCHAR(6)`.
  Localidad y provincia se usan como filtros opcionales mediante `COALESCE`.
- El guardado arma `parametros_alta.CODIGO_POSTAL = $("#codigo_postal").val()` a mano, solo si hay `COD_BARRIO`.

## Goals / Non-Goals

**Goals:**
- Un único punto de lógica para "CP según colonia", que se pueda llamar desde el evento de la colonia y desde los
  caminos programáticos.
- Que la carga funcione se dispare o no `onSelectItem` con `selectItem()`/`clean()`.

**Non-Goals:**
- Cambiar el SP, el webservice o el guardado.
- Validar en el servidor que el CP coincida con la colonia.
- Cambiar el comportamiento en instalaciones que no son México, ni el domicilio laboral (`COD_BARRIO_LABORAL`).

## Decisions

1. **Función `cargarCodigoPostalColonia(codBarrio)` en `FORM_SCRIPTS.js`.** La convención JK3 pide que las
   funciones se declaren en `SCRIPT` y que los eventos solo las llamen. La función: sale si no es `PRJ_MEXICO`;
   limpia `#codigo_postal`; si `codBarrio` está vacío, termina; si no, muestra `#LOADING` y llama a
   `WebserviceJKMT.Ejecutar("PROC_GET_BARRIOS_X_LOCAL_PROV", {COD_BARRIO, COD_LOCALIDAD, COD_PROVINCIA}, ...)`.
   Localidad y provincia van como `undefined` si están vacías (sin `null` explícito). Antes de leer `res[0]` se
   chequea que la respuesta no esté vacía. En error: `BSAlert(error)`, sin `alert`.
   - *Alternativa:* dejar la lógica inline en `COD_BARRIO_ONSELECTITEM`. Se descarta porque habría que duplicarla
     en CLICKBUSCAR y en CHECKBARRIO.

2. **Llamadas explícitas, sin depender de que `selectItem()` dispare el evento.** `COD_BARRIO_ONSELECTITEM` llama
   `cargarCodigoPostalColonia(value)`. En `CLICKBUSCAR`, con `PRJ_MEXICO`, se quita la asignación
   `$("#codigo_postal").val(seleccionado.CODIGO_POSTAL)` y, después del `selectItem` de la colonia, se llama
   `cargarCodigoPostalColonia(seleccionado.COD_BARRIO)`. Si el cliente no tiene colonia, el CP queda vacío. Lo mismo
   en `CHECKBARRIOTITULAR_CLICK` (con `codbarrio`, o vacío en la rama de limpiar). En
   `COD_LOCALIDAD_ONSELECTITEM`, cuando se limpia la colonia se llama `cargarCodigoPostalColonia("")`.
   - Si al implementar se confirma que `selectItem()` sí dispara `onSelectItem`, habrá dos llamadas al webservice
     con el mismo resultado. Es inofensivo; si se confirma, se pueden quitar las llamadas explícitas redundantes.
   - *Alternativa:* depender solo del evento. Se descarta porque no hay documentación de ese comportamiento.
   - Hallado durante la implementación y agregado por decisión del desarrollador: `modificamosReg()`, que edita un
     integrante del grupo, llama `cargarCodigoPostalColonia(valor_barrio)` después del `selectItem` de
     `COD_BARRIO`. `limpiarInput()` también limpia `#codigo_postal`.

3. **Bloqueo con `.prop("disabled", true)` en `inicializarCamposMexico()`**, igual que se hace con el campo edad
   (`CONTROL_FORM_100202553`). El guardado lee con `.val()` (jQuery lee controles deshabilitados), así que el dato
   no se pierde.
   - *Alternativa:* `readonly`. Deja seleccionar y copiar el texto, pero visualmente no se distingue de un campo
     editable. Se elige `disabled` por coherencia con el resto del formulario.

4. **Código viejo comentado.** La convención JK3 prohíbe borrar código. El bloque comentado de
   `COD_BARRIO_ONSELECTITEM.js` se conserva con una nota fechada (`// 2026-09-25 - reemplazado por
   cargarCodigoPostalColonia en SCRIPT`) y la llamada nueva va arriba.

5. **Linkear el webservice existente** con `linkear_webservice_formulario` (111741489), sin crear uno nuevo. El
   nombre ya cumple la convención (igual al SP).

## Risks / Trade-offs

- [Carrera asíncrona: el usuario cambia de colonia rápido y una respuesta vieja llega después] → Guardar el
  `codBarrio` pedido y, en el callback, cargar el CP solo si `$("#COD_BARRIO").val()` sigue siendo ese valor.
- [Guardar mientras la consulta del CP todavía está en curso] → `#LOADING` visible durante la llamada, como en el
  resto del formulario. El riesgo es bajo porque la consulta es por PK.
- [La instancia DESARROLLO puede no tener `PRJ_MEXICO` activo] → Testear en una instancia o base con el
  precompilador activo. Si no se puede, dejarlo anotado en la verificación.
- [Con la macro `CRMDOMICIL` = `SOLO_BARRIOS`, `inicializarTodosLosBarrios()` reemplaza `onSelectItem` de
  `COD_BARRIO` por `eventSelBarrio`, y `COD_BARRIO_ONSELECTITEM` deja de ejecutarse] → Por decisión del
  desarrollador, esto queda **fuera de alcance**: en esa modalidad, elegir la colonia a mano no carga el CP. Los
  caminos con llamada explícita (CLICKBUSCAR, CHECKBARRIO, `modificamosReg`) sí lo cargan.
- [Datos incompletos en `BARRIOS`] → Por decisión del usuario, el campo queda vacío y de solo lectura. No se
  mitiga en este change.
