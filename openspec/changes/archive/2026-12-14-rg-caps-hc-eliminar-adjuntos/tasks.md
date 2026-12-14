## 1. Verificaciones previas

- [x] 1.1 Buscar consumidores Delphi de `PROC_GET_INFORMES_ADJUNTOS_HC` y `PROC_DAR_BAJA_ARCHIVOS_INF_HC`
  con búsqueda directa de palabra completa sobre `.pas`/`.dfm` de `DELPHI_SRC_PATH` (el índice no los
  tiene porque no existían en DESARROLLO). Verificación: resultado anotado en `proposal.md` (Impact).
  Si aparece un consumidor de `PROC_DAR_BAJA_ARCHIVOS_INF_HC`, pausar: cambia su salida.
- [x] 1.2 Confirmar que el respaldo `db-scripts/historias_clinicas/rollback/00-archivos-informes-hc-columnas-baja-rollback.sql`
  sigue siendo el estado de DESARROLLO: `ARCHIVOS_INFORMES_H_C` sin `ELIMINADO`/`COD_USUARIO_ELIMINA`/
  `FECHA_HORA_ELIMINA` ni `FK_ARCHIVOS_INF_H_C_USUELIM`, y sin `TR_ARCHIVOS_INFORMES_H_C_BI_UPD`,
  `PROC_GET_INFORMES_ADJUNTOS_HC` ni `PROC_DAR_BAJA_ARCHIVOS_INF_HC`. Verificación: `SELECT` sobre
  `RDB$RELATION_FIELDS`/`RDB$TRIGGERS`/`RDB$PROCEDURES` por `firebird-desarrollo`, sin diferencias.

## 2. Base de datos DESARROLLO

- [x] 2.1 Revisar que `db-scripts/historias_clinicas/rollback/caps-informes-adjuntos-rollback.sql`
  coincida con el DDL actual de los dos SPs en `testing-caps` (`describe-procedure` de
  `firebird-clientes`). Verificación: cuerpos iguales; si difieren, actualizar el respaldo antes del
  grupo 5.
- [x] 2.2 Aplicar `db-scripts/historias_clinicas/pendientes/00-archivos-informes-hc-columnas-baja.sql`
  (columnas de baja y FK). Verificación: `RDB$RELATION_FIELDS` muestra las 3 columnas y
  `RDB$RELATION_CONSTRAINTS` la FK `FK_ARCHIVOS_INF_H_C_USUELIM`.
- [x] 2.3 Aplicar `db-scripts/historias_clinicas/pendientes/01-tr-archivos-informes-hc-baja.sql`.
  Verificación: `TR_ARCHIVOS_INFORMES_H_C_BI_UPD` activo en `RDB$TRIGGERS`.
- [x] 2.6 (se aplica antes de 2.4) Aplicar `db-scripts/historias_clinicas/pendientes/00b-archivos-informes-hc-cod-informe.sql`
  (columna `COD_INFORME_H_C` y FK `FK_ARCHIVOS_INFORMES_H_C` a `INFORMES_HIST_CLINICAS`, como en CAPS;
  agregada al aplicar: la 2.4 falló con "Column unknown A.COD_INFORME_H_C"). Verificación:
  `RDB$RELATION_FIELDS` muestra la columna y `RDB$RELATION_CONSTRAINTS` la FK.
- [x] 2.4 Aplicar `db-scripts/historias_clinicas/pendientes/02-proc-get-informes-adjuntos-hc.sql`.
  Verificación: el SP queda creado y `SELECT * FROM PROC_GET_INFORMES_ADJUNTOS_HC(<cliente>)` corre
  sin error (en DESARROLLO `ARCHIVOS_INFORMES_H_C` está vacía; los datos se prueban en el grupo 6).
- [x] 2.5 Aplicar `db-scripts/historias_clinicas/pendientes/03-proc-dar-baja-archivos-inf-hc.sql`.
  Verificación: invocado con un archivo inexistente devuelve `RESULTADO = 0` y no modifica datos.

## 3. Webservice

- [x] 3.1 Crear y linkear el webservice con `crear_webservice_desde_procedure`
  (`nombreProcedure: PROC_DAR_BAJA_ARCHIVOS_INF_HC`, `formId: 1000010192`). Verificación:
  `consultar_parametros_webservice` muestra `PCOD_ARCHIVO_INFORME_H_C` y `PCOD_USUARIO` con esos
  nombres exactos, y el webservice figura en `dependencias/dependencias.json` del formulario.

## 4. Formulario abm/historias_clinicas

- [x] 4.1 En `JK3-ADA/Forms/1000010192-historias_clinicas/eventos/1000010192-FORM_SCRIPTS.js`
  (evento SCRIPT existente, se edita el `.js`), modificar `modalmisestudios()`:
  - si el usuario no es médico (`_cod_medico` vacío, 0, `null` o `undefined`), la plantilla de fila
    agrega al lado de "Ver" un botón `<i class='fa fa-trash'></i>` que llama a
    `eliminarEstudioAdjunto(<COD_ARCHIVO_INFORME_H_C>, this)`, con el título en `data-titulo`;
  - en la rama sin estudios, además del aviso, `$("#modaldetallemenu").modal('hide')`;
  - el callback de error con `BSAlert` en vez de `alert`.

  Verificación: releer el archivo en frío contra el original y confirmar que no se perdió código fuera
  de la función.
- [x] 4.2 Agregar en el mismo `.js` la función `eliminarEstudioAdjunto(codArchivo, boton)`:
  - `BSConfirm` con el título del estudio;
  - al aceptar, `WebserviceJKMT.Ejecutar('PROC_DAR_BAJA_ARCHIVOS_INF_HC', { PCOD_ARCHIVO_INFORME_H_C, PCOD_USUARIO: CODUSUARIO })`;
  - respuesta vacía o `RESULTADO != 1`: `BSAlert` con `MENSAJE_ERROR`;
  - OK: `BSNotify` y `modalmisestudios()`;
  - `callbackError`: `BSAlert`.

  Verificación: releer en frío; sin `alert`, `fetch` ni `document.getElementById`.
- [x] 4.3 `compilar_y_previsualizar` del formulario 1000010192, esperar `exitoso: true` y releer en frío
  `form.html`. Verificación: `modaldetallemenu` y `btnVerEstudios` siguen presentes, y el script
  contiene `eliminarEstudioAdjunto` (`form.html` no embebe los eventos: se verificó en
  `PROCESOS_SISTEMAS_EVENTOS`, FORM_SCRIPTS versión 43, 49.744 caracteres).

## 5. CAPS (a mano por el desarrollador)

- [x] 5.1 Correr `db-scripts/historias_clinicas/otras-bases/caps-informes-adjuntos.sql` en `testing-caps`
  con el control previo (sección 1 del script) en OK. Lo ejecuta el desarrollador, no el agente.
  Verificación: el desarrollador confirma que lo aplicó, y una consulta de solo lectura por
  `firebird-clientes` muestra `COD_ARCHIVO_INFORME_H_C` en la salida del SP de listado y
  `MENSAJE_ERROR` en el de baja.
- [x] 5.2 Enviar el webservice `PROC_DAR_BAJA_ARCHIVOS_INF_HC` y el formulario 1000010192 a la central
  (`enviar_metodo_webservice_vcs` y `jkmate-form-checkout`, con ok por operación) para que lleguen a
  CAPS. Verificación: `buscar_formulario_vcs` lo muestra liberado con la versión nueva.

## 6. Pruebas funcionales

- [x] 6.1 DESARROLLO, usuario sin `COD_MEDICO` (todos los de DESARROLLO): abrir `abm/historias_clinicas`
  con un paciente con estudios, abrir "Ver Estudios", cancelar una baja (la fila sigue) y confirmar
  otra. Verificación: la fila desaparece, y `ARCHIVOS_INFORMES_H_C` queda con `ELIMINADO = 1`,
  `COD_USUARIO_ELIMINA` y `FECHA_HORA_ELIMINA` cargados.
- [x] 6.2 Llamar de nuevo a la baja del mismo archivo (`execute-query` sobre el SP). Verificación:
  `RESULTADO = 0` "ya fue eliminado".
- [x] 6.3 `testing-caps`, usuario médico (alguno de los 21 con `COD_MEDICO`): la modal no muestra el
  tacho, y el SP invocado con ese `COD_USUARIO` (solo lectura: dentro de una transacción que se
  descarta, o sobre un archivo de prueba) devuelve `RESULTADO = 0`. Verificación: captura de la modal
  y resultado del SP confirmados por el desarrollador.
- [x] 6.4 Borrar el último estudio de un paciente. Verificación: la modal se cierra y aparece el aviso
  de que no hay estudios.

## Testing automatizado (Playwright)

- `historias_clinicas` ya está en `playwright/formularios.json`: el smoke genérico cubre que el
  formulario abra y responda. No hay spec que escribir. Comando: `npm test -- -g "historias_clinicas"`.

## Testing con Claude in Chrome

- Ejercitar 6.1 y 6.4 en DESARROLLO: abrir la modal, cancelar y confirmar el `BSConfirm`, y revisar
  que no queden backdrops colgados al anidar `BSConfirm` sobre `modaldetallemenu`. Si quedan, pasar a
  `BSConfirm2`.

## Verificación manual

- 6.3 en CAPS con un usuario médico real, con confirmación del desarrollador (captura o descripción
  de lo visto).

## Cierre (2026-12-14)

- 5.1: el desarrollador aplicó el script en CAPS producción y lo subió a mano al sistema de scripts.
- 6.1, 6.2 y 6.4: probadas por el desarrollador en testing-caps (en DESARROLLO no había adjuntos).
- 6.3: probada en CAPS con un usuario no médico (JK) y con un usuario médico.
