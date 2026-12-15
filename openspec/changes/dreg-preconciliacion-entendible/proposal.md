# Proposal

## Why

`abm/PreConciliaciones` (1111210218) es el último paso del circuito de conciliación bancaria y donde
se pierde el trabajo de los pasos anteriores. En FUTURO testing, de 2.297 líneas de banco importadas
solo 223 quedaron conciliadas (10 %), 118 de esas quedaron "sin guardar" porque "Guardar" está
escondido en el modal de conciliados, y un solo período se cerró por este camino. El cruce
automático exige la fecha exacta (con 3 días de tolerancia se habrían recuperado 23 de 29 líneas
pendientes analizadas), puede usar dos veces una misma línea del banco (PC-04), depende del lector
viejo por banco (PC-06) y no dice qué hizo; el manual valida con signos e importes distintos al
automático (PC-03, PC-05). Es el paso 4 del plan de `docs/auditorias/conciliacion-bancaria/
auditoria-conciliacion-bancaria.md` (§5, §7.5, §8), después de formatos, períodos e importación.

## What Changes

- **Motor de conciliación nuevo** (`PROC_CONCILIAR_AUTOMATICO` + privado `PRV_CONCILIAR_PAR`):
  - cada línea del banco se usa una sola vez;
  - primero por **referencia** (Nº de operación del banco contra serie del comprobante, Nº de cheque
    o últimos 6 dígitos del cupón), después por **importe, lado y fecha** dentro de la **tolerancia
    de la cuenta**, solo si el candidato es único en las dos direcciones;
  - no depende de `BANCOS.FORMATO_IMPORTACION`;
  - devuelve un resumen: conciliados por referencia y por importe, pendientes de cada lado y
    sugerencias.
- **Tolerancia de días por cuenta**: columna nueva `CUENTAS_FONDOS.DIAS_TOLERANCIA_CONCILIACION`
  (NULL = 3), visible y editable en Pre Conciliación (`PROC_SET_TOLERANCIA_CUENTA`).
- **Sugerencias para confirmar**: `PROC_LIST_SUGERENCIAS_CONCILIA` propone, para lo que quedó
  pendiente, la línea del banco del mismo lado e importe más cercana (ventana de hasta 7 días); el
  usuario marca las que acepta y las concilia en una sola llamada (`PROC_CONCILIAR_PARES`). Nunca
  se concilia sola una sugerencia.
- **Todo queda guardado al conciliar** (automático, sugerencias y manual): desaparece el paso
  "Guardar". Las conciliaciones viejas que quedaron sin guardar se confirman con un botón propio
  (`PROC_GRABAR_PRECONCILIACION`, existente) que solo aparece si hay alguna.
- **Pantalla por pasos**: 1 Cuenta y período (estado, extracto, pendientes, tolerancia, líneas
  importadas/conciliadas — `PROC_GET_RESUMEN_CONCILIACION`); 2 Conciliar (un botón que trae
  pendientes y concilia, con resumen); 3 Pendientes lado a lado con sugerencias y selección manual
  con totales en el idioma del banco; 4 Conciliados del período en la pantalla (sin modal) con
  Desconciliar. Guía en pantalla con el estilo de los pasos anteriores. Un solo "Imprimir".
- **Se retira** "Eliminar" (borraba toda la conciliación del período, incluido el histórico), el
  modal "Ver conciliados", las solapas vacías y los 8 botones ocultos, los eventos duplicados, unas
  550 líneas de visor de imágenes sin uso y las funciones muertas; `alert`, `fetch`, `setTimeout`
  con texto y el CDN externo.
- **Etiqueta Debe/Haber correcta** (N-1): `PROC_IMPORT_CARTOLA` graba 0 en vez de NULL y
  `PROC_GEN_MOVIMIEN_CARTOL` calcula el tipo con `COALESCE`; un débito de un CSV de dos columnas ya
  no aparece como crédito.
- **Manual coherente con el automático** (PC-03, PC-05): misma columna de importe (`IMPORTE`), mismo
  criterio de lado, validación con decimales; 1:N y N:1 permitidos, N:M no.
- Fuera de este change (siguiente, C): cerrar el período exigiendo cuadre y reporte de conciliación.

## Capabilities

### New Capabilities
- `PreConciliaciones/conciliacion-cartola-sistema`: cruce de las líneas del banco con los
  movimientos del sistema de un período (automático, sugerencias, manual, desconciliar) y su
  presentación en Pre Conciliación.

### Modified Capabilities
- `ImportarCartola/importacion-cartola-con-formato`: la línea importada guarda 0 (no vacío) en el
  lado que no corresponde. La capability nace en `dreg-importar-cartola-entendible` (sin archivar):
  este change se archiva después de aquel y de `dreg-importar-cartola-excel`.

## Impact

- **Formularios**:
  - `JK3-ADA/Forms/1111210218-PreConciliaciones/`: reestructura completa de controles y eventos
    (`FORM_SCRIPTS`, `FORM_ONLOAD`, clicks, `ONSELECTITEM`, eventos de grilla); se eliminan controles
    (modal `MODAL_CONCIL`, `TABCONTAINER` 111121451 y sus 8 botones, HTMLBOX 111121462 con CDN,
    DIV de fechas del extracto) y eventos duplicados.
  - `JK3-ADA/Forms/1111210215-ImportarCartola/`: sin cambios de pantalla (solo el SP).
- **Tools MCP**: `crear_control`, `modificar_control`, `eliminar_control`, `agregar_columna_grilla`,
  `modificar_columna_grilla`, `eliminar_columna_grilla`, `crear_evento_control`,
  `crear_evento_columna_grilla`, `crear_webservice_desde_procedure`, `linkear_webservice_formulario`,
  `compilar_y_previsualizar`.
- **BD** (scripts en `db-scripts/PreConciliaciones/` y `db-scripts/ImportarCartola/`):
  - `ALTER TABLE CUENTAS_FONDOS ADD DIAS_TOLERANCIA_CONCILIACION SMALLINT DEFAULT 3` (columna
    nueva, nullable; no toca filas).
  - Nuevos: `PRV_CONCILIAR_PAR`, `PROC_LIST_SUGERENCIAS_CONCILIA`, `PROC_CONCILIAR_AUTOMATICO`,
    `PROC_CONCILIAR_PARES`, `PROC_GET_RESUMEN_CONCILIACION`, `PROC_SET_TOLERANCIA_CUENTA`.
  - Modificados (con respaldo en `rollback/`): `PROC_GEN_MOVIMIEN_CARTOL`, `PROC_IMPORT_CARTOLA`.
  - `PROC_CONCILIACION_CARTOLAS_JK3` queda en la base sin uso desde esta pantalla (no se borra).
- **Consumidores de objetos modificados** (`JKMT_DONDE_SE_USA`):
  - `PROC_GEN_MOVIMIEN_CARTOL` → `abm/PreConciliaciones` (`FORM_SCRIPTS`): riesgo **MEDIO** (cambia
    la etiqueta `TIPO_SALDO` de las líneas con `DEBE` NULL; firma igual). Único consumidor.
  - `PROC_IMPORT_CARTOLA` → `abm/ImportarCartola` (`FORM_SCRIPTS`): riesgo **MEDIO** (graba 0 en vez
    de NULL; firma igual). Único consumidor.
  - `CUENTAS_FONDOS` (tabla): la usan `abm/cuentas_fondos`, triggers y vistas
    (`CUENTAS_FONDOS_IMPUTABLES`, `VMOVIMIENTO_FONDO`, `V_CUENTAS_FONDOS_USUARIOS_*`): riesgo
    **BAJO** (columna agregada, nullable, sin cambios en las existentes).
- **Dependencias** a declarar en `dependencias/dependencias.json` de 1111210218: webservices nuevos
  (`PROC_CONCILIAR_AUTOMATICO`, `PROC_LIST_SUGERENCIAS_CONCILIA`, `PROC_CONCILIAR_PARES`,
  `PROC_GET_RESUMEN_CONCILIACION`, `PROC_SET_TOLERANCIA_CUENTA`) y los existentes que se usan sin
  declarar (`PROC_SET_SEMI_CONCILI_BANCARIA`, `PROC_SET_SEMI_CONCILI_CARTOLA`,
  `PROC_GRABAR_REL_CARTOLA`, `PROC_ELIMINA_DET_CONCILIA_XCOD`, `PROC_GRABAR_PRECONCILIACION`) y el
  reporte `ConciliacionBancaria`.
- **Comportamiento**: lo conciliado queda firme al momento (se corrige con Desconciliar); el
  automático concilia más (tolerancia) pero solo lo inequívoco; ya no se puede borrar de un clic toda
  la conciliación de un período.
- **FUTURO**: requiere script de despliegue (columna + 6 SP nuevos + 2 modificados) y bajar el
  formulario; fuera de este change.
