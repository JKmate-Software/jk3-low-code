**Tarea JKmate:** #6877 -- Retiros Funeraria: mostrar solo retiros donde el empleado activo es ACOMPAÑANTE

## Why

`abm/retirosFuneraria` hoy lista todos los retiros de extinto del día en los que el empleado logueado
figura en `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Retiro Extinto'`, sin importar la función
que cumple. El formulario es para el acompañante: un empleado asignado solo como conductor no tiene
que ver esos retiros.

## What Changes

- `PROC_GET_RETIROS_EMPLEADO`: el `EXISTS` que vincula el retiro con `P_COD_EMPLEADO` pasa a exigir
  que la función de ese empleado en el servicio sea de tipo ACOMPAÑANTE:
  `JOIN FUNCIONES_OPERACIONES_SERV_SEP FOP ON FOP.COD_FUNCION_OPERACION_SERV_SEP = SSO.COD_FUNCION_OPERACION_SERV_SEP`
  y `FOP.TIPO_FUNCION = 'ACOMPAÑANTE'`.
- `TIPO_FUNCION` (dominio `T_TIPO_FUNCION`) es un literal acotado por `DOMINIOS` con
  `DOMINIO = 'TIPO_FUNCION'` (valores: CONDUCTOR, ACOMPAÑANTE, SOLDADOR, CONDUCTOR PORTA CORONA,
  CONDUCTOR MINIBUS). El filtro es por igualdad exacta con ese literal, no por `DESCRIPCION` ni
  `LIKE`. Hoy para `OPERACION = 'Retiro Extinto'` existen `COD_FUNCION_OPERACION_SERV_SEP` 2
  (CONDUCCIÓN / CONDUCTOR) y 3 (ACOMPAÑANTE / ACOMPAÑANTE).
- Sin cambios en la firma del SP (mismo parámetro, mismas columnas), ni en el formulario, el
  webservice o la columna "Chofer / Acompañante" (sigue listando a todos los operadores del retiro).
- No se agrega un parámetro opcional: `JKMT_DONDE_SE_USA` muestra que el SP solo lo usa este
  formulario.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `retiros_funeraria/retiros-asignados-empleado`: la carga automática se restringe a los retiros
  donde el empleado logueado es acompañante.

## Impact

- **Formulario:** `JK3-ADA/Forms/1125813957-retirosFuneraria/` (codProceso 1125813957). Sin cambios
  de controles ni eventos: `FORM_onLoad` sigue llamando al mismo webservice.
- **Tools MCP:** ninguna estructural; no hace falta `compilar_y_previsualizar`.
- **Base de datos:** `CREATE OR ALTER PROCEDURE PROC_GET_RETIROS_EMPLEADO` en
  `db-scripts/retirosFuneraria/pendientes/proc-get-retiros-empleado-solo-acompanante.sql`, con
  respaldo previo en `rollback/`.
- **Dependencias:** ninguna nueva en `dependencias/dependencias.json`.
- **Consumidores (`JKMT_DONDE_SE_USA`):** `abm/retirosFuneraria` (riesgo MEDIO): `FORM_onLoad` usa el
  webservice `PROC_GET_RETIROS_EMPLEADO`, que cambia solo su lógica interna con la misma firma.
- **Diferencia detectada en DESARROLLO (fuera de alcance, a confirmar):** el SP vigente en
  DESARROLLO filtra el día por `S.FECHA_HORA_COMPROM_RETIRO`, pero el último script registrado
  (`aplicados/20261116-proc-get-retiros-empleado-solo-hoy.sql`), `instalacion-cliente.sql` y el spec
  dicen `S.FECHA_HORA_RETIRO`. Alguien lo cambió en la base sin pasar por `db-scripts/`. El script de
  este change parte del estado real de DESARROLLO (`FECHA_HORA_COMPROM_RETIRO`) para no revertir ese
  cambio; el desarrollador tiene que confirmar cuál es el criterio correcto antes de aplicar.
