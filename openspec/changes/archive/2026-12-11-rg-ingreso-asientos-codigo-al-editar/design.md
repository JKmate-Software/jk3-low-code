## Context

Ver proposal.md, sección Why. Estado actual de las piezas, según DESARROLLO (eventos del 2026-12-03, la misma versión que se sincronizó a Producción de Flores):

- `codigo_asiento` (100202370) tiene `CAMPO = CODIGO` y `REQUERIDO = 1`: la plataforma lo llena al cargar el registro (binding) y lo graba en el `UPDATE`.
- `ejercicio` (100202290) y `empresa` (100202289) son SELECTDATASET (`COD_TIPO_CONTROL` 17). Sus eventos `ejercicio_ONSELECTITEM` y `empresa_ONSELECTITEM` llaman a `generarProxCodigo()` sin condiciones. Hasta el 03/12 eran eventos `CHANGE`, que en ese tipo de control no se disparan nunca; por eso el requisito "no se calcula al editar" se cumplía de casualidad.
- `generarProxCodigo()` (`FORM_SCRIPTS`) lee los dos combos y, si ambos tienen valor, escribe en `codigo_asiento` el `PROXIMO` de `getProximoCodigoAsiento`. La llamada es sincrónica (`false` como último argumento).
- `FORM_ONLOADRECORD` solo hace `$("#asiento").val(row.coD_ASIENTO)`. `row.coD_<CAMPO>` es la forma en que la plataforma expone los campos del registro (la usan otros formularios del repo), así que el nombre no es en sí el error.
- Otros formularios distinguen alta de edición con `ABMForm.estado` (`"2"` = alta; ver `1000110360`, `100385028`, `1111111513`).

## Goals / Non-Goals

**Goals:**
- Que ningún camino de edición escriba `codigo_asiento`, sin importar el orden en que la plataforma ejecute el binding, `FORM_ONLOADRECORD` y los `onSelectItem`.
- Que "Nro registro" cumpla el requisito vigente de `ingreso_asientos/nro-registro-alta`.

**Non-Goals:**
- Cambiar la numeración en el alta (sigue igual: recálculo al elegir ejercicio y empresa).
- Bloquear el cambio de ejercicio o empresa en la edición. Hoy está permitido y sigue estándolo; solo deja de recalcular el código.
- Corregir la carrera `MAX + 1` entre dos altas simultáneas (ya fuera de alcance en `ap-ingreso-asientos-proximo-codigo-por-ejercicio`).

## Decisions

### La guarda va dentro de `generarProxCodigo()`, no en cada evento de combo

`generarProxCodigo()` retorna sin hacer nada cuando `ABMForm.estado != "2"`. Así una sola guarda cubre los dos `onSelectItem` y cualquier llamada futura.

*Alternativa descartada:* poner el `if` en `ejercicio_ONSELECTITEM` y `empresa_ONSELECTITEM`. Duplica la regla en dos eventos, y el próximo que llame a la función quedaría sin guarda.

*Alternativa descartada:* detectar la edición por `$("#asiento").val()` no vacío. "Nro registro" es justamente el control que hoy sale vacío en Producción: la guarda dependería del otro bug.

### Restaurar el código guardado solo si la reproducción lo exige

Con la guarda, `generarProxCodigo()` deja de escribir en edición, y el binding de la plataforma deja `CODIGO` en `codigo_asiento`. Si al reproducir en DESARROLLO resulta que algo ya pisó el valor antes de la guarda (por ejemplo, el `$("#empresa").val("")`/`$("#ejercicio").val("")` del cuerpo de `FORM_SCRIPTS` combinado con el orden de carga), `FORM_ONLOADRECORD` guarda `row.codigo` (la forma exacta del nombre se verifica con `console.log(row)`) y lo repone en `codigo_asiento` después de cargar los combos. No se agrega si la guarda sola alcanza: es código defensivo que no aporta nada si el orden ya es el correcto.

### "Nro registro": primero reproducir, después decidir

El evento parece correcto según la convención de la plataforma. Hipótesis a descartar en orden, con `console.log(row)` y `ABMForm.estado` en DESARROLLO:
1. `row` llega vacío o con otro nombre de campo (`coD_ASIENTO` vs. otra capitalización) en esta versión de la plataforma.
2. Algo posterior limpia `#asiento` (por ejemplo, el cuerpo de `FORM_SCRIPTS` o un evento del alta que también corre en la edición).
3. El campo se pinta, pero el navegador de Producción tenía el formulario en caché. En ese caso no hay bug en DESARROLLO y se anota.

La corrección se ajusta a la causa encontrada, dentro de `FORM_ONLOADRECORD` o `FORM_SCRIPTS`.

### Hallazgos de la reproducción (2026-12-04, DESARROLLO, asiento 96653 / CODIGO 124238)

Instrumentado con un buffer temporal en `window`, ya quitado:

1. `FORM_ONLOADRECORD` corre primero, con `ABMForm.estado = "1"` (consulta; `"3"` al pasar a edición, `"2"` en el alta). El binding ya dejó `codigo_asiento = 124238`, y los combos todavía están vacíos.
2. Después corre `empresa_ONSELECTITEM`, con la empresa cargada y el ejercicio vacío: `generarProxCodigo()` entraba por la rama "sin contexto" y **borraba** el código.
3. Por último corre `ejercicio_ONSELECTITEM`, con los dos combos cargados: calculaba **124240** (`MAX + 1` de 35/23).

**Restaurar el código guardado:** no hace falta (task 2.2 no aplica). El binding carga el `CODIGO` antes que los combos, y la guarda al principio de `generarProxCodigo()` corta las dos escrituras: el borrado y el recálculo.

**Nro registro:** se descartó la hipótesis 1. `row` llega como objeto, pero solo con los campos de los controles que tienen `CAMPO` (`fecha`, `descripcion`, `coD_EMPRESA`, `coD_DATO_EJERCICIO`, `codigo`), y no trae `coD_ASIENTO` porque `asiento` no tiene `CAMPO`. Se usa `ABMForm.clave`, la clave del registro abierto, que la plataforma también usa en `cABMForm.js`.

## Risks / Trade-offs

- [`ABMForm.estado` puede tener otro valor en un flujo que no sea alta ni edición (por ejemplo, la consulta con `estado=1` de la URL de Producción)] → la guarda es "solo calcular en `"2"`": cualquier otro estado queda protegido por defecto. En la prueba se verifica que el alta sigue mostrando `"2"`.
- [Al editar, el usuario cambia el ejercicio a uno donde el `CODIGO` ya existe] → `UK_ASIENTOS (CODIGO, COD_DATO_EJERCICIO, COD_EMPRESA)` rechaza el `UPDATE` con un error visible. Hoy pasa lo mismo; no empeora.
- [Que alguien haya grabado una edición en Flores entre el 03/12 y el aviso] → ya verificado en Producción el 2026-12-04: sin asientos renumerados ni códigos duplicados.

## Migration Plan

1. Tomar `1002011628` en el VCS, corregir y probar en DESARROLLO.
2. Enviar el formulario (libera) y sincronizarlo a Producción de Flores, igual que en el #75470.
3. Verificar en Producción con un asiento existente (abrir sin grabar) y avisar en el #75589 que puede volver a editar asientos.

Rollback: volver a la versión anterior del formulario desde el VCS. No hay objetos de BD que revertir.
