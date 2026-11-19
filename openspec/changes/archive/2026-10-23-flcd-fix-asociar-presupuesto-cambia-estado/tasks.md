## 1. Base de datos

- [x] 1.1 Aplicar `db-scripts/emision_de_comprobante_v2/pendientes/flcd-fix-asociar-presupuesto-cambia-estado.sql`
  en DESARROLLO (`CREATE OR ALTER PROCEDURE PROC_ASOC_PRESUPUESTO_RECLAMO`, agrega el parámetro
  obligatorio `P_COD_USUARIO`, resuelve la macro `PRESPENTI`, valida tipo de comprobante e inserta el
  hito en `DET_RECLAMOS_CLIENTES` + `MENSAJES_CLIENTES`). Rollback ya extraído en
  `db-scripts/emision_de_comprobante_v2/rollback/flcd-fix-asociar-presupuesto-cambia-estado-rollback.sql`.

## 2. Webservice (`COD_METODO_WEBSERVICE=1704217`, `PROC_ASOC_PRESUPUESTO_RECLAMO`)

- [x] 2.1 `modificar_webservice` sobre `COD_METODO_WEBSERVICE=1704217`: actualizar el SSQL a
  `SELECT * FROM PROC_ASOC_PRESUPUESTO_RECLAMO(@P_COD_RECLAMO, @P_COD_TALONARIO, @P_NRO_COMPROBANTE, @P_COD_USUARIO)`,
  preservando nombre, tipo, descripción y categoría actuales (consultar primero con
  `consultar_webservice_por_nombre` para no pisar esos campos).
- [x] 2.2 `agregar_parametro_webservice` sobre `COD_METODO_WEBSERVICE=1704217`: registrar
  `P_COD_USUARIO` (tipo `Integer`, longitud 0).

## 3. Formulario "Emisión de Comprobante V2" (`abm/emisioncomprobantev2`, COD_PROCESO_SISTEMA=1126613961)

**No está montado en esta instancia de desarrollo (checkout por desarrollador) — bloqueado hasta que
alguien lo tome.** `JKMT_DONDE_SE_USA` confirma un único consumidor: `FORM_SCRIPTS` de este formulario.

- [x] 3.1 `abm/emisioncomprobantev2` SÍ está montado en esta instancia. Ubicado en `FORM_SCRIPTS` el
  llamado a `PROC_ASOC_PRESUPUESTO_RECLAMO` (función `asociarPresupuestoAReclamo`) y agregado el
  usuario logueado como 4º parámetro (`P_COD_USUARIO: User_Data.COD_USUARIO`, mismo patrón global ya
  usado en este formulario).
- [x] 3.2 `compilar_y_previsualizar` de `abm/emisioncomprobantev2` después del cambio: `exitoso: true`.
  `FORM_SCRIPTS.js` no se embebe en `form.html` (librería de funciones cargada aparte, no handler de
  control — confirmado que ningún otro contenido de `FORM_SCRIPTS` aparece ahí tampoco); verificación
  válida es la relectura en frío del `.js`, que confirma `P_COD_USUARIO: User_Data.COD_USUARIO`
  persistido sin pérdida de código circundante.

**Importante**: las tasks 1 y 2 no deben darse por completas/archivadas en producción sin la 3 — hasta
que el formulario pase el usuario, el botón de asociar presupuesto en `abm/emisioncomprobantev2` falla
por falta de un parámetro obligatorio (ver design.md - Risks).

## 4. Verificación manual

- [x] 4.1 Verificación manual confirmada por el desarrollador ("YA PROBE Y QUEDO OK"): desde
  `abm/emisioncomprobantev2`, asociar un comprobante tipo "Presupuesto" a un ticket de prueba y
  confirmar en `abm/misTicketsInterno` que el ticket pasa a la card/bandeja "Esperando al cliente"
  (resultado 8, "PRESUPUESTO PENDIENTE APROBACIÓN").
- [x] 4.2 Verificación manual confirmada por el desarrollador: repetir la asociación del mismo
  comprobante sobre el mismo ticket y confirmar el mensaje de error "El presupuesto ya esta asociado
  al reclamo." (comportamiento ya existente, no se rompió).
- [x] 4.3 Verificación manual confirmada por el desarrollador: intentar asociar un comprobante que no
  sea de tipo "Presupuesto" y confirmar el mensaje "El comprobante relacionado al ticket no es de tipo
  Presupuesto."

## 5. Testing automatizado (Playwright)

`abm/emisioncomprobantev2` ya está en `playwright/formularios.json` (codProcesoSistema 1126613961) —
el spec genérico `playwright/specs/_smoke.spec.js` ya lo cubre (abre/controles responden). No hace
falta un spec puntual nuevo: el cambio es de stored procedure/webservice, no de estructura del
formulario. Correr `npm test -- -g "emisioncomprobantev2"` para confirmar que el smoke sigue en verde
después de aplicar las tasks 1-3 (un verde acá no reemplaza la verificación manual de la sección 4).
