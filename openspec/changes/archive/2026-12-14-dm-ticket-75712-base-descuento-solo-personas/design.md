## Context

Motivo y alcance: ver `proposal.md`. Hay tres cálculos del descuento porcentual de una solicitud, y
los tres usan el total como base:

```
TOTAL_IMPORTE_CONFIG = integrantes (personas + mascotas) + adic. individuales + adic. grupales
 ├─ PROC_GENERAR_GASTO_DESCUENTO_CP(IMPORTE_CUOTA)          → lo que se cobra (cuotas)
 ├─ ActualizarRegistroSolicitud (FORM_SCRIPTS de 111161007)  → NUEVO_IMPORTE × % (pantalla)
 └─ PROC_GET_ANAL_ACT_IMP_VAR (SUM de TEMP_VARIABLES_SERV_SOC) → análisis de actualización masiva
```

- **El SP de cuotas no sabe qué compone su importe:** `PROC_GENERAR_GASTO_DESCUENTO_CP` recibe
  `IMPORTE_CUOTA` ya armado. Ese valor puede ser el total actual (`ACTUALIZAR_PRECIOS_SERV_SOC`), el
  monto de una cuota vieja o el total por `COEFICIENTE` (Colombia).
- **Las filas de `TEMP_VARIABLES_SERV_SOC` se distinguen por dos campos:**
  - `COD_CLIENTE` nulo: adicional grupal.
  - `COD_CLIENTE` con valor y `ORDEN` con valor: adicional individual.
  - `COD_CLIENTE` con valor y `ORDEN` nulo: integrante. Es el mismo criterio que usa
    `ACT_CONFIG_DESDE_TEMP_JK3`.
- **El criterio de mascota ya existe** en `PROC_ANAL_CERT_PLENITUD`: plan con `'mascot'` o
  `'plenipet'` (change `2026-09-15-dm-plan-mascotas-incluir-plenipet`).
- **Datos para probar:** DESARROLLO tiene `PRJ_PLENITUD`, pero ningún plan de mascota. La prueba
  funcional se hace en `plenitud-test`, que quedó con los mismos SPs que producción el 2026-12-11.

## Goals / Non-Goals

**Goals:**
- Un solo criterio de "persona" para las cuotas y la pantalla.
- Que el análisis use el mismo criterio sobre los datos de la sesión.

**Non-Goals:**
- Cambiar firmas de los SPs existentes.
- Mostrar en pantalla el desglose personas, adicionales y mascotas.
- Recalcular cuotas existentes.
- Llevar el contrato `RESULTADO`/`MENSAJE_ERROR` a `PROC_GENERAR_GASTO_DESCUENTO_CP`.

## Decisions

1. **Base proporcional (factor) en vez de recalcular la base.** La base es
   `IMPORTE_CUOTA × BASE_PERSONAS / TOTAL`. Así respeta el monto real que recibe el SP: una cuota
   vieja, el coeficiente o el redondeo del importe. La alternativa de usar directamente la suma de
   personas ignoraría ese monto y daría descuentos incoherentes en cuotas con otro precio. La
   proporción sale de la composición actual de la solicitud (ver Risks).

2. **SP privado + SP público.**
   - `PRV_GET_BASE_DESC_PERSONAS(P_COD_CONFIGURACION)`, selectable, devuelve `BASE_PERSONAS`,
     `TOTAL_CONFIG` y `FACTOR_BASE`.
     - Evalúa `PRJ_PLENITUD` adentro: sin él, o con `TOTAL_CONFIG` ≤ 0, devuelve `FACTOR_BASE = 1`.
     - El criterio de mascota y la regla de Plenitud quedan en un solo lugar.
     - Lo usan `PROC_GENERAR_GASTO_DESCUENTO_CP` y el público.
   - `PROC_GET_BASE_DESC_PERSONAS(P_COD_CONFIGURACION)` agrega `RESULTADO`/`MENSAJE_ERROR` y es el
     que invoca el webservice homónimo (convención `firebird-conventions`: contrato solo en lo que
     llama la app).
   - Sin `WHEN ANY` (convención de la casa).
   - Tipos: montos `DECIMAL(18,3)` y factor `DOUBLE PRECISION`.

   Alternativas descartadas:
   - Agregar el factor como salida de `JKMT_EVAL_CONFIG`: toca un SP central que no es parte del
     pedido.
   - Calcularlo en JS desde `GRILLAINTEGRANTES`: duplica el criterio y depende de lo que muestre la
     grilla.

3. **Excepción del 100 %, en cada cálculo.** La condición es `DESCUENTO <> 100` en la rama
   porcentual. El 100 % es un caso de negocio aparte (p. ej. "PROT. LAB.", protección laboral) y
   sigue cubriendo el total, como confirmó el desarrollador. En JS se compara
   `parseFloat(montoDesc) !== 100`, porque la grilla puede traer el valor como texto desde los
   inputs.

4. **Dónde va el factor en `PROC_GENERAR_GASTO_DESCUENTO_CP`.**
   - Se calcula una vez, antes del loop de descuentos fijos, con
     `SELECT FACTOR_BASE FROM PRV_GET_BASE_DESC_PERSONAS(:COD_CONFIGURACION)`.
   - Solo se aplica en la rama porcentual de `DESCUENTOS_FIJOS_CUOTAS_PERIOD`, antes del redondeo
     existente: `IMPORTE = :IMPORTE_CUOTA * :FACTOR_BASE * :DESCUENTO / 100`.
   - Zona, `DESC. CONT_SS`, gastos e importe fijo no cambian.

5. **Pantalla.**
   - En `ActualizarRegistroSolicitud`, después de `JKMT_EVAL_CONFIG` (que ya recalculó importes con
     `P_ACTUALIZAR_PRECIOS`), se llama una vez a `PROC_GET_BASE_DESC_PERSONAS` con
     `COD_CONFIGURACION`.
   - El factor se lee de la respuesta. Si viene vacía o con `RESULTADO` distinto de 1, se usa 1 y se
     muestra `BSAlert` con el mensaje.
   - En el loop, la rama `Porcentaje` multiplica por el factor salvo cuando el descuento es 100.
   - El filtro de vigencia (75697) y el redondeo no se tocan.
   - No hace falta `existePrecompilador`: el SP ya devuelve 1 fuera de Plenitud.
   - Se usa `CallWebService`, igual que el resto de la función, por consistencia con el código
     existente.

6. **Análisis.**
   - En `PROC_GET_ANAL_ACT_IMP_VAR`, dentro del loop por configuración y solo con Plenitud y
     descuento porcentual distinto de 100, un `SELECT` sobre `TEMP_VARIABLES_SERV_SOC` (misma
     sesión) suma `IMPORTE` e `IMPORTE_NUEVO` de las filas de persona cuyo plan no es mascota.
     Usa `LEFT JOIN PLAN_SERVICIOS_SOCIALES` dos veces: con el plan actual y con
     `COALESCE(COD_PLAN_NUEVO, COD_PLAN_SERVICIO)`.
   - Se usan esas sumas directamente, sin factor, porque el análisis trabaja con todas las filas de
     la sesión: es equivalente a la proporción y no depende de valores aún no grabados.
   - `ES_PLENITUD` se lee una vez al inicio.
   - Con descuento `Importe`, 100 o sin Plenitud, el código queda igual.

7. **Criterio de mascota escrito dos veces.** En `PRV_GET_BASE_DESC_PERSONAS` (sobre
   `CONFIG_CUOTA_PER_CLIENTES`) y en `PROC_GET_ANAL_ACT_IMP_VAR` (sobre TEMP). Un helper por fila no
   sirve en un `SUM` set-based. Los dos llevan un comentario que remite a `PROC_ANAL_CERT_PLENITUD`.

## Risks / Trade-offs

- **[La proporción usa la composición actual de la solicitud.]** Si una cuota vieja se regenera
  después de un cambio de integrantes, la base sale de los integrantes actuales. → Es el mismo
  supuesto que ya hace `ACTUALIZAR_PRECIOS_SERV_SOC` con el importe. Las cuotas emitidas, facturadas
  o en débito no se regeneran.
- **[Más cobro para 732 solicitudes de Plenitud.]** Al regenerarse, unos 2,39 millones menos de
  descuento por período. → Es lo pedido. El mensaje al cliente lo anticipa, y no hay recálculo
  masivo: se aplica a medida que se actualizan precios.
- **[Una solicitud con base 0 (471894) pierde su descuento del 18 %.]** El integrante tiene importe
  0 en un plan cotizado por edad, posible dato a revisar del cliente. → Es coherente con el pedido y
  se avisa al cliente.
- **[Una llamada más al webservice en "Actualizar".]** → Es una consulta liviana por configuración.
- **[Los cambios de estos dos tickets se pueden pisar entre sí en `FORM_SCRIPTS` y en las specs.]**
  - En el evento: se edita la versión vigente, que ya trae el 75697, y se relee en frío.
  - En las specs: el requirement de `descuentos-vigentes-fecha-actualizacion` (75697) dice que cada
    fila `Porcentaje` suma `NUEVO_IMPORTE * DESCUENTO / 100`. Este change lo precisa bajo Plenitud
    con el factor. Hay que archivar primero el 75697 y que este change modifique ese requirement si
    ya está en `openspec/specs/` (task 6.1).
- **[`FLOAT` en `PROC_GENERAR_GASTO_DESCUENTO_CP`.]** Las variables existentes son `FLOAT`. → El
  factor se declara `DOUBLE PRECISION` y el resultado se redondea como hoy. La diferencia de
  precisión es despreciable frente al redondeo a centena.

## Migration Plan

1. **Rollbacks:** se extraen de DESARROLLO `PROC_GENERAR_GASTO_DESCUENTO_CP` y
   `PROC_GET_ANAL_ACT_IMP_VAR`.
2. **DESARROLLO, con `jkmate-apply` y ok del desarrollador:**
   - `PRV_GET_BASE_DESC_PERSONAS`
   - `PROC_GET_BASE_DESC_PERSONAS`
   - `PROC_GENERAR_GASTO_DESCUENTO_CP`
   - `PROC_GET_ANAL_ACT_IMP_VAR`
3. **Webservice:** `crear_webservice_desde_procedure` de `PROC_GET_BASE_DESC_PERSONAS`, linkeado a
   111161007.
4. **Formulario:** tomar 111161007, editar `FORM_SCRIPTS`, compilar.
5. **Plenitud (`plenitud-test` y después producción), en este orden:**
   - los 4 SPs;
   - el webservice, linkeado;
   - el formulario 111161007, junto con lo del 75697 si todavía no subió.

**Rollback:**
- Recompilar los dos SPs desde `rollback/`.
- Volver `FORM_SCRIPTS` a su versión anterior.
- Los SPs nuevos pueden quedar: no los usa nadie más.
- `DROP PROCEDURE PROC_GET_BASE_DESC_PERSONAS` y después `PRV_GET_BASE_DESC_PERSONAS`, solo después
  de quitar el webservice.
