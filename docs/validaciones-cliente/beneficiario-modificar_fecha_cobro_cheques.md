# Validación de alcance — Editar Beneficiario en "Modificar Fecha de Cobro de Cheques Propios"

## Pedido recibido

> En el formulario de modificar fecha de cobro de cheques propios, se solicita corregir para que
> se pueda editar el nombre del beneficiario.

## Cómo funciona hoy

El formulario **"Modificar Fecha de Cobro de Cheques Propios"** permite buscar un cheque propio ya
emitido y corregir:

- Fecha de emisión
- Fecha de cobro
- Fecha de vencimiento
- Número de cheque (para casos de reemplazo del cheque)

Antes de guardar, el sistema valida que el cheque no esté ya presentado en conciliación bancaria;
si lo está, no permite ningún cambio.

El campo **Beneficiario** se muestra en pantalla solo a modo informativo (no se puede editar ni
guardar ningún cambio sobre él en este formulario actualmente).

## Qué haríamos

1. Habilitar el campo Beneficiario para que se pueda escribir/corregir en pantalla.
2. Hacer que, al guardar, el nuevo nombre del beneficiario se persista en la base junto con el
   resto de los cambios.

## Puntos a confirmar antes de implementar

1. **Condición de edición**: ¿el Beneficiario debe poder editarse siempre, o solo bajo la misma
   condición que hoy aplica a fecha y número de cheque (bloqueado si el cheque ya está en
   conciliación bancaria)?
2. **Validación del dato**: ¿hace falta algún control sobre el texto ingresado (obligatorio,
   longitud, formato), o alcanza con permitir editar libremente como está guardado hoy (hasta 150
   caracteres)?
3. **Alcance de la corrección**: ¿es solo para corregir errores de carga (nombre mal escrito), o
   también debe servir para cambiar el beneficiario de un cheque a otra persona/entidad?
4. **Impacto en otros procesos**: el Beneficiario también se usa en el formulario de impresión de
   cheques propios. ¿Necesitan que la corrección hecha acá se vea reflejada ahí (por ejemplo si el
   cheque todavía no fue impreso), o esta corrección es solo para mantener prolijo el registro
   interno?
5. **Trazabilidad**: ¿necesitan que quede registrado quién y cuándo corrigió el Beneficiario de un
   cheque (auditoría), tratándose de un dato sensible a nivel contable/legal?

## Fuera de alcance (salvo que confirmen lo contrario)

- No se modifica el circuito de impresión de cheques.
- No se agrega historial de cambios/auditoría.
- No se agregan validaciones de formato sobre el nombre.

---

Quedamos a la espera de la confirmación de estos puntos para dimensionar el desarrollo y arrancar
el change correspondiente.
