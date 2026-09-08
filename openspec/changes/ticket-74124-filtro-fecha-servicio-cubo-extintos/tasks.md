## 1. Confirmar decisiones abiertas con el desarrollador

- [x] 1.1 Confirmar con el desarrollador las 4 preguntas abiertas de `proposal.md` (semántica OR,
      nombres de parámetros `FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO`, comportamiento sin ningún
      rango completo, ubicación del script en `db-scripts/cubos_paneles/pendientes/`) antes de
      redactar el script SQL final -- verificar respondiendo cada una explícitamente, no asumir.
      Confirmado (2026-09-01): OR, nombres tal cual, `db-scripts/cubos_paneles/pendientes/`, y
      comportamiento del par nuevo con `NULL` igual al que ya tienen hoy `FECHA_DESDE`/`FECHA_HASTA`
      (el desarrollador aportó además el DDL real y la query de llamado actual del panel).

## 2. Redactar el script de base de datos

- [x] 2.1 Escribir el script `CREATE OR ALTER PROCEDURE CUBO_INHUMADOS_SEV_SEP` en
      `db-scripts/cubos_paneles/pendientes/agregar-filtro-fecha-servicio-cubo-extintos.sql`, agregando
      los parámetros `FECHA_DESDE_SERVICIO DATE DEFAULT NULL` / `FECHA_HASTA_SERVICIO DATE DEFAULT
      NULL` y reescribiendo el `WHERE` de la rama `ES_INHUMACION = 0` según la lógica OR de
      `specs/cubos_paneles/filtro-fecha-servicio-panel-extintos/spec.md` -- **no ejecutar el script
      contra ninguna base**, solo dejarlo escrito para revisión del desarrollador (el SP vive en la
      instancia de Flores, sin acceso desde este repo).
- [x] 2.2 Verificar que el script preserva sin cambios la rama `ES_INHUMACION = 1` y el resto de la
      lógica del procedure (el `SELECT FIRST 1` de `ATAUD`, los joins, las columnas de `RETURNS`) --
      revisión de diff línea por línea contra el DDL original documentado en `design.md`.
      Verificado contra el DDL real aportado por el desarrollador: única diferencia es la firma
      (2 parámetros nuevos `DEFAULT NULL`) y el `WHERE` de la rama `ES_INHUMACION = 0` (condición OR
      agregada); rama `ES_INHUMACION = 1`, joins, `SELECT FIRST 1` de `ATAUD` y `RETURNS` idénticos.

## 3. Confirmación y aplicación (desarrollador)

- [x] 3.1 El desarrollador revisa el script de `db-scripts/cubos_paneles/pendientes/` y confirma
      explícitamente antes de aplicarlo -- ningún DDL se ejecuta sin esa confirmación.
- [x] 3.2 El desarrollador aplica el script manualmente contra la BD de la instancia de Empresa
      Flores (fuera del alcance de las tools de este repo). Confirmado aplicado (2026-09-01);
      movido a `db-scripts/cubos_paneles/aplicados/20260901-agregar-filtro-fecha-servicio-cubo-extintos.sql`
      (junto con `20260901-agregar-parametros-fecha-servicio-cubo-extintos.sql`, también confirmado
      aplicado).

## 4. Verificación del fix

- [ ] 4.1 Verificación manual (desarrollador, con captura o descripción explícita de lo visto): correr
      `CUBO_INHUMADOS_SEV_SEP` con `FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO` cubriendo julio y
      agosto de 2026 y confirmar que los 12 servicios previamente faltantes (12138, 12139, 12140,
      12143, 12363, 12369, 12370, 12371, 12372, 12373, 12374, 12375) ahora aparecen en el resultado.
- [ ] 4.2 Verificación manual (desarrollador): confirmar que el servicio anulado `12321` sigue
      ausente del resultado (comportamiento correcto, no debe cambiar).
- [ ] 4.3 Verificación manual (desarrollador): correr el procedure con el llamado posicional actual
      de 3 argumentos (`CUBO_INHUMADOS_SEV_SEP(:FECHA_DESDE, :FECHA_HASTA, 0)`, sin los parámetros
      nuevos) sobre un rango ya conocido y confirmar que el resultado no cambia respecto del
      comportamiento previo al fix -- valida que no se rompió compatibilidad con el llamado actual del
      panel.

## 5. Trabajo fuera de alcance de este change (a cargo del desarrollador, en la instancia de Flores)

- [x] 5.1 Actualizar el `CONSULTA_SQL` de la fila de `DATASET_PANELES` correspondiente al panel
      "Extintos" para pasar los nuevos parámetros `FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO` al
      procedure -- **corrección de alcance:** el panel usa el mecanismo genérico
      `PARAMETROS_PANELES` (no un `CONSULTA_SQL` por panel), sí ejecutable/aplicado desde este repo
      vía `db-scripts/cubos_paneles/pendientes/agregar-parametros-fecha-servicio-cubo-extintos.sql`
      (ver `design.md`, no anticipado originalmente).
- [x] 5.2 Agregar los inputs de fecha de servicio a la UI del panel "Extintos" -- **corrección de
      alcance:** la UI de `abm/cubos_paneles` (`JK3-ADA/Forms/100841153-cubos_paneles/`) renderiza
      los inputs dinámicamente a partir de `PARAMETROS_PANELES` (`crearControles()` en
      `FORM_SCRIPTS.js`); no requiere ningún control nuevo, solo la fila insertada en 5.1.

## 6. Fix de bug preexistente descubierto al probar (2026-09-01)

- [x] 6.1 Bug en `JK3-ADA/Forms/100841153-cubos_paneles/eventos/100841153-FORM_SCRIPTS.js`,
      función `consultarCuboPanel()`, rama `TIPO_DATO == "Fecha"/"FecLetra"`: un campo de fecha
      vacío se reformateaba con `moment(...).format(...)` antes de chequear si estaba vacío,
      mandando el literal `"Invalid date"` en vez de `undefined` al webservice. Ver hallazgo
      completo en `design.md` -- Post-implementation finding. Corregido moviendo el chequeo de
      vacío antes del `moment(...)`; no requirió ningún cambio en `CUBO_INHUMADOS_SEV_SEP` (la
      lógica OR/NULL-tolerant ya cubre el fallback simétrico pedido).
- [x] 6.2 Compilado y previsualizado el formulario 100841153 (`compilar_y_previsualizar` ->
      `exitoso: true`).
- [x] 6.3 Segundo hallazgo probando en Flores (mismo día): con 6.1 aplicado, `FECHA_DESDE`/
      `FECHA_HASTA` vacíos seguían rompiendo (`String '' was not recognized as a valid DateTime`) --
      `WebserviceJKMT.PanelServicio` envía los parámetros como `application/x-www-form-urlencoded`
      (`jQuery.param()`, no JSON), que serializa una propiedad en `undefined` igual que `null`: como
      cadena vacía, no como ausente. Fix: `delete parametros[NOMBRE]` en vez de `parametros[NOMBRE]
      = undefined` en la misma rama `Fecha`/`FecLetra`, para que la clave nunca viaje en el POST.
      Ver `design.md` -- Segundo hallazgo. Recompilado y previsualizado (`exitoso: true`).
- [ ] 6.4 **Superado por 6.5-6.9 (2026-09-01):** el desarrollador pidió reemplazar el enfoque de
      6.3 (`delete parametros[NOMBRE]`) por un valor centinela `'0001-01-01'` -- ver `design.md`,
      Tercer hallazgo. No se ejecuta esta verificación tal como estaba planteada.
- [x] 6.5 Escribir el script `CREATE OR ALTER PROCEDURE CUBO_INHUMADOS_SEV_SEP` en
      `db-scripts/cubos_paneles/pendientes/`, agregando al inicio del cuerpo la normalización de
      `'0001-01-01'` a `NULL` en los cuatro parámetros de fecha (`FECHA_DESDE`, `FECHA_HASTA`,
      `FECHA_DESDE_SERVICIO`, `FECHA_HASTA_SERVICIO`), sin modificar el resto del procedure ya
      aplicado -- ver `specs/cubos_paneles/filtro-fecha-servicio-panel-extintos/spec.md`,
      Requirement "Normalización de fecha centinela".
- [ ] 6.6 El desarrollador revisa y confirma explícitamente el script de 6.5 antes de aplicarlo, y
      lo aplica manualmente contra la BD de la instancia de Empresa Flores; mover a
      `db-scripts/cubos_paneles/aplicados/` con prefijo de fecha una vez confirmado.
- [x] 6.7 Modificar `consultarCuboPanel()` en
      `JK3-ADA/Forms/100841153-cubos_paneles/eventos/100841153-FORM_SCRIPTS.js`: en la rama
      `TIPO_DATO == "Fecha"/"FecLetra"`, reemplazar `delete parametros[controles[i].NOMBRE]` por
      `parametros[controles[i].NOMBRE] = '0001-01-01'` cuando el campo está vacío.
- [x] 6.8 Compilar y previsualizar el formulario 100841153 (`compilar_y_previsualizar` ->
      `exitoso: true`).
- [ ] 6.9 Verificación manual (desarrollador) en el entorno de testing de Flores: correr el panel
      "Extintos" con `FECHA_DESDE`/`FECHA_HASTA` vacíos y `FECHA_DESDE_SERVICIO`/
      `FECHA_HASTA_SERVICIO` informados (y viceversa), confirmar que ya no aparece el error de
      `DateTime` y que el resultado respeta los filtros efectivamente informados.

## 6. Testing automatizado (Playwright)

- [x] 6.1 No aplica: este change no modifica ningún formulario, control o flujo de UI montado en la
      instancia `DESARROLLO` de este repo -- el procedure modificado vive en la BD de la instancia de
      Empresa Flores, no accesible desde `playwright/local/`. La verificación queda cubierta por las
      tareas manuales de la sección 4.
