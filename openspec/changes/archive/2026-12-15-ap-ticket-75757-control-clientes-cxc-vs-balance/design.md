# Design

## Context

Ver proposal.md (Why). `PROC_GEN_CONTROL_INFORMES` carga `SEMI_CONTROL_INFORMES` en tres pasos: inserta `OPERATIVO`
desde `PROC_LIST_CONTROL_ASI_CONTABLE` agrupado por documento **y nombre**, actualiza `SALDOS_3RO` con un `MERGE` por
documento desde `LIST_BALANCE_PRUEBA_3RO_CONTAB`, y otro `MERGE` por documento trae CxC, CxP o pasivos según
`P_ES_CLIENTE`. Como los `MERGE` cruzan solo por documento, cada fila repetida recibe el balance y la CxC completos.

La versión vigente en DESARROLLO es la de `ap-ticket-75629-control-pasivos-contable` (2026-12-10, ya subida como
migración 89), idéntica a `aplicados/20261210-05-proc-control-informes-pasivos.sql`.

## Goals / Non-Goals

**Goals:**
- Que `DIFERENCIA_CUENTAS_POR_COBRAR` sea la diferencia a conciliar, por documento y sin filas ocultas.

**Non-Goals:**
- Modificar datos, el formulario o los SP de detalle y de lectura.
- Agregar una tolerancia para diferencias de centavos o redondeo.

## Decisions

1. **Agrupar al insertar `OPERATIVO`**, por cuenta y `TRIM(CUIT)`, con `MAX(CLIENTE_PROVEEDOR)` como nombre. Los `MERGE`
   siguientes encuentran una fila por documento y no hace falta tocarlos.
   - Alternativa: agrupar al leer, en `PROC_GET_CONTROL_INFORMES`. Se descarta: sumaría el balance repetido y las
     diferencias ya calculadas en la tabla seguirían mal.
   - Alternativa: agrupar solo con `P_ES_CLIENTE = 1`. Se descarta: el defecto es el mismo en los tres controles y
     obligaría a duplicar el `INSERT`.
2. **Agrupar CxC por documento.** Hoy, dos clientes con el mismo documento y distinto nombre darían dos filas de origen
   para el mismo `MERGE` y quedaría solo el último saldo. En la corrida de plenitud-prod no pasó (el total coincide con
   `PROC_CUENTAS_X_COBRAR_PLENITUD`), pero nada lo impide.
   CxP tiene el mismo defecto y se agrupa igual: en DESARROLLO, el CUIT 20234309162 sale en dos filas (OMNI S.A. y NOMBRE
   NOMBRE2 APELLIDO APELLIDO2). Lo que no tiene documento (`NULL`) no cruza con nada y sigue en una fila por nombre, para
   no mezclar terceros distintos.
3. **Comparar contra `SALDOS_3RO` y no contra `OPERATIVO`.** Es el informe contra el que concilia el cliente. Por
   documento los dos coinciden, así que no cambia el resultado donde ya estaba bien, y `DIFERENCIA_SALDOS_3RO` sigue
   avisando si dejan de coincidir.
4. **Sacar la excepción `CUENTAS_POR_COBRAR = 0` solo en clientes.** En proveedores esa regla queda como está: no se relevó.

## Risks / Trade-offs

- [El control de clientes va a mostrar muchas más diferencias: en plenitud-prod, 3.641 documentos por más de 1.000,
  más las de redondeo] -> Es la diferencia real. Se avisa al cliente en el ticket.
- [El control de la 13050501 marca como diferencia facturas contabilizadas en otra cuenta de clientes, como la 13051001]
  -> `PROC_CUENTAS_X_COBRAR_PLENITUD` no filtra por cuenta. Queda fuera de alcance y documentado en proposal.md.
- [La versión de plenitud-prod puede ser distinta de la de DESARROLLO] -> Compararla antes del pase y guardar ahí su
  rollback (tarea 3.2).
- [`ap-ticket-75629-control-pasivos-contable` tiene pendientes las verificaciones 5.3 a 5.5 en Plenitud] -> En pasivos
  los importes por documento no cambian. Solo puede bajar la cantidad de filas.
- [Con `PRJ_PLENITUD`, el SP sigue ejecutando `PRV_AJUSTAR_FECHA_PAGO_CU_PROV`] -> Comportamiento existente, sin cambios.

## Migration Plan

1. Aplicar `pendientes/proc_gen_control_informes_clientes_balance.sql` en DESARROLLO con `jkmate-apply`.
2. El desarrollador lo pasa a plenitud-prod, después de comparar versiones, y verifica.
3. Rollback en DESARROLLO: `rollback/proc_gen_control_informes_clientes_balance-rollback.sql`.
