# Design

## Context

Ver proposal.md (Why). Estado actual relevante:

- `TALONARIO_ONSELECTITEM` (100844343) llama `getLetrayPtoVentaXTalonario` (letra y punto) y
  `getNroAEmitirTalonario` (`NUMEROS_EMITIR`) para armar `nroComprobante` (control 40, partes
  `NRO_COMPROBANTE_EMPRESA_/PUNTO_/VALOR_nroComprobante`).
- `PROC_UPD_IMPORTA_MOV_FONDO_CC` graba con `MAX(SUBSTRING(NRO_COMPROBANTE FROM 8 FOR 8))+1` sobre
  `COMPROBANTES` del talonario y devuelve `RESULTADO`, `MENSAJE_ERROR`, `COD_MOVIMIENTO_FONDO`. Llama
  primero a `PROC_VALIDA_IMPORTA_MOV_FONDO`.
- `BTNIMPORTAR_CLICK` (100844358) no limpia nada al terminar; `filtro`/`datosValidados` son variables de
  `FORM_SCRIPTS`. La limpieza existe solo en `BTNLIMPIARDATOS_CLICK` (100844345) y es parcial (no limpia
  `grillaResultados`, totales ni `stFiltro`).
- **Entorno**: DESARROLLO no tiene `PROC_VALIDA_IMPORTA_MOV_FONDO`, `PROC_UPD_IMPORTA_MOV_FONDO_CC` ni
  `PROC_GET_IMPORTA_MOV_FONDO_CC`; `SEMI_IMPORTA_MOV_FONDO_CC` no tiene `COD_PROVEEDOR`, `COD_CLIENTE`,
  `COD_EMPLEADO`; `PROC_SET_IMPORTA_MOV_FONDO_CC` es una versión anterior (2 salidas, sin totales, filtra
  filas sin importe o sin cuenta). Los webservices de esos SPs sí existen en DESARROLLO. Plenitud
  (`PLENITUD20260815.fdb`) es la fuente.

## Goals / Non-Goals

**Goals:**
- Que el formulario quede funcional en DESARROLLO igual que en Plenitud antes de aplicar las reglas nuevas.
- Cambios mínimos de firma: ningún webservice cambia de parámetros.

**Non-Goals:**
- Unificar la numeración con `NUMEROS_EMITIR` o actualizarla desde la importación.
- Control de lote ya importado en BD (marca en `SEMI_IMPORTA_MOV_FONDO_CC`): la limpieza en el
  formulario cubre el caso reportado.
- Alinear `PROC_ACT_TERCERO_MOV`, `PROC_GET_PROX_NRO_COMPROB_REAL2` y `PROC_GET_FORMATO_COMPROBANTE`
  entre bases.

## Decisions

1. **Número con `PROC_GET_PROX_NRO_COMPROB_REAL2`** (indicado por el desarrollador). Usa la misma regla
   que el SP de grabado. Devuelve `NRO_COMPROBANTE` completo (`L-PPPP-NNNNNNNN`): se carga con
   `$("#nroComprobante").setNroComprobante(nro)` (API del control 40 ya usada en `BTNLIMPIARDATOS_CLICK`)
   y reemplaza a las dos llamadas actuales (`getLetrayPtoVentaXTalonario` + `getNroAEmitirTalonario`),
   que quedan comentadas con fecha según convención. Alternativa descartada: sincronizar
   `NUMEROS_EMITIR` desde `PROC_UPD` (fuera de alcance y toca numeración compartida con otros formularios).
   Ambos webservices viejos se desvinculan de `dependencias.json` solo si no los usa otro evento
   (`getLetrayPtoVentaXTalonario` y `getNroAEmitirTalonario` solo aparecen en `TALONARIO_ONSELECTITEM`).
   **Constancia (task 2.3, 2026-10-21):** tras el cambio, ambos solo aparecen en las líneas comentadas
   de `TALONARIO_ONSELECTITEM` (grep en `eventos/`); ningún evento los ejecuta. Siguen declarados en
   `dependencias.json`: se desvinculan solo con ok del desarrollador.
   **2026-10-22:** a pedido del desarrollador se quitó el código comentado; ya no aparecen en ningún evento. Con su ok se dieron de baja en
   `PROC_SIST_METODOS_WEBSERVICES` (`ACTIVO = 0`, `COD_METODO_WEBSERVICE` 10084463 y 10020240): ya no figuran en `dependencias.json`.

2. **Impresión con `PROC_GET_FORMATO_COMPROBANTE`** (indicado por el desarrollador), con solo
   `COD_MOVIMIENTO_FONDO` (el resto de parámetros omitidos = `undefined`). Si `RESULTADO == 1`:
   `ReporteJKMT.stimulsoft(REPORTE_JK3, JSON.parse(JSON_PARAMETROS), '', false)` -- mismo patrón y
   grafía verificada en `generadorAsientosCompras` (change archivado
   `2026-10-07-amo-generador-asientos-compras-proveedor-imprimir`). Si `RESULTADO == 0`, `BSAlert` con
   `MENSAJE_ERROR`. Va en una función `imprimirComprobante(codMovimientoFondo)` de `FORM_SCRIPTS`.
   **Corrección (2026-10-21, en apply):** `PROC_GET_FORMATO_COMPROBANTE` no devuelve `NRO_COMPROBANTE`
   (solo es entrada, en DESARROLLO y en Plenitud). Decisión del desarrollador: el mensaje de éxito no
   informa el número; el número grabado se ve en el reporte impreso. No se toca la firma de
   `PROC_UPD_IMPORTA_MOV_FONDO_CC`.

3. **Limpieza en una función `limpiarFormulario()`** de `FORM_SCRIPTS`, llamada desde
   `BTNLIMPIARDATOS_CLICK` y desde `BTNIMPORTAR_CLICK` después de lanzar la impresión. Limpia `tipoCbte`
   y `talonario` (`JKSelectInstances[...].clean()`), `nroComprobante`, `concepto`, `inputFileToLoad` y la
   variable `file`, ambas grillas (`FuncionesGrillas.limpiarGrilla`), los `st*` de totales y `stFiltro`,
   oculta `talonario` (estado inicial de `FORM_SCRIPTS`) y pone `filtro = 0`, `datosValidados = false`.
   `fecha` se conserva (se inicializa con hoy, no es dato del lote). Como el reporte se abre en una
   ventana/visor aparte con los parámetros ya resueltos, limpiar después no lo afecta.

4. **Regla nueva en `PROC_VALIDA_IMPORTA_MOV_FONDO`**: los tres bloques que hoy insertan ALERTA
   (tercero obligatorio sin RUT; centro de costo obligatorio sin `COD_CENTRO_COSTO`; sin `COD_SUCURSAL`)
   pasan a `RESULTADO = 0` y mensaje `ERROR: ...`. Para tercero: en la rama `RUT` vacío con
   `ASIGNA_CUENTA_* > 0`, `MENSAJE_ERROR_RDO` pasa a `'ERROR: La cuenta <CODIGO> exige tercero y no se
   informó'`; como esa fila cae en `TIPO_PERSONA = -1`, el bloque existente que hace `RESULTADO = 0` si
   el mensaje empieza con `ERROR:` ya lo registra. Para centro de costo/sucursal se setea
   `RESULTADO = 0` y `MENSAJE_ERROR` antes del `INSERT` con `RESULTADO` 0. Misma firma; se agrega el
   encabezado de comentario de convención (`Nombre`/`Descripción`/`Última modificación`).
   `PROC_UPD_IMPORTA_MOV_FONDO_CC` ya corta si la validación da `RESULTADO <> 1`: no se modifica.

5. **Scripts en DESARROLLO tomando Plenitud como fuente**, en orden de dependencias:
   `01` ALTER TABLE (3 columnas `INTEGER`, nullable), `02` `PROC_SET_IMPORTA_MOV_FONDO_CC` (rollback
   previo, versión Plenitud), `03` `PROC_GET_IMPORTA_MOV_FONDO_CC`, `04` `PROC_VALIDA_IMPORTA_MOV_FONDO`
   (Plenitud + regla nueva), `05` `PROC_UPD_IMPORTA_MOV_FONDO_CC` (Plenitud sin cambios; depende de
   `04`). Todos `CREATE OR ALTER` (idempotentes) salvo el `ALTER TABLE`. Firmas exactas tomadas de
   `RDB$PROCEDURE_PARAMETERS` de Plenitud al escribir cada script.

## Risks / Trade-offs

- [Dos usuarios importan con el mismo talonario a la vez] -> el número mostrado puede no ser el grabado;
  mitigación: el reporte que se abre al terminar muestra el número real grabado.
- [`SUBSTRING(... FROM 8 FOR 8)` asume punto de venta de 4 dígitos] -> talonarios con punto de 3 dígitos
  (`P-101-...`) calculan mal; los talonarios de integración usan 4 dígitos. Se deja documentado, sin cambio.
- [Lotes de Plenitud que hoy pasan con ALERTA dejan de importar] -> cambio de regla pedido; el
  mensaje `ERROR:` indica cuenta y dato faltante.
- [`PROC_ACT_TERCERO_MOV` difiere entre bases] -> la prueba en DESARROLLO puede no reproducir
  exactamente Plenitud en la actualización de terceros; fuera de alcance.
- [Al pasar a Plenitud] -> en Plenitud solo cambia `PROC_VALIDA_IMPORTA_MOV_FONDO`; los scripts 01-03
  y 05 no deben aplicarse allí (ya existen con esa versión).

## Migration Plan

1. Aplicar 01 a 05 en DESARROLLO (con `jkmate-apply`, previa confirmación), eventos y vínculos,
   compilar y probar.
2. Para Plenitud: solo el script 04 (con rollback propio de la versión de Plenitud) más los eventos y
   vínculos del formulario. Queda fuera de este change (pasaje a cliente).
3. Rollback: `rollback/` de 02 y 04 (04 en DESARROLLO no existe: rollback = `DROP PROCEDURE`, en el
   encabezado del script); eventos con su versión anterior (`COD_MODIFICACION` previa).
