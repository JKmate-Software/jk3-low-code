**Tarea JKmate:** #6898 -- Revisar cambio de tipo de comprobante en modificarComprobantesProveedores (no se aplica)

# Proposal

## Why

En `abm/modificarComprobantesProveedores` el usuario elige un tipo nuevo en `ddlTipoComprobanteNuevo`, presiona
Modificar, recibe "Proceso realizado exitosamente" y el comprobante conserva su tipo. Caso informado en tepic-prod
(`workspace/D-6898/image.png`): comprobante `0-0000-BE59DF40` de GRUPO OCTANO SA DE CV (`COD_COMPROBANTE_PROVEEDOR`
13901, 27/05/2026, total 142,00), que sigue como "Factura Cajas Chicas" (`COD_TIPO_COMPROBANTE` 10696).

Causa raíz (verificada en DESARROLLO y en tepic-prod, mismo JS): en `continuarModificar()` de `FORM_SCRIPTS`, el
callback de `ValidarNroComp` (`PROC_CTRL_NRO_COMPPROV`) compara `resulVal == 1`, pero `resulVal` es el arreglo de
filas que devuelve `WebserviceJKMT.Ejecutar`. La comparación siempre da falso: `codTipoCompNuevo` nunca se asigna, se
muestra `BSAlert(resulVal.MENSAJE)` (`undefined`) y el guardado sigue igual, así que `PROC_UPDATE_COMP_PROVEEDORES`
recibe `CODTIPOCOMPNUEVO` nulo y entra por la rama que no toca `COD_TIPO_COMPROBANTE`. El bug existe al menos desde
la versión del 2026-01-14 (la anterior usaba `ValidarNroComprobante` y leía `COUNT` correctamente).

## What Changes

- El guardado lee el resultado de `ValidarNroComp` como arreglo (`RESULTADO` = 1 de la primera fila) y, si valida,
  manda el tipo elegido a `PROC_UPDATE_COMP_PROVEEDORES`.
- Si la validación rechaza el tipo (p. ej. "Ya se ha cargado el comprobante de este Proveedor"), responde vacío o
  falla la llamada, se muestra el motivo y **no se guarda nada** (hoy guardaba el resto de los datos y decía que el
  proceso fue exitoso).
- Elegir en el selector el mismo tipo que ya tiene el comprobante se trata como "sin cambio de tipo" (hoy, con el
  arreglo, la validación encontraría al propio comprobante y lo rechazaría).
- El error de la llamada se informa con `BSAlert` en vez de `alert`.
- Si no se elige nada en `ddlTipoNroInterno`, el guardado manda el tipo de número interno original solo si es 1
  (Factura) o 2 (Honorario); en otro caso (3 = sin número interno, todas las facturas de DESARROLLO) manda 1, como
  antes de la tarea 6854. Hoy `PROC_GET_INTERNO_CBTE` rechaza el 3 con "TIPO NRO INTERNO ES INCORRECTO" y ningún
  comprobante sin número interno se puede guardar sin elegirlo; el caso 13901 lo sufriría al repetir el cambio
  (detectado en la prueba 2.2).

## Capabilities

### New Capabilities
- `modificarComprobantesProveedores/cambio-tipo-comprobante`: cambio del tipo de un comprobante de proveedor ya
  cargado desde el formulario de modificación, con su validación de duplicado y el manejo de rechazos.

### Modified Capabilities
<!-- Ninguna: los specs existentes del formulario no cubren el guardado de la cabecera. -->

## Impact

- **Código/formulario**: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/eventos/1111210261-FORM_SCRIPTS.js`
  (función `continuarModificar()`), evento existente editado sobre el `.js` con el código completo.
- **Tools MCP**: ninguna de estructura (sin controles ni eventos nuevos); `compilar_y_previsualizar` al terminar.
- **BD**: sin cambios de esquema. `PROC_UPDATE_COMP_PROVEEDORES` y `PROC_CTRL_NRO_COMPPROV` no se modifican (ya
  soportan el cambio de tipo; el defecto es solo del JS). Sin scripts en `db-scripts/`.
- **Dependencias**: ninguna nueva (`ValidarNroComp` y `PROC_UPDATE_COMP_PROVEEDORES` ya están en
  `dependencias/dependencias.json`).
- **Datos del caso informado**: el comprobante 13901 no se corrige por script; una vez publicado el arreglo, el
  usuario repite el cambio desde el formulario.
