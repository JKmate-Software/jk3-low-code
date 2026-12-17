## Context

Ver proposal.md (Why). En `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js`:

- `obtenerLargosNroComprobante()` (~286) devuelve `{ empresa, punto, valor }`. Para modalidades que no
  son de comprobante de proveedor (`ORDENCOMPRA`, `NOTAPEDIDO`, sin modalidad) sale temprano con 1-4-8;
  para FC/NC/ND recorre Honduras → Santa Rosa → Plenitud → Paraguay → Ecuador → resto.
- `completarCerosNroComprobante(idCaja, campoLargo)` (~313) registra el blur y completa solo si
  `/^\d+$/` y `largo <= destino`.
- El blur viejo de `PRJ_PLENITUD` quedó comentado (~245-264): completaba en cualquier modalidad, con o
  sin letras, y truncaba con `slice`.

## Goals / Non-Goals

**Goals:**
- Que la decisión "acepta letras" salga del mismo lugar que decide los largos, así no se cruza con el
  orden de prioridad de ramas.

**Non-Goals:**
- Volver a truncar valores largos.
- Tocar `armarNroComprobanteHonduras`, la validación de Paraguay, el padding de Santa Rosa al grabar o
  los `maxlength` de `FORM_ONLOAD.js`.

## Decisions

1. **Bandera en el objeto de largos.** `obtenerLargosNroComprobante()` agrega `admiteLetras`:
   - en la salida temprana (orden de compra, nota de pedido, sin modalidad):
     `existePrecompilador("PRJ_PLENITUD")`;
   - en la rama `PRJ_PLENITUD` de FC/NC/ND: `true`;
   - en las demás ramas: `false`.
   Así, si una base tuviera Honduras o Santa Rosa además de Plenitud, gana la rama prioritaria (sin
   letras), coherente con la tabla de largos.
   Alternativa descartada: preguntar `existePrecompilador("PRJ_PLENITUD")` directo en el blur; ignora la
   prioridad de ramas y duplica la regla.
2. **Condición del blur.** `completarCerosNroComprobante` completa si `valor.length > 0`,
   `valor.length <= largo` y (`largos.admiteLetras` o `/^\d+$/`). La línea de condición anterior se
   comenta con fecha (convención de no borrar código), sin firma.
3. **Todas las modalidades en Plenitud.** Se restaura el alcance del blur viejo, que no miraba la
   modalidad; según la desarrolladora, el cliente probó también desde "ordenes de compra". En la caja de
   la letra (largo 1) no tiene efecto visible: `P`/`A` ya tienen el largo destino.

## Risks / Trade-offs

- [El `FORM_SCRIPTS.js` de DESARROLLO lleva el change abierto `amo-ticket-75203` (CAI Honduras)] → el
  envío a la central publica también ese código. Mitigación: tasks 5.1 revisa el estado de ese change
  antes de enviar.
- [Facturas cargadas sin ceros en producción desde el despliegue] → no se corrigen con este change. La
  base de producción de Plenitud no abrió por SQL (`I/O error`, ni por `firebird-clientes` ni por
  SQLHammer en el servidor); la revisión queda como task post-despliegue, desde la web o cuando haya
  acceso.
- [DESARROLLO no tiene `PRJ_PLENITUD`] → la prueba fuerza el precompilador desde la consola (como en el
  change del 02/12) y se confirma en plenitud-test/producción después de sincronizar.

## Migration Plan

Publicación normal: enviar el formulario a la central (`jkmate-form-checkout`) y que Plenitud sincronice.
Rollback: volver a la versión anterior del evento SCRIPTS (la condición vieja queda comentada en el
mismo archivo).
