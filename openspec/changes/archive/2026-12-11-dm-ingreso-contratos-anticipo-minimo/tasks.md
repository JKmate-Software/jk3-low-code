## 0. Preparación

- [x] 0.1 Tomar el formulario `100841368` (Ingreso de Contratos, hoy en SOLICITUD APROBADA) con
  `jkmate-form-checkout` / `tomar_formulario_vcs`. Verificar que aparece montado en
  `JK3-ADA/Forms/100841368-ingreso_contratos/` y leer su `AGENTS.md` antes de tocar nada.

## 1. Base de datos

- [x] 1.1 Extraer el estado actual de `PROC_CALC_FINANCIAMIENTO_IV` con `extract_ddl` (`jk3-DESARROLLO`,
  type `procedure`) a `db-scripts/ingreso_contratos/rollback/proc-calc-financiamiento-iv-anticipo-minimo-rollback.sql`,
  envuelto en `SET TERM ^ ;` … `SET TERM ; ^`. Verificar releyendo el archivo que no trae
  `MONTO_MIN_ANTICIPO` en `RETURNS` y que conserva `IF (:ANTICIPO < :ANTICIPO_CALC)`.
- [x] 1.2 Aplicar `db-scripts/ingreso_contratos/pendientes/proc-calc-financiamiento-iv-anticipo-minimo.sql`
  (ALTER de `PROC_CALC_FINANCIAMIENTO_IV`: mínimo efectivo y columna de salida `MONTO_MIN_ANTICIPO`;
  ver design D2) según el flujo de `jkmate-apply`. Verificar con `query_database` que
  `RDB$PROCEDURE_PARAMETERS` lista `MONTO_MIN_ANTICIPO` como salida del SP.
- [x] 1.3 Probar el SP con `SELECT` desde `query_database` sobre combinaciones reales de DESARROLLO:
  - una tarifa × condición con `LISTA_PRECIO_COND_VENTAS.MONTO_MIN_ANTICIPO > 0`, anticipo menor
    (esperado: `RESULTADO = 0`, mensaje con el importe y `MONTO_MIN_ANTICIPO` = monto ×
    `CANTIDAD_CONTRATOS`);
  - la misma combinación con anticipo igual al mínimo (`RESULTADO = 1`);
  - `CANTIDAD_CONTRATOS = 2` (el mínimo se duplica);
  - un tipo "Básico" con `PLANES_MODELOS_COND_VENTAS.MONTO_MIN_ANTICIPO > 0`;
  - una condición con `CONDICIONES_VENTAS.ANTICIPO > 0`, donde manda el % (mensaje actual).

  Anotar los casos y sus resultados en la task.

  Resultados (2026-12-11): condición `1073741825`, plan `36`, tarifa `5`, fecha `2026-12-11`.

  | Caso | Entrada | `RESULTADO` | Resultado |
  |---|---|---|---|
  | A | Parcela (tipo 2), anticipo 300000 | 0 | "El anticipo no puede ser menor a 500000.00", mín 500000 |
  | B | Igual que A con anticipo 500000 | 1 | Saldo 11500000 |
  | C | Igual que B con cantidad 2 | 0 | Mín 1000000 |
  | D | Básico (tipo 4), anticipo 600000 | 0 | Mín 700000, tomado del plan modelo |
  | E | Igual que D con anticipo 700000 | 1 | Saldo 6300000 |
  | F | Igual que D con anticipo nulo | 0 | Mensaje del mínimo |
  | G | Anticipo mayor al neto | 0 | "El anticipo es mayor al importe del producto", devuelve igual `MONTO_MIN_ANTICIPO` 700000 |

  Caso del %: **no se puede probar con datos de DESARROLLO**. Las 3 condiciones con
  `CONDICIONES_VENTAS.ANTICIPO > 0` (`1073741905`, `1073741907` y `1073741908`) no tienen filas en
  `PLANES_MODELOS_COND_VENTAS` ni en `LISTA_PRECIO_COND_VENTAS`, así que el neto da 0. La rama queda
  cubierta por revisión de código (`MAXVALUE` y el mensaje original sin cambios).

## 2. Control `ENGANCHE_PESOS`

- [x] 2.1 `modificar_control` (formId `100841368`, controlId `1007062`) con
  `{"COD_TIPO_CONTROL": 1, "CLASE": "deshab jk_Moneda"}` (design D4). Si la tool no permite cambiar
  `COD_TIPO_CONTROL`, frenar y pedirle ok al desarrollador para el plan B del design (control nuevo
  con el mismo `ID`, recrear el BLUR con `crear_evento_control`, eliminar el viejo). Se verifica en 4.1.

- [x] 2.2 (Agregado a pedido del desarrollador durante la verificación manual, 2026-12-11; CTRL-02)
  Aplicar `jk_Moneda` a los controles de solo lectura (tipo 6) que muestran importes, conservando
  `deshab` donde estaba. Son `PRECIO_DE_LISTA`, `VALOR_DE_CUOTA`, `SALDO_A_FINANCIAR`, `PRECIO_PAQUETE`
  y `PRECIO_TOTAL_FINANCIADO` (financiamiento), y `PRECIO`, `MANTENIMIENTO`, `DESCUENTO_TOTAL`,
  `MONTO_CUOTA`, `ANTICIPO`, `ARANCEL_SEPULTACION_total`, `ADICIONAL_total`, `NETO` y `SALDO_FINANCIAR`
  (totales). Quedan sin la clase `CUOTAS` y `NRO_DE_PAGOS` (cantidades) y `MONTO_DESC` (tipo 24, otra
  sección). El único evento que lee alguno es `BTN_AGREGAR_DESC` (`parseInt` de precio de lista y de
  paquete), y no cambia porque `.val()` devuelve el número sin formato.
  Compilado y verificado: las 14 clases figuran en `form.html`. En el navegador, `.val(2539999.96)` se
  ve como `$ 2.539.999,96` y `.val()` devuelve `2539999.96`. Los 6 tests de "Anticipo mínimo" siguen
  pasando.

## 3. JavaScript

- [x] 3.1 En `eventos/100841368-FORM_SCRIPTS.js`, agregar las funciones del design D3:
  `parametrosFinanciamiento(cantCuotas, anticipo)`, `aplicarFinanciamiento(fila)`,
  `recotizarFinanciamiento(parametros, alRechazar)` y `recotizarAnticipo(anticipo, esReintento)`.
  Escribir el archivo completo y releerlo en frío contra el original: deben seguir todas las funciones
  previas (`guardarContrato`, `limpiarDatosContrato`, `obtenerCantidadContratos`, `bloquearBoton`…).
- [x] 3.2 En el evento BLUR de `ENGANCHE_PESOS` (`eventos/100841368-1007062-ENGANCHE_PESOS_BLUR.js`):
  - si no hay `FORMA_DE_PAGO`, mantener el aviso y `$(this).val(0)`;
  - si el valor no cumple `/^\d+(\.\d{1,2})?$/`, mostrar "Debe ingresar un valor válido", poner 0 y
    llamar a `recotizarAnticipo(0)`;
  - si es válido, llamar a `recotizarAnticipo(valor)`.

  El código anterior queda comentado con la fecha y el nombre del change. Verificar releyendo el
  archivo.
- [x] 3.3 En el onSelectItem de `FORMA_DE_PAGO` (`eventos/100841368-100845914-FORMA_DE_PAGO_ONSELECTITEM.js`):
  - conservar las validaciones y la llamada síncrona a `PROC_GET_CONDICIONES_VENTAS_IV` (precarga de
    `NRO_DE_PAGOS` y `ENGANCHE_PESOS`);
  - reemplazar la llamada a `PROC_CALC_FINANCIAMIENTO_IV` por `recotizarAnticipo(...)`, que mantiene
    `CANT_CUOTAS_ING` en `|| undefined`;
  - la rama `else` (sin valor) queda igual.

  El código anterior queda comentado. Verificar releyendo el archivo.
- [x] 3.4 En el evento BLUR de `NRO_DE_PAGOS` (`eventos/100841368-1007066-NRO_DE_PAGOS_BLUR.js`),
  reemplazar las dos llamadas a `PROC_CALC_FINANCIAMIENTO_IV` por `recotizarFinanciamiento(...)` sin
  callback de rechazo. Se conservan el aviso por cantidad inválida y el reseteo a 0. Con `RESULTADO = 0`
  ya no se aplican los valores. El código anterior queda comentado. Verificar releyendo el archivo.

  Nota de implementación (2026-12-11): respecto del design D3, `parametrosFinanciamiento` y
  `recotizarAnticipo` reciben parámetros opcionales extra:
  `parametrosFinanciamiento(cantCuotas, anticipo, codCondicionVenta)` y
  `recotizarAnticipo(anticipo, esReintento, cantCuotas, codCondicionVenta)`. Así cada evento conserva
  su `CANT_CUOTAS_ING` (`|| 0` o `|| undefined`), y `FORMA_DE_PAGO` sigue enviando `value` como
  condición de venta. El reintento reenvía los mismos valores. Los eventos `FORMA_DE_PAGO` y
  `NRO_DE_PAGOS` se guardaron con `crear_evento_control` (versiones 358162 y 358163), porque la copia
  al VFS se trabó.

## 4. Compilación y verificación

- [x] 4.1 Ejecutar `compilar_y_previsualizar` para `100841368` y verificar `exitoso: true`. Después,
  en lectura fresca:
  - en `form.json`, `ENGANCHE_PESOS` tiene `COD_TIPO_CONTROL: 1` y `CLASE` `deshab jk_Moneda`, y
    sigue teniendo su evento BLUR;
  - en `form.html`, `id="ENGANCHE_PESOS"` es un `<input>` de texto con las clases `deshab` y
    `jk_Moneda`.
- [x] 4.2 Releer en fresco los cuatro `.js` editados y confirmar que conservan los cambios después de
  compilar.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Ampliar `playwright/specs/ingreso_contratos.spec.js`, que mockea webservices con
  `page.route`. Casos sobre `ENGANCHE_PESOS` (blur) con `FORMA_DE_PAGO` cargada:
  1. `PROC_CALC_FINANCIAMIENTO_IV` mockeado con `RESULTADO = 0`, `MENSAJE_ERROR` y
     `MONTO_MIN_ANTICIPO = 5000`, y la segunda llamada con `RESULTADO = 1`: se ve el `BSAlert`,
     `ENGANCHE_PESOS` queda en 5000, el segundo request lleva `ANTICIPO = 5000` y se aplican los
     valores del segundo.
  2. Las dos llamadas rechazadas: hay exactamente 2 requests (no hay loop) y los controles del
     financiamiento conservan sus valores previos.
  3. Rechazo sin `MONTO_MIN_ANTICIPO`: no hay segundo request y el anticipo cargado se conserva.
  4. `1500.50` válido: el request lleva `ANTICIPO = 1500.50`.

  Sumar un caso para `NRO_DE_PAGOS` (blur con `RESULTADO = 0`: aviso y controles sin cambios) y uno
  para `FORMA_DE_PAGO` con rechazo y restauración. Correr con `npm test -- -g "ingreso_contratos"` y
  verificar que pasan. El smoke genérico de `playwright/formularios.json` ya cubre la apertura del
  formulario.

  Resultado (2026-12-11): 6 casos en el describe "Anticipo mínimo" de
  `playwright/specs/ingreso_contratos.spec.js`: rechazo con vuelta al mínimo, sin loop, rechazo sin
  mínimo, decimales, `NRO_DE_PAGOS` y `FORMA_DE_PAGO`. Pasan los 6. La corrida completa
  `-g "ingreso_contratos"` (DESARROLLO) dio 26/28. Los 2 que fallaron (el smoke y `cantidad ""`)
  cortaron por timeout en `page.goto` (`networkidle`) al abrir la página, antes de llegar a la lógica
  del test, y pasan corridos solos.

  Ajuste: con `jk_Moneda` el punto es separador de miles (tipear `1500.50` deja `150050`). Los
  decimales se tipean con coma: `1500,50` envía `ANTICIPO=1500.50`, y así quedó el caso 4.

## 6. Verificación manual

- [x] 6.1 En DESARROLLO, con datos reales:
  1. Nuevo contrato y elegir una forma de pago con monto mínimo: el anticipo se precarga con el mínimo.
  2. Bajarlo y salir del campo: aviso con el importe y vuelve al mínimo, con cuota y saldo recalculados
     (no en cero).
  3. Con anticipo válido, "Agregar producto" funciona.
  4. El formato `jk_Moneda` se ve bien y permite tipear decimales.

  Requiere confirmación del desarrollador, con captura o descripción de lo visto.
  Confirmado por el desarrollador (2026-12-11), con LOTES FUTURO / MZ 1 SECTOR C /
  PF MZ 1 SECTOR C WEB / PLAN PARCELAS PF WEB / 12 PAGOS (mínimo 500.000): aparece el aviso con un
  anticipo menor, y con uno mayor o con decimales recalcula bien.

- [x] 6.2 Forzar desde la consola del navegador un `ENGANCHE_PESOS` menor al mínimo sin disparar el
  blur y hacer click en `BTN_ASIGNAR`: se ve el `MENSAJE_ERROR` del mínimo y no se agrega el producto
  (el bloqueo es del servidor). Requiere confirmación del desarrollador.

  Confirmado por el desarrollador (2026-12-11): con `$("#ENGANCHE_PESOS").val(100000)` sin blur y
  click en "Agregar producto" aparece el `MENSAJE_ERROR` del mínimo y no se agrega el producto.
