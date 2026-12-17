# Tasks

Todo se hace en plenitud-prod (`firebird-clientes`, `base: "plenitud-prod"`), por la excepción vigente hasta el 31/12/2026.
Scripts en `db-scripts/PLENITUD_CONCILIACION_CXC_T7306/otras-bases/`. Los que escriben se muestran completos y requieren el ok del
desarrollador. Corte del control: 15/12/2026.

## 1. Estado previo

- [ ] 1.1 Con ok, correr la sentencia 1 de `plenitud-prod-08-corrida-control.sql` y anotar la transacción base. Verificación:
  `RESULTADO` 1 y `FECHA_HASTA` 15/12/2026.
- [ ] 1.2 Correr `plenitud-prod-01-controles.sql` y guardar el resultado en `workspace/Plenitud/T-75757/` (no versionado: tiene datos
  personales). C1 y C3 los corre el desarrollador si el filtro los rechaza. Verificación: C1 devuelve 26 filas sin tercero, C2 8
  recibos en 13563 y 4057, C4 incluye los 32 clientes y C5 da 0.

## 2. Grupo A: ajustes sin tercero

- [ ] 2.1 Con ok, aplicar `plenitud-prod-02-ajustes-asignar-tercero.sql`. Rollback: `plenitud-prod-03-rollback-ajustes.sql`.
  Verificación: devuelve 26 líneas por 30.184.340, C1 muestra el tercero en las 26 y C6 no cambia.

## 3. Grupo C: CUIT vacío

- [ ] 3.1 Con ok, aplicar `plenitud-prod-06-cuit-vacio.sql`. Rollback: `plenitud-prod-07-rollback-cuit.sql`. Verificación: devuelve
  32, y C4 ya no incluye ninguno de los 32.

## 4. Grupo B: recibos a banco

- [ ] 4.1 Pasar a contabilidad la lista de los 8 recibos (número, fecha, banco e importe) y registrar su respuesta. Verificación: cada
  recibo tiene confirmado el ingreso en el extracto, y que no está registrado con otro asiento. Los no confirmados se sacan de los
  scripts 04 y 05.
- [ ] 4.2 Revisar C3. Verificación: ningún débito listado es el mismo ingreso.
- [ ] 4.3 Con ok, aplicar `plenitud-prod-04-recibos-a-banco.sql`. Rollback: `plenitud-prod-05-rollback-recibos.sql`. Verificación:
  devuelve 8 y 8 por 18.269.744, y en C6 el debe de la 4057 baja lo mismo que suben los bancos.

## 5. Verificación y cierre

- [ ] 5.1 Con ok, repetir la corrida y comparar con la base (sentencias 1 a 3 del script 08). Verificación: solo cambian los
  documentos corregidos o con movimientos cargados entre las dos corridas, y la baja sin signo ronda 63.187.201 (44.917.457 si el
  grupo B sigue pendiente).
- [ ] 5.2 Verificación manual: el desarrollador abre en JK3 el control de informes contables con corte 15/12/2026 y confirma que
  890114655 y 800180330 concilian. Si se aplicó el grupo B, abre R-1012-00025570 y confirma la cuenta de banco. (Testing automatizado
  con Playwright no aplica: no se toca ningún formulario.)
- [ ] 5.3 Completar `docs/explorations/75757-tanda-1-mayores-diferencias.md` con el resultado, agregar las dos transacciones a
  `docs/explorations/75757-objetos-temporales-plenitud-prod.md` y comentar el avance en la tarea 7306 con las 10 diferencias
  siguientes (sentencia 4). Verificación: los totales coinciden con 5.1.

## Workflow follow-up

- Con contabilidad: casos 1, 6 y 9, los 5 recibos dudosos y las retenciones de 2024.
- Tareas aparte: altas de clientes que graban el CUIT vacío, comprobantes con `TOTAL = 0` y recibos que permiten elegir la 13050501
  como cuenta de ingreso.
