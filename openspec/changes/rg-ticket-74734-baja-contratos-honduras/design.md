## Context

Motivación en `proposal.md`; comportamiento en `specs/baja_contratos/eliminacion-contrato-honduras/spec.md`.

**Referencia Delphi** (`DELPHI_SRC_PATH` = `C:\Delphi`): `moduloparque\EliminacionContratos.pas` y
`moduloparque\EliminacionContratos.dfm` (clase `TFormEmininacionContratos`, título "Eliminación
Contrato", coincide con la captura del ticket). El botón "Aceptar" de la captura es `BtnBorrar`
(`Caption = '&Aceptar'`); `AccionAceptarExecute` está todo comentado. Lógica que se reutiliza:

- `BtnBorrarClick` → `PermitirEliminacion` (inhumaciones por `CONTRATOS_LUGAR`/`LUGAR_INHUMACION` y
  títulos con `COD_MOTIVO_REIMPRESION IS NULL`) → `CuotasAbonadas` → confirmación → `RealizarAnulacion`.
- `FichaSeleccion`: filtros de estado de lugar (`ESTADOS_LUGARES.DISPONIBLE_VENTA = 1`) y de parcela
  (`DISPONIBLE_VENTA = 1 AND PERMANENTE = 1 AND ASOCIADO_A_* = 0`).
- `RealizarAnulacion` (SQL inline, sin SP): `UPDATE LUGAR` de toda la parcela, `INSERT
  HIST_ESTADOS_PARCELAS` ('Baja de contrato'), `UPDATE PARCELA` limpiando asociados, `DELETE FROM
  CONTRATOS`. También borraba `CONFIG_CUOTAS_PERIODICAS`, `CREDITOS` y `PLANES_VENTAS` por
  `COD_CONTRATO_REFERENCIA`, que no aplica en Honduras.
- Bugs que no se replican: `if not X = 0` (nunca bloquea) y cuotas buscadas por
  `PLANES_VENTAS.COD_CONTRATO_REFERENCIA` (ningún contrato de Honduras lo tiene).

**No existe un SP de Honduras para esto**: se buscó en `honduras-test` y DESARROLLO por nombre
(baja/elim/anul/resc/borr + contrato, "HONDURAS") y por contenido (`DELETE FROM CONTRATOS`,
'Baja de contrato'); `PROC_BAJA_CONTRATOS2`/`_ANT` son bajas lógicas con NC.

**FKs hacia `CONTRATOS` en `honduras-test`**: en cascada `CONTRATOS_CLIENTES`, `CONTRATOS_PARCELAS`
(y desde ahí `CONTRATOS_LUGAR`), `CONTRATOS_ALICUOTAS`, `CONTRATOS_FIRMAS`, `TITULO`,
`SEMI_CONTRATOS_CLIENTES` y `PLANES_VENTAS` por `COD_CONTRATO` (ningún plan de Honduras lo tiene:
0 de 87.329 contratos). Sin cascada (bloquean el borrado): `CONTRATOS_DESCUENTOS`,
`CONTRATOS_ESCANEOS`, `SERVICIOS_SEPELIOS_CONTRATOS`, `LIQUIDACIONES_CONTRATOS`,
`HIST_CONTRATOS_CLIENTES`, `CONTRATOS_AUDITADOS`, entre otras. `CONTRATOS` no tiene trigger de borrado.

**Formulario actual**: Grabar (`CONTROL_FORM_10038791_CLICK`) llama a `validarBajaContrato()`, que
solo valida `ddlEstPar` y llama a `PROC_CTRL_MSG_CONTRATO_BAJA` → `continuarBaja()`. `validarCampos()`
no se invoca desde ningún lado. Los combos `ddlEstPar` y `ddlEstLug` filtran solo por
`DISPONIBLE_VENTA = 1`.

## Goals / Non-Goals

**Goals:**
- Rama Honduras aislada: ningún cambio de comportamiento para otros precompiladores.
- Paridad con el Delphi salvo los bugs y lo que decidió la tarea #7091.
- Rastro de auditoría que sobreviva al borrado físico.

**Non-Goals:**
- Grillas de la captura (Configuraciones, Planes Ventas, Créditos, Clientes).
- Recorrer todas las parcelas del contrato o limpiar huérfanos que dejó el Delphi.
- Pantalla o reporte de consulta de `CONTRATOS_ELIMINADOS` (se consulta por SQL o en un change futuro).
- Reemplazar `alert(error)` en los callbacks existentes de otras ramas.

## Decisions

1. **SP público único `PROC_DEL_CONTRATO_HONDURAS`** (26 caracteres, prefijo `PROC_DEL_`) con
   `RESULTADO`/`MENSAJE_ERROR`, llamado directo desde la rama JS. Alternativa: proxy por
   `TABLA_PRECOMPILADORES` dentro de `PROC_BAJA_CONTRATOS_JK3`; se descarta porque modifica un SP
   compartido y la baja lógica con NC no se parece a esta eliminación. El precedente del formulario
   (`PROC_BAJA_CONTRATOS_TEPIC`) también es un SP propio por cliente.
2. **Validaciones de negocio en el SP**, con `IF` y `RESULTADO = 0`, antes de cualquier escritura.
   El filtro del Delphi para el estado de parcela se valida en el SP en vez de cambiar el `DATASET`
   de `ddlEstPar`, que comparten todas las ramas. Las demás excepciones (FK, conversión) no se
   capturan: sin `WHEN ... DO`, Firebird deshace la invocación y el error llega al usuario.
3. **Motivo condicional en el SP**: obligatorio solo si existe al menos una fila en
   `MOTIVOS_BAJAS_CONTRATOS`. El JS no lo valida (no sabe si el combo tiene opciones); manda
   `undefined` si no se eligió. La observación sí se valida en JS y en el SP.
4. **Auditoría en tabla propia `CONTRATOS_ELIMINADOS`** (generador `GEN_CONTRATOS_ELIMINADOS`, PK
   `COD_CONTRATO_ELIMINADO` asignada en el SP con `GEN_ID`, sin trigger). Sin FK a `CONTRATOS`
   (el contrato deja de existir). `TITULARES` y `LUGARES` se guardan como texto (`LIST(...)`) porque
   las filas hijas se borran en cascada. Se inserta antes de liberar y borrar, dentro de la misma
   transacción.
5. **Primera parcela, como el Delphi**: `SELECT FIRST 1 COD_PARCELA FROM CONTRATOS_LUGAR WHERE
   COD_CONTRATO = :P AND FECHA_BAJA IS NULL`. Si no hay lugares vigentes, se registra la auditoría
   y se borra el contrato sin tocar parcela ni lugares.
6. **JS**: rama `if (existePrecompilador("PRJ_HONDURAS"))` en `FORM_ONLOAD`; en `FORM_SCRIPTS`,
   `validarBajaContrato()` llama primero a `validarCamposHonduras()` cuando corresponde, y
   `continuarBaja()` deriva a `eliminarContratoHonduras()`, que pide `BSConfirm` y ejecuta el
   webservice con un objeto de parámetros propio (EVT-02), nulos como `undefined` (EVT-05), y avisa
   con `BSAlert` en los tres caminos de error. Los dos STATIC nuevos se llenan en los clicks de
   búsqueda sin condicionar por precompilador (están ocultos fuera de Honduras).
7. **Controles nuevos**: `stEstadoPropuesta` y `stTipoPropuesta`, STATIC (`COD_TIPO_CONTROL` 6, como
   `DESCRIPCION`), `RESPONSIVE` `col-md-3`, en el nivel raíz junto a `DESCRIPCION`, creados con
   `crear_control`.

## Risks / Trade-offs

- [FK sin cascada bloquea el `DELETE`] → el error de la base se muestra y no queda nada a medias;
  si aparece en la prueba con datos reales, se evalúa sumar una validación con mensaje claro.
- [Títulos y cuotas pagadas ahora bloquean de verdad] → contratos que en el Delphi se podían
  eliminar dejan de poder hacerlo en web; es la decisión 1 de la tarea #7091 y va en el mensaje al
  cliente.
- [Estados de parcela del combo que el SP rechaza] → el mensaje del SP indica que el estado no es
  válido para liberar; el combo sigue mostrando la lista común.
- [Solo la primera parcela] → igual que el Delphi; queda fuera de alcance.
- [Borrado físico] → irreversible; la fila en `CONTRATOS_ELIMINADOS` es el único respaldo.

## Migration Plan

1. Aplicar en DESARROLLO `01-create-contratos-eliminados.sql` y luego
   `02-proc-del-contrato-honduras.sql` (flujo `jkmate-apply`).
2. Webservice, controles y eventos en DESARROLLO; compilar y probar.
3. En Honduras: el desarrollador corre los dos scripts a mano y se sincroniza el formulario.
4. Rollback: `DROP PROCEDURE PROC_DEL_CONTRATO_HONDURAS; DROP TABLE CONTRATOS_ELIMINADOS; DROP
   SEQUENCE GEN_CONTRATOS_ELIMINADOS;` y revertir la rama JS (sin `PRJ_HONDURAS` no hay efecto).
