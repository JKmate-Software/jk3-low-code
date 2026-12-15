## Context

Ver proposal.md (Why) y `docs/explorations/74954-modificar-cuota-periodica-validacion.md`.

- **Búsqueda**: ModificarCuota embebe el frame `abm/DlgBuscarContrado` (1111210199), que también usan
  AutorizarVenta, InformeCarnet, gestionpreventa y gestorfirmaasesor. Su `FORM_SCRIPTS` define
  `BuscNombre`/`BuscNroDocu`/`BuscNombreConfig`/`BuscCarnet`, que arman `parametros`
  (`ENTRADA_NOMBRE`, `ENTRADA_NRO_DOCUMENTO`, `ENTRADA_CLIENTE_CONFIGURACION`, `COD_CONFIGURACION_ING`) y
  llaman a `BuscaDatos`, que agrega `SOLO_ACTIVO` y abre `CONSULTA_CO_TITULAR_FILTRO`. `BuscaDatos` y
  `BuscNombre` están definidas dos veces (idénticas). `llenarcampos(fila)` usa `COD_CLIENTE`,
  `COD_CONFIGURACION`, `NOMBRE`, `NRO_DOCUMENTO` y `NOMBRE_CONFIGURACION`. El frame está tomado por
  DENCINADEV-PROMED desde el 28/08/2025.
- **Cuotas**: `GRID_CUOTAS` (SELGRID) se llena en `BuscarDts()` con `PROC_GET_CUOTAS_PERIODICAS_PURA` y ya
  admite selección múltiple (`AnularCuota` usa `FuncionesGrillas.seleccionado("GRID_CUOTAS")`). El
  `FORM_SCRIPTS` vigente en DESARROLLO (`COD_MODIFICACION` 20, 04/11/2026) ya incluye
  `registrarContactoModCuota` y `concatenarAviso` del change `dm-modificarcuota-contacto-mod-cambio-cuota`.
- **Datos** (oasis-test): en 225.412 cuotas impagas no anuladas se cumple siempre
  `TOTAL = MONTO + GASTOS + PUNITORIO - DESCUENTO`; `TOTAL` es columna física sin trigger que la calcule.
  Ninguna tiene convenio, refinanciación, referencia de cobro, traslado de anticipo ni cobro móvil.
- **Referencia desktop** (`C:\Delphi\moduloventas\FichaCuotasPeriodicasCompleto.pas`, sobre
  `FichaCuotasPeriodicas.pas`): edición libre de `MONTO` por celda, bloqueada solo si la cuota tiene
  comprobante de emisión, facturación o imputación; graba con UPDATE directo y deja un contacto genérico.
  Se reutiliza la idea (elegir cuotas puntuales, cambiar el monto), no el mecanismo.

## Goals / Non-Goals

**Goals:**
- Que ModificarCuota funcione en clientes sin grupo familiar sin cambiar los otros 4 formularios del frame.
- Cambiar el monto de varias cuotas en una sola operación atómica, con un control de "cuota usada" más
  estricto que el de desktop y con rastro.

**Non-Goals:**
- Importe del contrato para cuotas futuras (precio de categoría / fecha-importe).
- Editar gastos, descuento o punitorio por cuota.
- Limpiar el código duplicado del frame.

## Decisions

### D1. SP y browser de búsqueda propios
`PROC_LIST_CONTRATOS_CUOTA_PER(COD_CONFIGURACION_ING, ENTRADA_NOMBRE, ENTRADA_NRO_DOCUMENTO,
ENTRADA_CLIENTE_CONFIGURACION, SOLO_ACTIVO)`, set-based, con `UNION` de:
1. titular: `CONFIG_CUOTAS_PERIODICAS` ⨝ `CLIENTES` por `COD_CLIENTE` (`PARENTESCO` = 'TITULAR');
2. grupo familiar: `CONFIG_CUOTA_PER_CLIENTES` ⨝ `CLIENTES` ⨝ `CAT_AFILIADO`, excluyendo la fila del
   mismo cliente que ya es titular del contrato.

El filtro se aplica sobre la persona (nombre `STARTING WITH UPPER(...)`, documento exacto), sobre el titular
para `ENTRADA_CLIENTE_CONFIGURACION`, y sobre `COD_CONFIGURACION` para el carnet. Sin ningún filtro no
devuelve filas. Salidas: `COD_CONFIGURACION`, `COD_CLIENTE`, `NOMBRE`, `NRO_DOCUMENTO`, `PARENTESCO`,
`COD_CLIENTE_CONFIGURACION`, `NOMBRE_CONFIGURACION`, `FECHA_BAJA`, `ESTADO_DEUDA`. Es SP de consulta para
browser: no lleva `RESULTADO`/`MENSAJE_ERROR`. El browser `BROW_PROC_LIST_CONTRATOS_CUOTA_PER` hace
`SELECT FIRST(100) ... FROM PROC_LIST_CONTRATOS_CUOTA_PER(@...)` sin filtro de `ORDEN`, con los mismos
nombres de parámetro que arma el frame.

Alternativas: modificar `CONSULTA_CO_TITULAR_FILTRO` o el `ORDEN NOT IN (0)` del browser (descartado: 17
procesos y ~20 webservices dependen de ellos); llamar a `CONSULTA_CO_TITULAR_FILTRO_JK3` (descartado: por
nombre y documento también busca solo en `CONFIG_CUOTA_PER_CLIENTES`).

### D2. Hook opcional en el frame
En `BuscaDatos` (las dos copias, para que no dependa de cuál gana):
`let nombreBrowser = (typeof FRAME_BUSCCONTRATO_BROWSER !== "undefined" && FRAME_BUSCCONTRATO_BROWSER) ?
FRAME_BUSCCONTRATO_BROWSER : "CONSULTA_CO_TITULAR_FILTRO";`. ModificarCuota define
`var FRAME_BUSCCONTRATO_BROWSER = "BROW_PROC_LIST_CONTRATOS_CUOTA_PER";` al inicio de su `FORM_SCRIPTS`.
`typeof` evita errores en formularios que no la definen, y la variable se lee al buscar, no al cargar, así
que el orden de carga de los scripts no importa. Prefijo `FRAME_` por convención de identificadores de
frame. Decisión del desarrollador frente a redefinir `BuscaDatos` en el formulario o agregar un botón de
búsqueda propio.

### D3. Un solo SP con lista en BLOB para el cambio de monto
`PROC_SET_MONTO_CUOTAS_PER(P_COD_CONFIGURACION INTEGER, P_CUOTAS BLOB SUB_TYPE 1, P_MONTO DECIMAL(18,2),
P_COD_USUARIO INTEGER)`. `P_CUOTAS` es `CUOTA;PAGO` separadas por `|` (ej. `12;1|13;1|14;2`), partido con
`SPLIT_STRING` (existente). Devuelve una fila por cuota: `CUOTA`, `PAGO`, `MONTO_ANTERIOR`, `MONTO_NUEVO`,
`CAMBIADA` (1/0), `MOTIVO`, más `RESULTADO`/`MENSAJE_ERROR`. Si falla una validación de parámetros
(contrato inexistente, lista vacía, monto <= 0) devuelve una sola fila con `RESULTADO = 0`. Sin `WHEN ...
DO`: un error de base deshace todo y se propaga. `P_COD_USUARIO` queda para trazabilidad futura; hoy el
rastro es el contacto (D5).

Parámetros del webservice: `P_COD_CONFIGURACION` Integer, `P_CUOTAS` Text, `P_MONTO` Double (mismo tipo que
`DESCUENTO` de `PROC_INS_DESCU_FIJOS_CUOTA_PER`), `P_COD_USUARIO` Integer. Verificar con
`consultar_parametros_webservice` después de crearlo.

Alternativa: llamar un SP por cuota en loop, como `AnularCuota` (descartado: la convención prohíbe el loop de
webservice y no sería atómico).

### D4. Criterio de cuota modificable y recálculo
Una cuota se cambia si cumple todas las condiciones del spec. El motivo de salteo es la primera condición que
falla, en este orden: no existe en el contrato, anulada, pagada, rendida, con movimiento de fondos, para
imprimir, emitida, facturada, imputada, en convenio, refinanciada, con referencia de cobro, con traslado de
anticipo, cobrada vía móvil. Se basa en `PROC_ACT_IMPORTE_CUOTA_PER`, sin su condición `PAGO = 1` y sumando
las columnas de uso que no revisaba. Al terminar, si cambió al menos una cuota, ejecuta
`PROC_APLIC_DESC_RECAR_CUO_PER(P_COD_CONFIGURACION)` (lo mismo que hace hoy `GuardarDescuento`) y recalcula
`TOTAL = MONTO + GASTOS + PUNITORIO - DESCUENTO` en las cuotas cambiadas.

### D5. JS en ModificarCuota
Funciones nuevas en `FORM_SCRIPTS`: `abrirCambiarMonto()` (valida selección y abre `MODAL_CAMBIAR_MONTO`) y
`guardarCambiarMonto()` (valida monto, arma `P_CUOTAS` desde las filas seleccionadas, llama a
`WebserviceJKMT.Ejecutar("PROC_SET_MONTO_CUOTAS_PER", ...)` con callback de error y chequeo de `RESULTADO`,
muestra el resultado agrupado en cambiadas y salteadas con su motivo, registra el contacto con las cambiadas
vía `registrarContactoModCuota` y `concatenarAviso`, cierra el modal y llama a `BuscarDts()`).
`MONTO_NUEVO` es INPUT TEXT (1) con clase `jk_Moneda` (CTRL-02/03). El modal sigue el patrón de
`ML_PARTIRCUOTA` (Carnet y cantidad de cuotas como STATIC, botones Guardar/Cancelar).

## Risks / Trade-offs

- [Frame tomado por otro desarrollador] → task previa para pedir que lo envíe/libere. El cambio de monto no
  depende del frame: se puede implementar y probar en DESARROLLO buscando por carnet desde un contrato con
  grupo familiar; el pase a Oasis necesita las dos partes.
- [`PROC_APLIC_DESC_RECAR_CUO_PER` recalcula descuentos y gastos de todas las cuotas sin comprobantes del
  contrato, no solo las seleccionadas] → es el comportamiento actual del formulario al cargar un descuento;
  se documenta y se verifica que las cuotas no seleccionadas mantengan su `MONTO`.
- [Repreciar deuda vieja por error] → el usuario elige las cuotas; el modal muestra cuántas se van a cambiar
  y el resultado lista cada una con su monto anterior. El contacto deja el rastro.
- [Pasar el formulario a Oasis sin los objetos del change de dm] → cada acción mostraría el aviso de falla
  del contacto. El pase debe incluir `PROC_INS_CONTACTO_MOD_CUOTA`, su webservice y la macro `CATM_MODCU`.
- [Nombre de spec `modificar_cuota/` vs carpeta de scripts `ModificarCuota/`] → se sigue lo que ya usa el
  change de dm para el mismo formulario, para no partir sus specs ni sus scripts en dos carpetas.

## Migration Plan

1. Aplicar los dos SPs en DESARROLLO (`jkmate-apply`, con ok). Son nuevos: rollback = `DROP PROCEDURE`.
2. Crear webservice y browser, tomar ModificarCuota y el frame, implementar, compilar y probar.
3. Enviar ambos formularios a la central (`jkmate-form-checkout`).
4. Pase a oasis-test: SPs, webservice, browser, los dos formularios y los objetos del change de dm
   (`CATM_MODCU` con la categoría que defina Oasis, o vacía para no registrar contactos).
