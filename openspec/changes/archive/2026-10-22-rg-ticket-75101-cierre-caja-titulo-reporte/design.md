## Context

Ver proposal.md (Why). Estado actual relevado en DESARROLLO (última versión de `FORM_SCRIPTS` de
`1111210249`, `COD_PROCESO_SISTEMA_EVENTO` 170103, 2026-09-03):

```
btnAceptar_Click
  CallWebService("PROC_SET_CERRAR_CAJAS", {PCOD_USUARIO_CAJA, PFECHA_CIERRE, PHORA_CIERRE})
  data = FuncionesGrillas.data("GRILLACUENTAS").filas[0]
  T_SUB_TITULO = ... moment(data.HORA_APERTURA).format("HH:mm:ss") ...   ← entero tratado como ms
  T_TITULO = "Consulta de Caja, sesión: 2121 para Usuario: " + _usuario.ALIAS   ← fijo desde ≥ 2025-06
  ReporteJKMT.stimulsoft('CR_ConsultaCaja_JK3', parametros, '', false)
```

- `GRILLACUENTAS` se llena al abrir el formulario con `CONSULTA_CERRAR_CUENTAS_CAJA`, que ya trae
  `COD_MOVIMIENTO` (= `MOVIMIENTOS_CAJAS.COD_MOVIMIENTO`), `FECHA_APERTURA` y `HORA_APERTURA`, pero no
  `NUMERO_CAJA`.
- `MOVIMIENTOS_CAJAS` tiene una fila por cuenta de la caja; todas las de una misma apertura comparten
  `NUMERO_CAJA`, `COD_USUARIO`, `FECHA_APERTURA` y `HORA_APERTURA` (`HORA_*` = segundos desde medianoche).
- Consulta de Caja JK3 (`1111210224`) arma el mismo título con `fila.NUMERO_CAJA` (de
  `PROC_GET_CONSULTACAJA_JK3` → `CONSULTA_CAJA` → `MC.NUMERO_CAJA`) y el alias del usuario de caja, y las
  horas con `ConvertirEnteroAHora`.

## Goals / Non-Goals

**Goals:**
- Título y subtítulo del reporte de cierre iguales a los de la consulta, sin tocar objetos compartidos.

**Non-Goals:**
- Cambiar el reporte `CR_ConsultaCaja_JK3`, su cuerpo o sus cifras.
- Tocar `PROC_SET_CERRAR_CAJAS`, `CONSULTA_CERRAR_CUENTAS_CAJA` o `PROC_GET_CONSULTACAJA_JK3`.
- `COD_EMPRESA_ENTRADA` (comentado en el cierre, informado en la consulta): diferencia conocida, fuera de
  alcance del ticket.
- Cambiar la etiqueta "sesión:" del reporte (la consulta usa la misma).

## Decisions

1. **SP nuevo `PROC_GET_NRO_CAJA_X_MOV` (opción B elegida por el desarrollador)** en vez de:
   - A: volver a llamar `PROC_GET_CONSULTACAJA_JK3` desde el JS → duplica una consulta pesada por cierre.
   - C: agregar `NUMERO_CAJA` a `CONSULTA_CERRAR_CUENTAS_CAJA` → toca un SP compartido (consumidores,
     versiones de cliente) y lee el número **antes** del cierre, sin confirmar cuándo se asigna.
   El SP lee después del cierre, por PK, y es un `CREATE` nuevo (rollback = `DROP`).
2. **Clave de entrada `P_COD_MOVIMIENTO`** (no `COD_USUARIO_CAJA` + fecha/hora): ya está en la grilla, es
   PK de `MOVIMIENTOS_CAJAS` y no requiere resolver "la última apertura".
3. **Contrato `RESULTADO`/`MENSAJE_ERROR`** (lo invoca la app directamente): `RESULTADO` = 0 con mensaje
   si el movimiento no existe; nunca excepción.
4. **Hora de apertura**: usar `ConvertirEnteroAHora` si está disponible en el runtime de `1111210249`
   (`ConvertirHoraAEntero` ya se usa ahí); si no, convertir con
   `moment().startOf('day').add(seg, 'seconds').format('HH:mm:ss')`, sin función nueva global.
5. **Fallo al obtener el número**: el cierre ya se hizo; el reporte se emite sin número (spec). Mostrar
   un `2121` o cualquier otro valor por defecto queda prohibido.
6. **Formato de las llamadas**: se mantiene `CallWebService` y `ReporteJKMT.stimulsoft`, ya usados en el
   mismo evento; no se cambia de API en este change.

## Risks / Trade-offs

- [Formulario no montado en esta instancia] → `tomar_formulario_inspeccion` antes de editar; editar el
  `.js` completo y releerlo en frío contra la versión 170103.
- [`ConvertirEnteroAHora` puede no existir en el runtime del cierre] → decisión 4.
- [Bases de cliente con otra versión de `FORM_SCRIPTS`] → el despliegue a OASIS/MAIPU queda a cargo del
  desarrollador fuera de este flujo; comparar antes de publicar.
- [Una consulta extra por cierre] → por PK, despreciable.

## Migration Plan

1. Aplicar `db-scripts/cierre_caja/pendientes/PROC_GET_NRO_CAJA_X_MOV.sql` en DESARROLLO (con ok).
2. Alta + link del webservice, edición del JS, compilación.
3. Rollback: `DROP PROCEDURE PROC_GET_NRO_CAJA_X_MOV` (encabezado del script) y volver a la versión
   anterior de `FORM_SCRIPTS` (historial en `PROCESOS_SISTEMAS_EVENTOS`).
