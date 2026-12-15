# Validación de ticket #74937 — Ajuste a formulario en la búsqueda

**Veredicto:** Pedido bien planteado (actualizado 2026-10-21 con la respuesta del cliente; antes:
Confirmar necesidad). Alternativa confirmada: la 3, con buscador de un solo campo.

Cliente: PROTECCION PLENITUD INC · Contacto: Carolina Rincón / Diego Quintana · Prioridad BAJA ·
Agendado 2026-10-21 15:00 · Nota interna: "Ver diseño con Andres".

## Pedido literal
> Habilitar la opción de "consulta por cuenta contable" permitiendo digitar el número de la cuenta,
> cuando se digita un egreso por módulo compras/formulario pago a proveedores, en el crédito. En el
> momento solo está habilitada consultar por cuenta (nombre) o tipo de cuenta, así mismo permitir
> visualizar cuando se consulta por cuenta (es decir por nombre) una columna que traiga el número de
> la cuenta en el resultado de la consulta permitiendo validar que se esté llevando correctamente.
> Ver archivo adjunto

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | (1) Buscar la cuenta del crédito tipeando su número de cuenta contable. (2) Mostrar una columna con el número de cuenta en el resultado de la búsqueda por nombre. |
| **Solución implícita** | Sí: una opción de filtro nueva y una columna nueva en la búsqueda. Ambas son agregados, no quitan controles. |
| **Objetivo / necesidad** | "Validar que se esté llevando correctamente": asegurarse, al cargar el pago, de que el crédito va a la cuenta contable correcta (buscar como ellos la conocen, por código). |
| **Contexto y motivo** | Carga de egresos en Pago a Proveedores (Compras). Hoy distinguen cuentas solo por nombre/tipo; con nombres parecidos (varios bancos/cajas) es fácil elegir mal. Frecuencia: uso diario del formulario. |
| **Reglas o restricciones citadas** | Ninguna. |
| **Apertura** | No deja la puerta abierta explícitamente. Hay un adjunto citado que no llegó al ticket (`ADJUNTOS: 0`). |

## Señales de alerta
- **Pide un dato o campo** (número de cuenta): dice para qué (validar la imputación), pero no cuál
  número. En el crédito de un pago se elige una cuenta de fondos (caja/banco), que tiene asociada una
  cuenta contable. "Número de cuenta" puede ser el código contable (plan de cuentas) o el número de la
  cuenta bancaria. Hay que confirmarlo antes de diseñar.
- **Supone una relación 1 a 1 que puede ser 1 a N**: si la cuenta contable asociada a la cuenta de
  fondos depende de empresa/ejercicio, o varias cuentas de fondos comparten una contable, buscar por
  código puede devolver más de una fila. A verificar en datos de Plenitud.
- **Cambia el comportamiento para todos** los clientes que comparten el formulario: impacto bajo
  (agrega filtro y columna), pero el filtro nuevo debe convivir con los actuales.

## Verificación en el sistema
- Formulario JK3 candidato en DESARROLLO: **1111210176 "Pago a Proveedores"** (`abm/pagoaproveedores`,
  módulo Compras). No está montado en `JK3-ADA/Forms/` ni hay copia de Plenitud en `databases/`.
- No tiene browsers linkeados; en sus eventos las búsquedas de "cuenta" que aparecen son de cuentas de
  fondo (`PROC_GET_CUENTA_FONDO_DIF`, retenciones IIBB/Ganancias/IVA). **No se ubicó** el control de
  búsqueda "por cuenta / por tipo de cuenta" que describe el cliente.
- **Sin verificar**: qué pantalla exacta usan (puede ser una variante de Plenitud u otro formulario de
  egresos), qué control es el buscador del crédito, si la cuenta de fondos ya expone su código contable
  y si la relación con la cuenta contable es 1 a 1. `firebird-plenitud` no está conectado en esta
  sesión. Se paró la búsqueda según la regla de exploración acotada.

### Captura del cliente (`workspace/T-74937.png`, 2026-10-21)
- Pantalla: Módulo Compras > Formulario Pago a Proveedores (web de Plenitud,
  `jakemate.plenitud.com.co:90`). Al cargar el crédito abre un modal **"Movimiento de fondos"** y,
  dentro, el **"Buscador de registros"** genérico (Campo / Condición "Contiene" / Valor / Buscar,
  grilla con checkbox, "Seleccionar registro", "Volver").
- El combo **Campo** ofrece solo **Cuenta** y **Tipo Cuenta**: son las columnas que devuelve el browser
  de cuentas de fondo. Grilla: nombre de la cuenta + Tipo Cuenta (Cajas, Otras, Bancos).
- **Hallazgo:** el número bancario ya viene **dentro del nombre** de la cuenta de fondos ("BANCO AV
  VILLAS 520035817", "BANCO DAVIVIENDA 0560037869999542"). Hoy ya se puede buscar por número bancario
  con Cuenta + "Contiene", aunque solo si quien cargó la cuenta lo puso en el nombre (las cajas no lo
  tienen). Lo que **no existe hoy** en el buscador es el código de la cuenta contable.
- El modal "Movimiento de fondos" probablemente es otro proceso embebido. Revisados 1002011621
  "Movimientos de Fondos" y 1126613965 "Movimientos de Fondos V2" en DESARROLLO: ninguno tiene browsers
  linkeados. **Sin identificar** todavía el browser exacto: buscarlo en la exploración.

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|---|
| 1 | **Lo pedido tal cual**: filtro por número de cuenta + columna "número de cuenta" en el resultado | Buscar por código y verlo al elegir | Bajo. Si "número" se interpreta mal (bancario vs contable), no sirve para validar | Todos los clientes del formulario (aditivo) |
| 2 | **Sin desarrollo**: revisar el asiento contable generado por el pago (o el plan de cuentas / ficha de la cuenta de fondos) para confirmar la cuenta | Valida después de grabar | Detecta el error tarde; obliga a anular y rehacer | Solo usuarios de Plenitud |
| 3 | **✅ Confirmada por el cliente (2026-10-21)** — **Recomendada, orientada a la necesidad**: en el buscador del crédito, mostrar código y nombre de la **cuenta contable asociada** a cada cuenta de fondos (y el número bancario si aplica), y permitir buscar por cualquiera de esos campos en el mismo cuadro | Elegir la cuenta correcta antes de grabar, como la conocen contablemente | Bajo; requiere confirmar la relación cuenta de fondos → contable (1 a 1 o no) | Todos los clientes (aditivo, mejora general) |

La 3 es la 1 bien definida: la diferencia es fijar qué número se muestra y buscar en un único campo en
vez de sumar otra "opción de consulta".

**Diseño sugerido con la respuesta del cliente** (a validar en la exploración y con Andrés): no tocar el
"Buscador de registros" genérico, porque lo comparten todos los browsers. Basta con ajustar el browser de
cuentas de fondo:
- Agregar columnas **Cuenta contable** (código + nombre del plan de cuentas) y **Nro. cuenta bancaria**
  (si existe como dato propio de la cuenta de fondos y no solo dentro del nombre).
- Para el "un solo campo", hacer que la columna **Cuenta** muestre un texto combinado (p. ej.
  `<cód. contable> - <nombre> - <nro. bancario>`), así Cuenta + "Contiene" encuentra por cualquiera de
  los tres. Las columnas nuevas también aparecerían en el combo Campo, sin trabajo extra.

## Mensaje al cliente

> Hola Carolina, Diego. Entendemos que lo que necesitan es que, al cargar un pago a proveedores, quien
> elige la cuenta del crédito pueda asegurarse de que es la correcta, buscándola por su número y no
> solo por el nombre, que puede confundirse entre cuentas parecidas.
>
> La propuesta es que en esa búsqueda aparezca el número de cuenta junto al nombre y que se pueda
> buscar escribiendo tanto el nombre como el número. Antes de avanzar necesitamos confirmar:
>
> 1. ¿El número que quieren ver y buscar es el código de la cuenta contable (plan de cuentas) o el
>    número de la cuenta bancaria? ¿O ambos?
> 2. ¿Nos pueden reenviar el archivo adjunto que mencionan? No llegó al ticket. Nos sirve para ubicar
>    exactamente la pantalla y el campo.
> 3. ¿Les alcanza con buscar en un solo cuadro (por nombre o número indistintamente), o necesitan
>    elegir explícitamente "buscar por número"?
>
> Quedamos atentos.

## Respuesta del cliente (Diego Quintana, 2026-10-21)
1. Qué número: **ambos** (código contable y número bancario).
2. Adjunto: reenviado, ver `workspace/T-74937.png` (analizado arriba).
3. Un solo campo: **sí**, "en un solo campo se puede hacer la búsqueda, indiferente cuál sea el tipo de
   búsqueda".

## Pendiente
- ~~Adjunto del cliente~~ — recibido.
- ~~Qué "número de cuenta"~~ — ambos.
- Identificar el browser del "Buscador de registros" de cuentas de fondo que abre "Movimiento de
  fondos" desde Pago a Proveedores, en DESARROLLO y en Plenitud — desarrollador (exploración).
- Verificar si la cuenta de fondos tiene **una única** cuenta contable asociada (o depende de
  empresa/ejercicio) y si el número bancario es un campo propio o solo está en el nombre —
  desarrollador (con `firebird-plenitud` conectado).
- Nota interna "Ver diseño con Andres" — coordinar el diseño con Andrés.
