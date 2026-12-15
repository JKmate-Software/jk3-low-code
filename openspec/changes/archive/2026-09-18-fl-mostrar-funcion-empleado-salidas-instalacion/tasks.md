## 1. Base de datos

- [x] 1.1 Escribir el script de modificación de `PROC_GET_SALIDAS_FUN_DIA_INST` en
  `db-scripts/salidasFunerariaInstalacion/pendientes/agregar-funcion-empleado-salidas-fun-dia-inst.sql`
  (carpeta ya existente para este mismo procedure) — agrega
  `FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION` (vía
  `SERVICIOS_SEPELIOS_OPERADORES.COD_FUNCION_OPERACION_SERV_SEP`) a la subconsulta `LIST()` que
  arma `VEHICULO_EMPLEADO`, sin cambiar el filtro `OPERACION = 'Traslado Instalacion'` ni el resto
  de columnas del procedure. Actualizar el encabezado de comentario del SP (`Última modificación`)
  según la convención de `firebird-conventions`.
- [x] 1.2 Script confirmado y aplicado por el desarrollador. Archivo movido a
  `db-scripts/salidasFunerariaInstalacion/aplicados/20260918-agregar-funcion-empleado-salidas-fun-dia-inst.sql`.

## 2. Verificación

- [x] 2.1 Verificado contra `PROC_GET_SALIDAS_FUN_DIA_INST('2026-09-18')` con el servicio
  60646 (operador COD_EMPLEADO 2604, función 2 "CONDUCCIÓN"): `VEHICULO_EMPLEADO` devuelve
  `"Sin auto | GARRO RIVERA SANDRA YULIETH [CONDUCCIÓN]"`.
  Durante la verificación se detectó y corrigió un bug preexistente (no introducido por este
  change): el filtro `SSO.OPERACION = 'Traslado Instalacion'` no matcheaba el valor real guardado
  por la UI, `'Traslado Instalación'` (con tilde) — por eso `VEHICULO_EMPLEADO` daba siempre NULL
  en instalación. Fix aplicado vía
  `db-scripts/salidasFunerariaInstalacion/aplicados/20260918-corregir-tilde-operacion-traslado-instalacion.sql`.
- [x] 2.2 No había operadores sin `COD_FUNCION_OPERACION_SERV_SEP` cargados en la base para probar
  end-to-end. Verificado el comportamiento equivalente de forma aislada:
  `COALESCE(' [' || NULL || ']', '')` devuelve `''`, confirmando que un operador sin función no
  agrega texto ni rompe el `LIST()`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregado el test "la columna Vehículo / Empleado muestra la función del operador cuando
  viene en el sufijo de VEHICULO_EMPLEADO" en `playwright/specs/salidas_funeraria_instalacion.spec.js`
  (mismo patrón que el equivalente en `salidasFuneraria.spec.js`). Suite completa corrida (11/11
  passed) desde el toolchain real de DESARROLLO.
