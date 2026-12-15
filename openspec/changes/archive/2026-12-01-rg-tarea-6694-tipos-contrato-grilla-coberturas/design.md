## Context

`abm/tipos_contratos` (proceso 1002011687) es un ABM sobre `TIPOS_CONTRATOS` con solapas bajo el TABS
`CONTROL_FORM_100203309`: Configuracion (`100203312`), Asociaciones (`100203377`), Coberturas
(`100203313`), Condicionales (`111746330`), Texto HTML y Firma Electrónica. El mismo formulario ya resuelve
grillas de detalle con DATAGRID + `TABLA_ASOCIADA`: `GRILLA_PLAN_VENTAS2`, `GRILLA_LISTA_PRECIOS` y la de
Condicionales (`CONTROL_FORM_111746331` → `TIPOS_CONTRAT_CONDICIONALES`).

`TIPOS_CONTRATOS_COBERTURAS`: `COD_TIPO_CONTRATO`, `COD_COBERTURA` (PK compuesta, FK a `TIPOS_CONTRATOS`
y `COBERTURA`), `COD_TIPO_SERVICIO` y `COD_EMPRESA` (nullables, vacías en DESARROLLO y en Valles Unidos).
Misma forma que `TIPOS_CONTRAT_CONDICIONALES`. Ningún evento del formulario referencia
`CONTROL_FORM_100203459`, la solapa Coberturas ni la tabla.

## Goals / Non-Goals

**Goals:**
- Resolver todo con controles y columnas declarativas, reutilizando el patrón de la grilla Condicionales.

**Non-Goals:**
- Modificar los SPs que leen `TIPOS_CONTRATOS_COBERTURAS` o imponer una cobertura única por tipo.
- Limpiar los controles inactivos de la solapa Coberturas (`GRILLA_TIPO_SERV`, `btnAgregarTipoServicio`,
  `BTN_ELIMINAR_TIPO_SERV`, `SELECT_TIPO_SERV`, etc.) y sus eventos.

## Decisions

**D1. Mover el combo con `mover_control`, sin recrearlo.** Conserva el `COD_PROCESO_SISTEMA_CONTROL`
`100203459`, su `CAMPO` y su dataset; el ABM sigue grabándolo igual. Se ubica inmediatamente
después de "Color Web" (`COLOR_PICKER_WEB`, 1117412279) y antes de Observaciones. Como `mover_control` no
fija la posición, el orden se ajusta con `modificar_control`: los hermanos con `ORDEN` 6 a 19 bajan uno
(5 a 18) y el combo pasa a `ORDEN` 19; Observaciones (20) y Devengamiento (21) no cambian. Además, `modificar_control` fija `RESPONSIVE = col-md-4` (hoy `col-md-6`), para que el combo ocupe el
mismo ancho que Color Web y sus vecinos de la solapa. Alternativa descartada: crear un combo nuevo y desactivar el viejo (duplica controles sin
beneficio).

**D2. DATAGRID con `TABLA_ASOCIADA`, clonando la grilla Condicionales.** GRID-01 se cumple (el formulario
es ABM, `NOMBRE_TABLA = TIPOS_CONTRATOS`). El ABM estándar graba la grilla con el registro; no hace falta
JS ni SPs. Columnas:

| Columna | CAMPO | Tipo | CLAVE_PRIMARIA | CLAVE_PRIMARIA_ABM | EDITABLE | OCULTA | GRABAR | REQUERIDO | ORDEN |
|---|---|---|---|---|---|---|---|---|---|
| COD_TIPO_CONTRATO | `COD_TIPO_CONTRATO` | INPUT TEXT (1) | 1 | 1 | 0 | 1 | 1 | 0 | 1 |
| Cobertura | `COD_COBERTURA` | SELECT AJAX (17) | 1 | 0 | 1 | 0 | 1 | 0 | 2 |
| Tipo Servicio Sepelio | `COD_TIPO_SERVICIO` | SELECT AJAX (17) | 0 | 0 | 1 | 0 | 1 | 0 | 3 |
| Empresa | `COD_EMPRESA` | SELECT AJAX (17) | 0 | 0 | 1 | 0 | 1 | 0 | 4 |

`CLAVE_PRIMARIA_ABM = 1` en `COD_TIPO_CONTRATO` es el vínculo con la cabecera (como en las otras tres
grillas del formulario). Alternativa descartada: SELGRID + webservices de ABM (más código para lo mismo).

**D3. Dataset del desplegable: `SELECT COD_COBERTURA, DESCRIPCION FROM COBERTURA`.** Excepción consciente a
CTRL-01 (`docs/convenciones/preferencias-formularios.md`, dataset por SP), decidida por el desarrollador:
es el mismo criterio que la grilla Condicionales de este formulario (`SELECT * FROM CONDICIONALES_ASIENTOS`)
y, al no filtrar vigencia, una cobertura vencida ya asignada sigue mostrando su descripción.
Alternativas descartadas: `PROC_GET_COBERTURAS(0)` (solo vigentes: filas existentes quedarían sin
descripción) y un SP nuevo (sumaba un script de BD sin cambio funcional). `CAMPO_CLAVE_DATASET =
COD_COBERTURA`, `CAMPO_DESC_DATASET = DESCRIPCION`.

**D4. Tipo de servicio y empresa por fila, con datasets por SP.** Ambas columnas apuntan a SPs existentes
sin parámetros de entrada, así que cumplen CTRL-01:
- `COD_TIPO_SERVICIO`: `select * from PROC_GET_TIPO_SERVICIO` (el mismo del combo de cabecera
  `CONTROL_FORM_100203459`), clave `COD_TIPO_SERVICIO`, descripción `DESCRIPCION`.
- `COD_EMPRESA`: `select * from PROC_GET_EMPRESAS`, clave `COD_EMPRESA`, descripción `RAZON_SOCIAL`
  (se descarta `NOMBRE_FANTASIA` porque puede venir vacío).

Son opcionales porque las columnas admiten `NULL`. El `COD_TIPO_SERVICIO` de la fila es independiente del
de la cabecera (`TIPOS_CONTRATOS.COD_TIPO_SERVICIO`): los SPs con `FIRST 1` leen el de la cabecera y no
usan los de la fila.

## Risks / Trade-offs

- [`FIRST 1` sin orden en `PROC_CREAR_SERV_SEP_X_CONT`, `PROC_AGREGAR_CONTRATO_SERV_SEP` y
  `PROC_GET_ART_CONTRATO_PRE`] La PK permite varias coberturas por tipo; con más de una, la cobertura que
  usan esos SPs al generar el servicio de sepelio es indeterminada. → Se asume una cobertura por tipo de
  contrato; queda como pregunta al responsable de la tarea (CLEHMANN). Si confirma que puede haber
  varias, se abre otro change para definir el criterio en esos SPs.
- [Cambio de datos en Valles Unidos] La tabla está vacía y esos SPs hoy reciben `COD_COBERTURA = NULL`;
  al cargar coberturas empiezan a recibir un valor. → Comunicarlo al cliente al cerrar; el formulario solo
  habilita la carga, no carga datos.
- [Excepción a CTRL-01] El dataset queda como SQL directo. → Registrado acá; mismo patrón que la grilla
  vecina.

## Migration Plan

Sin migración de datos ni de esquema. El cambio viaja con el formulario al enviarlo al VCS. Rollback:
`mover_control` del combo de vuelta a `100203313` y `eliminar_control` del DATAGRID.
