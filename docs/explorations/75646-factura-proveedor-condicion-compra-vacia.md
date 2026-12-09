# Ticket 75646: error "input string ''" al abrir Factura proveedor desde el circuito de compras (Plenitud)

Exploración del 2026-12-09.

## Síntoma (adjunto del ticket)
- URL `abm/facturaproveedor?COD_PROCESO=34&COD_COMP_PROV_FACTURACION=103397&...` (Factura proveedor es
  el alias de `abm/ordenescompra` 1002011537 con `MODALIDAD=FACTURACIONPROVEEDORES`).
- Alerta `The input string '' was not in a correct format.` y el formulario queda vacío. Cond. Comp. vacía.
- Segunda captura (pre-factura 103400): carga la línea EXEQUIAS1002 con precio 0. **Está sin verificar.**

## Causa
1. El circuito 27 (OC 30 → remisión 32 → recepción 33 → factura 34) arma la pre-factura con
   `PROC_GEN_PRE_FACTURACION_PROV`. El SP toma `COD_CONDICION_COMPRA = MAX(SDCC.COD_CONDICION_COMPRA)` del
   paso anterior y lo graba en `SEMI_COMPROBANTES_PROVEEDORES`.
2. La OC del circuito suele quedar sin condición de compra. En plenitud-test, 11 de las 13 OC (10371) con
   circuito tienen `COD_CONDICION_COMPRA` NULL. La recepción hereda NULL y la pre-factura también.
   Ejemplo: OC 96865 → recepción 99589 → pre-factura 99590, las tres con NULL.
3. En el JS del formulario, `cargarComprobanteProveedor()` hace
   `if (resultados[0].COD_CONDICION_COMPRA !== "" || resultados[0].COD_CONDICION_COMPRA !== null)`.
   La condición siempre da verdadero, así que se llama `getCondCompraXCod` con NULL. El valor viaja como
   `""` y el webservice lo rechaza porque `COD_CONDICION_COMPRA` es Integer.
   Los bloques de sucursal y centro de costo repiten el mismo `||`.

## Estado del formulario en Plenitud
- El JS de plenitud-test es igual al de DESARROLLO del 2026-12-02 12:29. Controles, columnas, eventos de
  controles y parámetros de los webservices también son iguales.
- Los cambios posteriores en DESARROLLO (APELAEZ: relleno con ceros del nro. de comprobante y NC de
  Santa Rosa) no tienen relación con este error.
- No hay migraciones pendientes para el proceso (conexión FUTURO NUEVO).

## Condición por defecto (plenitud-test, 2026-12-09)
- Perfiles (`PERFILES_FC_COMPRA_COND_COMP`): ninguno tiene `POR_DEFECTO = 1`. Solo los perfiles 24 y 39
  tienen una única condición (30 DIAS), así que solo esos se autocompletan. Los demás tienen 2, 3 o 7.
- Proveedores: 2205 de 2963 tienen `COD_CONDICION_COMPRA`. Pasa lo mismo con 6 de los 7 proveedores que
  tienen OC (todos con 30 DIAS); el que falta es el 12049.
- Por eso, hoy la opción "por defecto del perfil" no sirve sin cargar configuración. Usar la condición
  del proveedor como respaldo sí cubriría la mayoría de los casos.

## Pendiente
- Decidir el alcance: el guard en el JS, la condición por defecto en la OC o el SP, y la corrección de
  datos de 103397/103400 en Producción.
- Precio 0 en 103400: revisar en plenitud-prod. No tuve permiso de consulta.
