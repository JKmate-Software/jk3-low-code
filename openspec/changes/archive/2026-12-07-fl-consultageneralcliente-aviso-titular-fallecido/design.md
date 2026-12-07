# Design

## Context

Ver proposal.md - Why. `cargarContratosClientes(CodCliente, cod_propuesta)` invoca
`contratosClientesPar` (`PROC_CONTRATOS_CLIENTES_PAR`) y vuelca el resultado en `GRILLAHOJA2`. En la
búsqueda por cliente el SP recorre los contratos del cliente buscado y devuelve **todas** las personas
de cada contrato (`CONTRATOS_CLIENTES` por `COD_CONTRATO`), con `TIPO_CARACTER`, `PROPUESTA` y
`FECHA_FALLECIMIENTO`. Ya tiene todo lo que necesita el aviso, sin tocar la base.

`limpiarGrillas()` vacía las grillas del formulario al iniciar una búsqueda nueva.

El change `dm-consultageneralcliente-mantencion-liberada` (otro desarrollador, archivado 2026-12-02)
tocó el mismo SP (migración central 82), la misma función y la misma grilla. La copia montada en
PLENITEST es anterior a ese change.

## Goals / Non-Goals

**Goals:**
- Aviso visible sin scroll, armado en el cliente a partir del resultado que ya se descarga.

**Non-Goals:**
- Marcar al cliente como fallecido desde una inhumación del parque (`INHUMADOS` no tiene
  `COD_CLIENTE`; va en otro change).
- Mostrar "titular fallecido" en el estado de cuenta (pantalla e impreso).
- Cambiar la columna "Fallecimiento" o `PROC_CONTRATOS_CLIENTES_PAR`.

## Decisions

**Aviso en un HTMLBOX (29), no en PARRAFO ni en `BSAlert`.** PARRAFO no renderiza su texto en esta
plataforma. Un `BSAlert` es modal y se cierra: el aviso tiene que quedar a la vista mientras se
consulta el cliente. El HTMLBOX va en el panel `CONTROL_FORM_10020273` con `ORDEN` anterior a
`GRILLAHOJA2` y `RESPONSIVE` `col-md-12`. Su `TEXTO` arranca vacío; el contenido lo inyecta el JS con
jQuery, sin estilos en línea (solo clases `alert alert-danger rounded-3`; `rounded-3` redondea las esquinas, a pedido del desarrollador).

**Armar el aviso en JS sobre el mismo resultado, no con un SP nuevo.** El dato ya llega en cada fila;
un SP o campo extra sumaría una llamada o tocaría un SP compartido (`abm/infoparcelas` también lo
consume) sin ganar nada. Se recorre `resultados` **antes** del formateo de fechas del `forEach`
existente (que reemplaza `FECHA_FALLECIMIENTO` por texto `DD/MM/YYYY` o `""`), se filtran las filas
`TIPO_CARACTER == 'Titular'` con `FECHA_FALLECIMIENTO` no nula y se agrupa por `PROPUESTA` para no
repetir una propuesta (puede tener varias filas). Se usa el valor de `PROPUESTA` que muestra la grilla
(el número de propuesta, ej. `14935`), así el texto coincide con la columna PROPUESTA que ve el usuario.

**Criterio de titular: `TIPO_CARACTER = 'Titular'`** (confirmado por el desarrollador). El catálogo
`CARACTER_TITULARES` decide; `TIPO_CARACTER` nulo (ej. "TITULAR ANTERIOR") no dispara el aviso. Si
un carácter como "TITULAR SIN EFECTO" no debe avisar, se corrige su tipo en el catálogo, no en el
código. La columna usa el dominio `T_CARACTER_TITULAR` (CHECK: `NULL` o 'Titular', 'Co-Titular',
'Beneficiario', 'Garante', 'Referido', 'Familiar'), así que la comparación es exacta contra
'Titular', sin `trim` ni mayúsculas. 'Co-Titular' no dispara el aviso (confirmado por el
desarrollador: el ticket pide "titular fallecido").

**Funciones nuevas en `FORM_SCRIPTS`**: `mostrarAvisoTitularFallecido(resultados)` y
`ocultarAvisoTitularFallecido()`, con plantilla `[PROPUESTA]`/`[FECHA]` + `.replace()` (convención
JK3). `cargarContratosClientes()` llama a la primera; `limpiarGrillas()` llama a la segunda, igual que
el `callbackError` de `cargarContratosClientes()` (que además pasa de `alert` a `BSAlert`).

## Risks / Trade-offs

- [Copia del formulario desactualizada frente a la central] → task 1: traer el formulario de la
  central con `jkmate-form-checkout` y aplicar las migraciones 75 y 82 desde ClienteFlutterMigraciones
  antes de editar; verificar que `cargarContratosClientes()` ya formatee `MANTENCION_LIBERADA`. Si se
  edita la copia vieja, el envío pisaría las columnas de mantención liberada.
- [`PROPUESTA` llega como el número de propuesta (ej. `14935`), no como `LEGAJO / Cont: CONTRATO`] → una línea por
  propuesta en `col-md-12`.
- [Un cliente con muchas propuestas con titular fallecido hace crecer el aviso] → caso raro; se
  listan todas, como pidió el desarrollador.
- [Datos de prueba en PLENITEST: un solo titular fallecido, sin beneficiarios] → fixture en
  `datos-prueba/` que carga `FECHA_FALLECIMIENTO` a un titular con dos contratos y beneficiarios.

## Migration Plan

Instalación en un cliente (ej. Tepic): el formulario `consultageneralcliente` desde la central y, si
la base no lo tiene, `PROC_CONTRATOS_CLIENTES_PAR` en la versión de la migración 82 (incluye
`FECHA_FALLECIMIENTO` y las salidas de mantención liberada que usa el formulario de la central). No
instalar la versión del script `aplicados/20260908-...` sobre una base que ya tenga la 82: le quitaría
`MANTENCION_LIBERADA`/`FECHA_LIBERACION`. Rollback: volver el formulario a la versión anterior; no hay
cambios de base.
