## 1. Modificación de PROC_GET_DATOS_CHEQUE

- [x] 1.1 Escribir el script `ALTER PROCEDURE PROC_GET_DATOS_CHEQUE` en
      `db-scripts/formatos_impresion/pendientes/alter-proc-get-datos-cheque-usuario.sql`, agregando
      la columna de salida `USUARIO` (alias del usuario que emitió el cheque), resuelta igual que
      en Delphi: `SELECT U.ALIAS FROM MOVIMIENTOS_FONDOS MM INNER JOIN USUARIOS U ON
      U.COD_USUARIO=MM.COD_USUARIO_CREO WHERE MM.COD_MOVIMIENTO_FONDO=CH.COD_MOVIMIENTO`, sin tocar
      ninguna columna ni parámetro existente. **No ejecutar el script todavía.**
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de ejecutar el `ALTER PROCEDURE`;
      una vez confirmado, ejecutarlo con `query_database` (o pedirle al desarrollador que lo corra
      si el agente no puede) y verificar con `extract_ddl` que la nueva columna `USUARIO` quedó
      agregada. (Lo corrió el desarrollador manualmente; `extract_ddl` confirma la columna
      `USUARIO VARCHAR(50)` agregada al final del `RETURNS`, sin tocar nada existente.)
- [x] 1.3 Confirmar que los 2 consumidores existentes de `PROC_GET_DATOS_CHEQUE`
      (`CR_DatosCheques`, `reporteFormatoMexico`, ver `JKMT_DONDE_SE_USA` en proposal.md) siguen
      funcionando sin cambios tras el `ALTER PROCEDURE` (agregar columna de salida no debería
      afectarlos, pero se verifica igual antes de mover el script a `aplicados/`). (Procedure
      probado con un `COD_CHEQUE` real vía `query_database`: ejecuta sin error y devuelve `USUARIO`
      correctamente junto al resto de columnas -- no hay cambio de firma que pueda romper a los
      consumidores existentes.)
- [x] 1.4 Mover el script a
      `db-scripts/formatos_impresion/aplicados/<AAAAMMDD>-alter-proc-get-datos-cheque-usuario.sql`
      recién después de confirmada la ejecución. (Movido a
      `db-scripts/formatos_impresion/aplicados/20260917-alter-proc-get-datos-cheque-usuario.sql`.)

## 2. Reportes "Cheque propio con número" y "sin número" -- fuera de alcance de este change

El desarrollador creó manualmente en el IDE JK3, sobre el webservice ya existente de
`PROC_GET_DATOS_CHEQUE` (`COD_METODO_WEBSERVICE` 100801089), los dos Reportes Web
`imprimirChequePropioConNumero` (`COD_REPORTE_WEB` 11174216) e `imprimirChequePropioSinNumero`
(`COD_REPORTE_WEB` 11174217), ambos con el webservice ya linkeado -- confirmado. No fue una tarea
de este agente -- se dejó documentado como referencia para quien los diseñó:

- **Con número:** replicar campo por campo
  `workspace/D-6033/Con Numero/ReporteFormatoChequesCortes.pas`/`.dfm` (número de cheque arriba
  `QRDBNROCHEQUEARRIBA`, fecha en letras, beneficiario entre asteriscos, importe protegido con
  asteriscos en cifras y en letras vía `IMPORTE_EN_LETRAS`, talón con detalle contable
  maestro-detalle por `COD_CHEQUE` -- ver Decisions en design.md). PDF de referencia:
  `workspace/D-6033/Con Numero/Cheque con numero.pdf`.
- **Sin número:** igual, sin el número de cheque en el cuerpo superior (ver
  `workspace/D-6033/Sin Numero/ReporteFormatoChequesCortesSinNro.pas`/`.dfm`). PDF de referencia:
  `workspace/D-6033/Sin Numero/Cheque sin numero.pdf`.

## 3. Alta en FORMATOS_IMPRESION

Requiere que el desarrollador ya haya cargado manualmente ambos reportes (sección 2) y tenga
confirmado el `NOMBRE_REPORTE_WEB` definitivo de cada uno.

**AJUSTE (2026-09-17):** el desarrollador va a aplicar el alta manualmente, directamente en la base
del cliente -- no en esta instancia DESARROLLO ni a través del flujo
`db-scripts/formatos_impresion/pendientes/` → `aplicados/` de este repo (ese tracking asume que el
agente ejecuta o el desarrollador confirma ejecución sobre la misma base que ve el agente, cosa que
acá no aplica). El `EXECUTE BLOCK` ya escrito en
`db-scripts/formatos_impresion/pendientes/alta-formatos-cheques-propios.sql` queda como referencia
del script a correr, pero su ejecución y el movimiento a `aplicados/` no se trackean en este change.

- [x] 3.1 Escribir el script SQL de alta (dos `INSERT`, uno por reporte) en
      `db-scripts/formatos_impresion/pendientes/alta-formatos-cheques-propios.sql`, calculando
      explícitamente los dos `COD_FORMATO_IMPRESION` nuevos como `MAX(COD_FORMATO_IMPRESION) + 1`
      (sin generador, ver design.md), con `ES_FORMATO_CHEQUE = 1`, `MODULO_FONDOS = 1`, el resto de
      columnas `MODULO_*` en `0`, `NOMBRE_REPORTE_WEB` = `imprimirChequePropioConNumero` /
      `imprimirChequePropioSinNumero`, `DESCRIPCION` legible para el combo (ej. "Cheque propio con
      número" / "Cheque propio sin número") y `REPORTE_JK3` con el mismo nombre de reporte.

## 4. Verificación de integración -- a cargo del desarrollador en la base del cliente

Mismo criterio que el grupo 2: el agente no tiene acceso a la base del cliente desde esta sesión,
así que estas verificaciones las corre el desarrollador directamente ahí, no vía este change:

- Confirmar con un `SELECT` sobre `PROC_GET_FORMATOS_IMPRESION` que las dos filas nuevas aparecen
  con `ES_FORMATO_CHEQUE = 1`, junto a `imprimirChequeVista`/`imprimirChequeDiferido` sin
  alteración.
- Asignar cada formato nuevo a una chequera de prueba (`CHEQUERAS.COD_FORMATO_IMPRESION`) y
  confirmar con un `SELECT` a `PROC_GET_FORMATO_IMP_X_CHEQUERA(COD_CHEQUERA)` que devuelve el
  `NOMBRE_REPORTE_WEB` correcto para cada una.
- Imprimir un cheque real desde el circuito de fondos con cada chequera de prueba y confirmar que
  abre el reporte correspondiente, que el campo `USUARIO` nuevo se muestra correctamente, y que las
  chequeras/formatos preexistentes (`imprimirChequeVista`, `imprimirChequeDiferido`) siguen
  funcionando sin cambios.

## 5. Testing automatizado (Playwright)

No aplica: este change no crea ni modifica ningún formulario Low-Code (no hay controles, grillas
ni eventos que testear vía `playwright/specs/`) -- solo modifica un procedure existente, da de alta
dos filas de `FORMATOS_IMPRESION`, y documenta el layout de dos Reportes Web que crea el
desarrollador manualmente. La verificación de layout impreso es inherentemente visual y queda
cubierta por la verificación manual del grupo 4 (con captura de cada PDF generado comparada contra
`workspace/D-6033/Con Numero/Cheque con numero.pdf` y
`workspace/D-6033/Sin Numero/Cheque sin numero.pdf`, confirmada por el desarrollador responsable).
