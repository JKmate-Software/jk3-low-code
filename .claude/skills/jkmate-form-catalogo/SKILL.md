---
name: jkmate-form-catalogo
description: >-
  Buscar formularios en el VCS de JK3 (estado, quién lo tiene tomado), inspeccionarlos sin tomarlos y
  crear un formulario común con ok (jk3-<Instancia>). Usar ante "buscá / listame los formularios de
  X", "¿quién tiene tomado X?", "inspeccioná / mostrame X", "creá un formulario", aunque no se nombre.
  Solicitar, tomar, enviar o liberar: jkmate-form-checkout.
---

Operaciones que no afectan a otros desarrolladores. Las reglas comunes (tools disponibles, lectura de
`ESTADO`/`TOMADO_POR`, carpetas, criterio de ok) están en `_shared/vcs-formularios.md`.

## 1. Buscar

Sin pedir permiso.

1. Verificá que esté `buscar_formulario_vcs` (sección 1 del compartido). Si falta, avisá que hace
   falta ADA ≥ 1.9.0; para un formulario ya montado podés igual responder con lo que hay en
   `JK3-ADA/Forms/` e `JK3-ADA/Inspect/`.
2. `buscar_formulario_vcs(filtro)` con el texto del pedido ("formularios de asientos" → `asientos`).
3. Marcá cada fila con un solo listado de las carpetas de `JK3-ADA/Forms/` y `JK3-ADA/Inspect/`
   (no por fila; cómo listarlas: sección 5 del compartido, el Glob no devuelve carpetas).
4. Tabla:

   | Código | Proceso | Nombre | Estado | Tomado por | Desde | En este checkout |
   |---|---|---|---|---|---|---|
   | 1002011628 | abm/ingreso_asientos | Ingreso de asientos | BLOQUEADO | <dev> | <fecha> | montado (`Forms/`) |

   "En este checkout": `montado (Forms/)`, `inspección (Inspect/)` o vacío.
5. La búsqueda devuelve como máximo 20 filas: si vienen 20, mostralas todas, avisá que el listado
   puede estar cortado y sugerí un filtro más preciso. Sin
   resultados: decilo y pedí otro filtro (un formulario recién creado solo existe en la base local:
   buscalo en `JK3-ADA/Forms/`). No encadenes búsquedas al azar (regla de exploración acotada de
   `CLAUDE.md`).

Para tomar, enviar o liberar alguno de la lista, pasá a `jkmate-form-checkout`.

## 2. Inspeccionar (ver sin tomar)

Nunca `tomar_formulario_vcs` para mirar un formulario.

1. Identificalo con `buscar_formulario_vcs` (si hay más de uno, pedí elegir).
2. Según quién lo tiene:
   - `BLOQUEADO` propio (carpeta en `JK3-ADA/Forms/`): ya está editable ahí; no hace falta
     inspeccionar (la tool lo rechaza).
   - `BLOQUEADO` por otro: `tomar_formulario_inspeccion(formId)` directo; muestra en vivo su trabajo en
     curso sin escribir nada.
   - Cualquier otro estado: avisá antes de llamar que la inspección primero **descarga el formulario
     de la central a la base de la instancia** (sin tomarlo), lo que actualiza esa versión para todos
     los que usan el entorno, y esperá el ok.
3. Verificá con un listado nuevo `JK3-ADA/Inspect/<cod>-*` (sección 5 del compartido) e indicá la carpeta: de solo lectura, y se
   vacía al reiniciar el servicio ADAJK3FS.
4. Al terminar (o si lo pide), ofrecé `liberar_inspeccion_formulario(formId)`: no toca la base ni el
   checkout, solo lo saca de `Inspect/`. Sin pedir confirmación.

## 3. Catálogos para el alta

- **Plantilla:** `listar_plantillas_jk3`. Por defecto 1; ofrecé otra solo si el desarrollador la pide.
- **Módulos:** `listar_modulos_disponibles`. Obligatorio al menos uno: si el pedido no lo dice, listá
  y pedí elegir antes de la confirmación.
- **Categoría:** por `categoriaVcs` (su `CODIGO_VCS`, igual en todos los entornos). Por defecto 270 =
  Archivo, propuesto en la confirmación. No uses `listar_categorias_proceso` (falla en DESARROLLO) ni
  pidas un `COD_CAT_PROCESO` local. Si el desarrollador quiere otra categoría, que dé el `CODIGO_VCS`.

Nunca inventes un código de plantilla, módulo o categoría.

## 4. Crear un formulario común

Solo formularios comunes: nacen vacíos y el agente arma los controles con las tools de estructura
(`crear_control`, etc.), según el change.

- **Pedido de ABM autogenerado** ("creá un ABM de la tabla CLIENTES"): explicá que este skill no genera
  el ABM desde la estructura de la tabla (`nombreTabla`), ofrecé crear un formulario común y armar los
  controles. Nunca pases `nombreTabla` ni uses `buscar_tablas_abm`.

1. Armá los parámetros:
   - `proceso`: siempre `abm/` + nombre en minúscula y snake_case (`abm/consulta_saldos_pasivos`).
     Corregí el formato si el pedido no lo respeta y mostralo.
   - `nombre`: visible; si no lo dieron, proponé uno a partir del proceso.
   - `modulos`, `codPlantilla`, `categoriaVcs`: sección 3.
   - `descripcion`: opcional (del change o del pedido).
2. Antes de confirmar, `buscar_formulario_vcs` con el nombre y un listado de `JK3-ADA/Forms/*-<nombre>`:
   si ya existe un formulario con ese proceso, mostralo y no crees otro sin que el desarrollador lo
   pida.
3. Confirmación (sección 6 del compartido):

   ```
   Crear formulario común — jk3-<Instancia> (base local)
   proceso: abm/<nombre>   nombre: <nombre visible>
   módulos: <...>   plantilla: <cod>   categoría (CODIGO_VCS): 270 (Archivo)
   descripción: <...>
   Efecto: alta en PROCESOS_SISTEMAS de la base local, vacío y tomado por vos. La central no lo
   conoce hasta enviarlo.
   ¿Lo creo?
   ```

4. Con el ok: `crear_formulario` sin `nombreTabla`. Error: mostralo textual y pará.
5. Informá el `COD_PROCESO_SISTEMA` nuevo, que quedó tomado por el desarrollador, la carpeta
   `JK3-ADA/Forms/<cod>-<nombre>/` (verificada con un listado nuevo: aparece en la siguiente lectura;
   si no, releé una vez y reportalo, la fila ya está en la base) y que **existe solo en la base
   local**: no aparece en `buscar_formulario_vcs` hasta el primer envío.
6. **Subida a la central:** el primer `enviar_formulario_vcs` (con `jkmate-form-checkout`) lo da de
   alta en la central y lo **libera** en las dos bases, como cualquier envío (ADA ≥ 1.9.0): deja de
   aparecer en `JK3-ADA/Forms/` y, para seguir editándolo, hay que solicitar (si hace falta) y volver a
   tomarlo. Conviene enviarlo cuando esté terminado.

## Guardrails

- Buscar e inspeccionar un formulario tomado por otro no piden confirmación; inspeccionar uno libre
  avisa antes (descarga a la base de la instancia); crear pide el ok de la sección 6 del compartido.
- Nunca `tomar_formulario_vcs` para ver un formulario, ni `nombreTabla` para crear.
- Nunca códigos inventados de plantilla, módulo o categoría.
