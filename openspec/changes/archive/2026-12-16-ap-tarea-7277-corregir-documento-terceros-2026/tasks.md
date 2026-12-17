# Tasks

Todo se hace en plenitud-prod (`firebird-clientes`, `base: "plenitud-prod"`), por la excepción vigente hasta el 31/12/2026.
Scripts en `db-scripts/PLENITUD_TERCEROS_DOC_T7277/otras-bases/`. Cada script que escribe se muestra completo y requiere el ok
del desarrollador.

## 1. Plan y estado previo

- [x] 1.1 Confirmar con el desarrollador las exclusiones de proposal.md. Verificación: cada caso queda como "afuera" o
  "incluir". Confirmado el 16/12/2026: todos quedan afuera.
- [x] 1.2 Crear las tablas de trabajo con `plenitud-prod-01-estructura.sql` y marcarlas como creadas en
  `docs/explorations/75757-objetos-temporales-plenitud-prod.md`. Verificación: las dos tablas existen y están vacías.
- [x] 1.3 Cargar el plan con `plenitud-prod-02-cargar-plan.sql`. Este paso guarda el estado previo: no hay respaldo aparte.
  Verificación: controles C1 a C4 de `plenitud-prod-04-controles.sql` (280, 281 y 91 líneas), o la variación queda explicada.
- [x] 1.4 Guardar en el scratchpad el resultado de C5 y correr `PROC_GEN_CONTROL_INFORMES` para la 13050501 (ejercicio 20,
  01/01/2026 al 16/12/2026, `P_ES_CLIENTE` 1). Verificación: C5 anotado y filas en `SEMI_CONTROL_INFORMES` para esa corrida.

## 2. Corrección

- [x] 2.1 Mostrar al desarrollador el resumen del plan y una muestra de líneas con el valor anterior y el nuevo. Verificación:
  X-0010-00199304, X-0010-00242120, X-0010-00329727 y C-0094-00006180 quedan con el documento de su factura.
- [x] 2.2 Aplicar `plenitud-prod-03-aplicar.sql`. Rollback: `plenitud-prod-05-rollback.sql`. Verificación: devuelve 561 líneas
  de asiento y 91 de movimiento.
- [x] 2.3 Revertir con `plenitud-prod-06-revertir-recibos-compartidos.sql` los 3 recibos que pagan facturas de documentos
  distintos (agregada al comparar el control). Verificación: devuelve 3 líneas de asiento y 6 de movimiento; las 652 líneas del
  plan tienen el valor que corresponde a su estado y el saldo de la 13050501 no cambia.

## 3. Verificación

- [x] 3.1 Correr C5 a C8. Verificación: C5 igual que en 1.4 (salvo comprobantes cargados en el medio, explicados), C6 y C7 en 0,
  y en C8 solo las 5 facturas excluidas.
- [x] 3.2 Repetir el control de informes de 1.4 y comparar por documento. Verificación: se informa cuántos documentos pasan a
  conciliar y cuántos dejan de hacerlo; los que dejan de conciliar están entre los de la task 3.3. Resultado: 183 pasan a conciliar y 24
  dejan de hacerlo; 8 no son de la task 3.3 y están explicados en `docs/explorations/7277-terceros-documento-distinto.md`.
- [x] 3.3 Listar en el scratchpad los clientes corregidos cuyo documento en Cuentas por Cobrar sigue distinto al de la factura,
  con su saldo. Verificación: son los 13 clientes de design.md, o la variación queda explicada.
- [x] 3.4 Agregar el resultado a `docs/explorations/7277-terceros-documento-distinto.md`: totales aplicados, exclusiones y
  efecto en la conciliación. Verificación: los totales coinciden con 2.2 y no hay nombres ni documentos nuevos de personas.
- [x] 3.5 Verificación manual: el desarrollador abre en JK3 el asiento de una factura y el de un recibo corregidos, y el Balance
  por tercero de uno de esos documentos, y confirma que muestran el documento de la factura. (Testing automatizado con
  Playwright no aplica: no se toca ningún formulario.)

## Workflow follow-up

- Con la contadora: qué hacer con las facturas excluidas por documento inválido y con los 13 clientes de la task 3.3.
- Evaluar otro change para que el asiento tome el documento de la factura al contabilizar.
- Borrar las tablas `TMP_75757_DOC_*` y la excepción al cerrar la conciliación.
