**Ticket JKmate:** #75589 -- Permite subir asientos desbalanceados o eleccion de titulos y no cuentas.

## Why

Al abrir un asiento ya grabado en `abm/ingreso_asientos`, el control "Código" (`codigo_asiento`) muestra el próximo código sugerido en lugar del `CODIGO` guardado. En Producción de Flores, los asientos 18102836, 18102838 y 18102846 se abren mostrando 18108348. Como `codigo_asiento` está vinculado al campo `CODIGO`, grabar una edición renumeraría el asiento. Es una regresión contra el requisito "El código sugerido no se calcula al editar un asiento existente" de `ingreso_asientos/numeracion-asiento-por-ejercicio`. Apareció con la versión sincronizada el 2026-12-03, en la que `ejercicio_ONSELECTITEM` y `empresa_ONSELECTITEM` reemplazaron a los eventos `CHANGE`, que nunca se disparaban. Se le pidió al cliente no editar asientos grabados hasta corregirlo (msj 26247 del ticket).

En la misma pantalla, "Nro registro" (`asiento`) sale vacío al abrir un asiento en Producción, aunque la spec `ingreso_asientos/nro-registro-alta` exige que muestre el `COD_ASIENTO`.

## What Changes

- `generarProxCodigo()` (`FORM_SCRIPTS`) solo calcula y escribe `codigo_asiento` cuando el formulario está en alta (`ABMForm.estado == "2"`). En edición no invoca `getProximoCodigoAsiento` ni toca el control, aunque `ejercicio_ONSELECTITEM`/`empresa_ONSELECTITEM` se disparen al cargar el registro o porque el usuario cambie el combo.
- En edición, `codigo_asiento` conserva el `CODIGO` del registro. Si el evento de los combos corriera después del binding y ya hubiera pisado el valor, se restaura el `CODIGO` leído en `FORM_ONLOADRECORD` (se decide al reproducir, ver design.md).
- Se reproduce en DESARROLLO por qué "Nro registro" queda vacío en edición y se corrige para cumplir el requisito vigente de `nro-registro-alta`, sin cambiarlo.
- Sin cambios de BD, SP ni webservice.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `ingreso_asientos/numeracion-asiento-por-ejercicio`: el requisito "El código sugerido no se calcula al editar un asiento existente" suma escenarios explícitos: los eventos de los combos que la plataforma dispara al cargar el registro no recalculan el código, y grabar una edición no cambia el `CODIGO`.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1002011628-ingreso_asientos/` (`abm/ingreso_asientos`). Hoy no está montado: hay que tomarlo en el VCS antes de aplicar (`jkmate-form-checkout`).
- **JS de eventos (existentes)**: `eventos/1002011628-FORM_SCRIPTS.js` (`generarProxCodigo`) y, según lo que se reproduzca, `eventos/1002011628-FORM_ONLOADRECORD.js`. Los eventos `ejercicio_ONSELECTITEM` (100202290) y `empresa_ONSELECTITEM` (100202289) no cambian.
- **Tools MCP**: ninguna de estructura (sin controles nuevos ni modificados). `compilar_y_previsualizar` después de editar los eventos.
- **BD**: sin cambios de esquema y sin scripts en `db-scripts/`.
- **Dependencias**: nada nuevo en `dependencias.json`. No se modifica ningún SP, webservice, browser ni reporte, así que no corresponde `JKMT_DONDE_SE_USA`.
- **Clientes**: Flores (Parque del Descanso) tiene en Producción la versión afectada. Hay que sincronizarle el formulario corregido y avisar en el #75589 que puede volver a editar asientos.
