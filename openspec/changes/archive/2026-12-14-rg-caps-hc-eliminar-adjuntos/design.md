## Context

Motivación en `proposal.md` (Why). Requisitos en `specs/historias_clinicas/eliminar-estudio-adjunto/spec.md`.

- **Cómo se arma la modal.** `modalmisestudios()` (`1000010192-FORM_SCRIPTS.js:1019`) llama a
  `getInformesAdjuntosXClientes` (`SELECT * FROM PROC_GET_INFORMES_ADJUNTOS_HC(@COD_CLIENTE_ENTRA)`) y
  arma cada fila como HTML, con plantilla `[MARCADOR]` + `.replace()`, en `#body_grilla_modal` de
  `modaldetallemenu`. El botón "Ver" es un `<button>` dentro de esa plantilla.
- **Sesión.** `FORM_SCRIPTS.js` ya guarda en `_cod_medico` el valor de `user.COD_MEDICO`; si viene `""`
  o 0, oculta `BTN_VOLVER`. `CODUSUARIO` sale de la sesión `Usuario`. El formulario no exige ser médico
  para abrirse.
- **CAPS (`testing-caps`).** Ya tiene el modelo de baja completo:
  - columnas `ELIMINADO` (`T_BOOLEAN_NULL`, `DEFAULT 0`), `COD_USUARIO_ELIMINA` (`T_CLAVE_UNICA`, con
    FK `FK_ARCHIVOS_INF_H_C_USUELIM` a `USUARIOS`) y `FECHA_HORA_ELIMINA` (`T_FECHA_HORA`);
  - trigger `TR_ARCHIVOS_INFORMES_H_C_BI_UPD` (BEFORE UPDATE), que completa la fecha;
  - `PROC_GET_INFORMES_ADJUNTOS_HC`, que ya filtra eliminados;
  - `PROC_DAR_BAJA_ARCHIVOS_INF_HC`, sin validaciones y sin uso.
- **DESARROLLO.** Tiene `ARCHIVOS_INFORMES_H_C` sin esas tres columnas, sin `COD_INFORME_H_C`
  (que en CAPS tiene FK `FK_ARCHIVOS_INFORMES_H_C` a `INFORMES_HIST_CLINICAS`), sin el trigger y sin
  los dos SPs. La tabla está vacía, e `INS_ARCHIVOS_INFORMES_H_C` es una versión vieja que no usa
  `COD_INFORME_H_C`. La falta de `COD_INFORME_H_C` apareció al aplicar (script `00b`). Por eso hoy "Ver Estudios" falla en DESARROLLO: el webservice existe pero el SP no. Los dominios
  y `USUARIOS.COD_MEDICO` sí existen.

## Goals / Non-Goals

**Goals:**
- Dejar DESARROLLO con el mismo modelo de baja que CAPS, para probar y para que la migración central
  lo lleve a otras bases.
- Que la regla "solo no médicos" la imponga la base, además de la UI.

**Non-Goals:**
- Un permiso configurable por usuario o perfil: el criterio es `COD_MEDICO` nulo.
- Agregar la baja en otros formularios que usan el mismo listado.

## Decisions

1. **Reusar `PROC_DAR_BAJA_ARCHIVOS_INF_HC` en vez de crear un `PROC_DEL_*` nuevo.**
   - Ya existe en CAPS con la semántica correcta (baja lógica) y sin consumidores. Crear otro dejaría
     dos SPs para lo mismo.
   - El prefijo no sigue la convención (`PROC_DEL_`), pero renombrarlo no aporta y obligaría a borrar
     el viejo en CAPS.
   - Se mantienen sus parámetros `PCOD_ARCHIVO_INFORME_H_C`/`PCOD_USUARIO`. La salida pasa al contrato
     estándar `RESULTADO SMALLINT`/`MENSAJE_ERROR VARCHAR(500)`, en lugar de `MENSAJE VARCHAR(50)`.
     Se puede porque nadie lo consume.
   - El webservice se llama igual que el SP, según la convención.
2. **Validar en el SP con `IF` y el contrato `RESULTADO = 0`, sin `WHEN ... DO`.**
   - Valida: parámetros, usuario inexistente, usuario médico (`COD_MEDICO IS NOT NULL`), archivo
     inexistente y archivo ya eliminado.
   - El `UPDATE` se hace solo si pasan todas las validaciones. Los errores de la base se propagan.
   - Alternativa descartada: validar solo en JS, ocultando el botón. Se saltea llamando al webservice
     desde la consola.
3. **"Es médico" en JS: `_cod_medico` vacío, 0, `null` o `undefined` cuenta como no médico.**
   - No se verificó qué devuelve la sesión para un usuario sin médico, así que se cubren todas las
     variantes.
   - La UI es solo conveniencia: si se equivoca, el SP rechaza. El botón se agrega en la plantilla
     solo cuando corresponde, en lugar de agregarlo siempre y ocultarlo.
   - Riesgo de carrera: `user.COD_MEDICO` se lee de forma asíncrona al cargar. Si el usuario abre la
     modal antes de que responda, `_cod_medico` está sin definir y se mostraría el tacho a un médico.
     El SP igual lo rechaza. Es improbable, porque la modal se abre con un clic posterior a la carga.
4. **Clave del archivo en el HTML.**
   - `COD_ARCHIVO_INFORME_H_C` va como argumento numérico del `onclick`. El título va en un atributo
     `data-titulo`, escapado, para el texto del `BSConfirm`. No se interpolan títulos dentro de JS
     inline, porque una comilla en el título rompería el `onclick`.
5. **Recarga.** Después de una baja OK se llama de nuevo a `modalmisestudios()`.
   - Hoy, si no hay estudios, muestra el aviso pero no cierra la modal, que quedaría abierta con la
     lista vieja. Por eso esa rama también ejecuta `$("#modaldetallemenu").modal('hide')`.
   - En la apertura normal (modal todavía cerrada), ese `hide` no tiene efecto.
6. **`PROC_GET_INFORMES_ADJUNTOS_HC`: agregar `COD_ARCHIVO_INFORME_H_C` como última salida y limpiar
   variables.**
   - Antes del `SELECT` interno, `COD_TIPO_INFORME` y `TIPO_INFORME` se ponen en NULL.
     `FECHA_INFORME` vuelve a tomar `A.FECHA_CARGA` en cada vuelta del `FOR`, como ya hace.
   - El resto de la firma y el orden de salidas no cambian: los consumidores usan `SELECT *` y leen
     por nombre.
7. **Dónde va cada script.**
   - DESARROLLO, por el flujo normal en `db-scripts/historias_clinicas/pendientes/`: tabla, trigger y
     SPs con `CREATE OR ALTER`, que en DESARROLLO son altas.
   - CAPS, en `db-scripts/historias_clinicas/otras-bases/`, a mano, con el mismo cuerpo de los SPs.
   - Para CAPS hace falta respaldo porque se pisan objetos existentes: va en
     `rollback/caps-informes-adjuntos-rollback.sql`, con el DDL actual leído de `testing-caps`.
   - El cuerpo de los SPs es idéntico en las dos bases, así que la versión de CAPS se copia del pendiente
     de DESARROLLO.
8. **Confirmación con `BSConfirm`.** La modal de `BSConfirm` (`#bsmsg-confirm`) se abre encima de
   `modaldetallemenu`. Si al probar el backdrop o el foco quedan mal, se usa `BSConfirm2`, que la API
   documenta para anidar.

## Risks / Trade-offs

- [El `ALTER TABLE` en DESARROLLO falla si alguna columna ya existe] → El script consulta
  `RDB$RELATION_FIELDS` antes. Si hay columnas presentes, se ajusta el script con un ok nuevo, no se
  fuerza.
- [La FK `COD_USUARIO_ELIMINA` → `USUARIOS` en DESARROLLO falla si hay datos huérfanos] → La columna es
  nueva y queda nula en todas las filas: no hay huérfanos.
- [El archivo físico queda en el servidor] → Es intencional (auditoría clínica). Queda fuera de alcance.
- [Consumidores Delphi no verificados con búsqueda directa] → El índice no tiene los SPs (no existían en
  DESARROLLO). La task 1.1 hace la búsqueda directa antes de aplicar nada.
- [CAPS producción] → Los scripts de `otras-bases/` los corre el desarrollador en `testing-caps` y,
  validado, en producción. Nunca el agente.

## Migration Plan

1. DESARROLLO: aplicar los scripts de `pendientes/` en orden (columnas → trigger → SP listado → SP baja)
   con `jkmate-apply`, que pide ok explícito.
2. Crear el webservice y editar el JS. Probar en DESARROLLO.
3. CAPS: el desarrollador corre `otras-bases/caps-informes-adjuntos.sql` en `testing-caps` con el
   respaldo guardado. Se valida y después va a producción.
4. Rollback CAPS: correr `rollback/caps-informes-adjuntos-rollback.sql`, que restaura los dos SPs
   originales. En DESARROLLO, el `DROP` inverso está en el encabezado de cada pendiente.
5. Formulario: enviarlo a la central con `jkmate-form-checkout` al terminar.
