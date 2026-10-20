# Design

## Context

Hoy `eventos/1002011628-FORM_SCRIPTS.js` tiene tres cálculos de totales que escriben en los mismos
controles:

| Función | Quién la llama | Fuente | Escribe |
|---|---|---|---|
| `completarGrillaDetAsientos()` + `calcularDiferencia()` | Timer `setInterval` de `FORM_SCRIPTS`, una sola vez (se apaga apenas la grilla tiene filas) | `parseFloat` de `filas` | Totales y Diferencia **crudos** (sin redondear); guarda `paramMontoDebe/Haber` |
| `calcularImportesDebeHaber()` + `calcularDiferencia()` | `CONTROL_GRID_100202295_4_CHANGE` (DEBE), `CONTROL_GRID_100202295_5_CHANGE` (HABER) | `parseFloat(control.TEXT)` de los controles de fila | Totales crudos; actualiza `paramMonto*`; Diferencia cruda |
| `obtenerCalculosDetalle()` | `GRILLA_DET_ASIENTOS_ONPINTARCELDA`, **en cada celda pintada** | `Number()` de `filas` | Los tres, formateados con `formatearNumeroinicio` |

`txtDiferencia` queda con lo último que se escribió. El caso del ticket (totales formateados que
coinciden, Diferencia `0.313225746154785` cruda) se da cuando `calcularDiferencia()` escribe después
de `obtenerCalculosDetalle()`, con `paramMonto*` tomados de otra fuente u otro momento que la que
mostró los totales (carga por timer, `TEXT` de controles, otro registro navegado). Las
validaciones `FORM_ONBEFORE*RECORD` hacen `parseFloat($("#txtDiferencia").val()) != 0` sobre ese
texto, que puede venir crudo (residuo de coma flotante) o formateado (`"1.234,56"` → `1.234`).

`DET_ASIENTOS.DEBE`/`HABER` son `NUMERIC(18,2)` en DESARROLLO. Si 6 líneas cuadran al redondearlas
a 2 decimales, el redondeo explica una diferencia de hasta ~0,03, no de 0,31. Si en la base del
cliente la diferencia es real, la causa está en los datos (filas que la grilla no muestra o
importes con más decimales), no en este cálculo. Ver "Diagnóstico en la base del cliente".

`GRILLA_DET_ASIENTOS_DESPUESEDITARFILAFORM` y `GRILLA_DET_ASIENTOS_DESPUESBORRARFILAFORM` existen
y hoy solo hacen `return true;`. Los dos CHANGE (`COD_TIPO_EVENTO` 17) escriben el valor en la fila
(`fila.DEBE`/`fila.HABER`) y ponen en 0 el otro importe, solo cuando el valor es `> 0`; los dos
tienen comentada la validación "No puede ingresar un importe en el Debe y el Haber de la misma
cuenta.". La columna DEBE tiene además un evento tipo 2000 (`AntesAgregarFilaForm`) con el mismo
`NOMBRE_FUNCION`, sin enlazar a la columna: es una copia vieja del CHANGE y es la que proyecta
`eventos/…_4_CHANGE.js`. Por eso el CHANGE de DEBE se lee desde la base
(`DET_PROC_SIS_CONTROL_EVENTOS`) y se escribe con `crear_evento_columna_grilla`, no por el archivo.

## Goals / Non-Goals

**Goals:**
- Una única fuente (`filas`) y una única función para los tres valores. Ver spec
  `ingreso_asientos/totales-debe-haber`.
- La validación de balance usa esa misma función.

**Non-Goals:**
- Corregir en la plataforma el editor inline del DATAGRID para que respete `jk_Numero`. Va en una
  tarea de plataforma aparte. Mientras tanto, las columnas DEBE/HABER no llevan `jk_Numero` (GRID-02
  queda como excepción temporal en este formulario).
- Corregir datos del asiento 1217 en la base del cliente.
- Tocar el resto de `completarGrillaDetAsientos` (descripciones, `LEYENDA`, columna CUENTAS).

## Decisions

1. **Función única `calcularTotalesAsiento()` en `FORM_SCRIPTS`.** Recorre
   `FuncionesGrillas.data("GRILLA_DET_ASIENTOS").filas`, saltea filas `undefined`, toma un `DEBE`/
   `HABER` vacío o no numérico como 0, escribe los tres controles y devuelve
   `{ debe, haber, diferencia }` para que la usen las validaciones. Ningún evento lee totales del
   DOM.
   - Alternativa descartada: arreglar solo `calcularDiferencia()` con redondeo. Seguirían
     compitiendo tres fuentes, y la Diferencia podría volver a no coincidir con los totales.

2. **Suma en centavos enteros.** Cada importe se interpreta con `parsearImporte(valor)` (decisión
   7; `null` cuenta como 0), se lleva a centavos con `Math.round(importe * 100)`, se suma en enteros
   y se divide por 100 al escribir. La diferencia es `(centavosDebe - centavosHaber) / 100`. Es
   exacto a 2 decimales y no deja residuos de coma flotante. Se excluyen las filas con
   `_ESTADO_ = 3` (eliminadas), igual que en `asientos_modulos`. El `replace(',', '.')` de
   `completarGrillaDetAsientos` se comenta con fecha: rompe con empresas que usan coma de miles, y
   `parsearImporte` ya cubre las filas que vienen de la base.
   - Alternativa descartada: `toFixed(2)` sobre la suma en coma flotante. Redondea mal casos de
     borde (`1.005`) y deja la resta sujeta a residuos.

3. **Los CHANGE escriben siempre en la fila antes de recalcular.** `CONTROL_GRID_100202295_4_CHANGE`
   (DEBE) y `CONTROL_GRID_100202295_5_CHANGE` (HABER) asignan el valor tipeado a la fila siempre,
   no solo si es `> 0`, para que un importe borrado o en 0 también se reste del total. El otro
   importe se pone en 0 cuando el valor es `> 0`, comparando con `parsearImporte` (`"1.234,56" > 0`
   da `false`). Después llaman `calcularTotalesAsiento()` en lugar de
   `calcularImportesDebeHaber(); calcularDiferencia();`. La validación "Debe y Haber" no se
   reactiva: hoy no corre y reactivarla cambiaría el comportamiento fuera del alcance.
   - Si al aplicar se ve que `FuncionesGrillas.data(...).filas` no refleja la fila en edición
     inline después de asignar, se toma el valor del control para esa fila (`event.data.row`)
     dentro de la misma función, pasándolo como sobrescritura opcional. Es un detalle de
     implementación: no cambia el spec.

4. **Disparadores:** `completarGrillaDetAsientos()` (reemplaza su bloque de suma y
   `calcularDiferencia()`), los dos CHANGE y `GRILLA_DET_ASIENTOS_DESPUESBORRARFILAFORM` (llama
   `calcularTotalesAsiento()` y mantiene `return true;`). Se saca `obtenerCalculosDetalle()` de
   `ONPINTARCELDA`. `DESPUESEDITARFILAFORM` no se toca: el CHANGE ya cubre la edición del importe.

5. **Formato por clase.** `modificar_control` con `CLASE: "jk_Moneda"` en 100202348, 100202349 y
   100202350 (CTRL-02). El JS escribe el número sin formato (EVT-01; redondear antes de escribir
   está permitido).

6. **El código desactivado se borra, no se comenta** (pedido del desarrollador, 2026-10-20:
   ensucia la lectura). En los eventos que toca el change se elimina todo el JS comentado, el del
   change y el preexistente; quedan solo comentarios breves que explican código activo. Antes de
   borrar una función se confirma con `grep` en `eventos/` que no tenga llamadores. El código
   anterior queda en el historial de versiones del evento (`COD_MODIFICACION`).

7. **Importes de la grilla: se reutiliza la solución de `asientos_modulos`.** Fuente: change
   archivado `2026-10-09-rg-asientos-modulos-importes-formato-empresa` (decisiones 1 a 3) y
   `FORM_SCRIPTS` vigente de `1111111530-asientos_modulos`. Ese formulario no está montado en esta
   instancia: al aplicar, se toma con `tomar_formulario_inspeccion` o se lee su evento desde la
   base. Se copian y adaptan al ID de esta grilla (`GRILLA_DET_ASIENTOS`, `#GRID_DATA_100202295`):
   - `parsearImporte(texto)`: parseo estricto. Vacío, `null` o `undefined` da 0; el formato de
     máquina `^-?\d+(\.\d+)?$` se acepta tal cual (salvo coma decimal con exactamente 3 dígitos tras
     el punto, que es miles); el formato de la empresa estricto con `D_SEPARADOR_MILES`/
     `D_SEPARADOR_DECIMAL` también se acepta; cualquier otra cosa devuelve `null`. Se descarta
     `normalizarNumero` de la plataforma: no es accesible desde el formulario y es permisivo
     (convierte `18,20` en `1820`).
   - `formatearImporte(valor)` = `formatearNumeroVisualSinMoneda(parsearImporte(valor).toFixed(D_CANT_DECIMALES))`.
     Si `parsearImporte` da `null`, devuelve el valor tal cual. Se usa en `ONPINTARCELDA` para
     DEBE/HABER en lugar de `formatearNumeroinicio` (EVT-01: el formateo por código queda solo
     porque la clase no funciona en la edición inline del DATAGRID).
   - `normalizarImportesDetalle()`: se llama al inicio de `FORM_ONBEFOREINSERTRECORD` y
     `FORM_ONBEFOREUPDATERECORD`, antes de la validación de balance. Ante el primer `null` muestra
     `BSAlert` (ítem, columna, valor y ejemplo armado con `formatearNumeroVisualSinMoneda("1234.56")`)
     y devuelve `false`. Si todo es válido, escribe `importe.toFixed(2)` en el `_data_` de cada fila
     (`DataTable().row(idx).data()`) y actualiza `#GRID_DATA_100202295`.
   - La decisión 5 (totales `jk_Moneda` escritos sin formato) no cambia. En `asientos_modulos`
     hubo que escribir los totales ya formateados porque, al cargar el registro, la clase todavía no
     formateaba; si en la verificación de la tanda 1 se ve lo mismo acá, aplica el riesgo de abajo.

## Risks / Trade-offs

- [El parseo estricto rechaza importes que hoy "pasan", como `18,20` en una empresa con punto
  decimal] → Es el comportamiento elegido, el mismo de `asientos_modulos`: hoy esos importes se
  graban mal en silencio.

- [El control tipo 6 no aplica `jk_Moneda`, o `.val()` no recibe un número crudo] → En la
  verificación de la tanda 1 se revisa `form.html` y la pantalla. Si la clase no formatea ese tipo
  de control, o si al cargar el registro todavía no formatea (lo que pasó en `asientos_modulos`), se
  escribe el valor ya redondeado formateado con `formatearNumeroVisual(...)` (solo formato, sin
  cambiar el cálculo) y se avisa al desarrollador.
- [Conflicto con `ap-ingreso-asientos-nro-registro-no-requerido`, que toca los mismos eventos] →
  Releer cada `.js` desde el VFS antes de escribirlo, conservar el salteo de filas `undefined` y la
  limpieza de `CUENTA` después de las validaciones, y comparar en frío contra el original
  (regla de "Escritura sobre el VFS").
- [El archivo `…_4_CHANGE.js` proyecta el evento tipo 2000, no el CHANGE real] → El CHANGE de
  DEBE se lee desde la base y se escribe con `crear_evento_columna_grilla`. El tipo 2000 queda en
  la base: no hay tool para borrarlo y no está enlazado a la columna.
- [La diferencia de 0,31 del cliente es real en sus datos] → Con este change el formulario va a
  mostrar 0,31 de forma coherente con los totales y no va a dejar guardar. Eso es correcto; la
  corrección de datos queda fuera de alcance.

## Diagnóstico en la base del cliente

Para correr en la base de Sepelios del Cielo (solo lectura). No es una task de este change:

```sql
SELECT COUNT(*) AS FILAS, SUM(D.DEBE) AS TOTAL_DEBE, SUM(D.HABER) AS TOTAL_HABER,
       SUM(D.DEBE) - SUM(D.HABER) AS DIFERENCIA
FROM DET_ASIENTOS D
WHERE D.COD_ASIENTO = 1217;

-- Importes con más de 2 decimales (si DEBE/HABER no son NUMERIC(18,2) en esa base)
SELECT D.ITEM, D.COD_CUENTA, D.DEBE, D.HABER
FROM DET_ASIENTOS D
WHERE D.COD_ASIENTO = 1217
  AND (CAST(D.DEBE AS DOUBLE PRECISION) <> ROUND(D.DEBE, 2)
    OR CAST(D.HABER AS DOUBLE PRECISION) <> ROUND(D.HABER, 2));
```

Si `FILAS` es mayor que las 6 que muestra la grilla, o la segunda consulta devuelve filas, la
diferencia está en los datos.

## Open Questions

(ninguna)
