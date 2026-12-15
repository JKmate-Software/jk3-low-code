## ADDED Requirements

### Requirement: Select de motivos predefinidos autocompleta el textarea de motivo

El modal de edición manual de horas (`modal-editar-horas-manual`) SHALL ofrecer, a la izquierda del
textarea `txtMotivoEdicionManual` y en la misma línea, un control select con motivos predefinidos.
El select SHALL incluir una opción "Ninguno" y cuatro motivos predefinidos (etiqueta corta -> texto
predefinido, redactado en primera persona porque el historial lo muestra como "Editado por: <texto>",
como si lo escribiera el propio desarrollador, y sin tildes porque el VFS no renderiza bien los
acentos en los literales de `DATASET`/eventos de este formulario -- se ven como "." en `form.html`):
"Sin conexion al sistema" ("Trabaje sin conexion al sistema (en el cliente/en campo) y cargo el
tiempo manualmente."), "Horas en otra tarea" ("Cargue estas horas por error en otra tarea y las
corrijo en esta."), "Olvido de pausar" ("Me olvide de pausar la tarea y quedo en curso de un dia
para el otro, acumulando mas horas de las esperadas.") y "Olvido poner en curso" ("Me olvide de
poner la tarea en curso antes de empezar a trabajar, asi que cargo las horas manualmente."). Al
elegir cualquiera de los cuatro motivos predefinidos, el sistema
SHALL reemplazar el contenido de `txtMotivoEdicionManual` con el texto predefinido de esa opción. Al
elegir "Ninguno", el sistema SHALL vaciar el contenido de `txtMotivoEdicionManual`. El textarea SHALL
seguir siendo editable por el desarrollador después de cualquiera de esos reemplazos.

#### Scenario: Elegir una opción predefinida autocompleta el motivo

- **WHEN** el desarrollador abre el modal de edición manual de horas y selecciona uno de los cuatro
  motivos predefinidos en el select de motivos
- **THEN** `txtMotivoEdicionManual` queda con el texto predefinido de esa opción

#### Scenario: El textarea sigue siendo editable tras el autocompletado

- **WHEN** el desarrollador selecciona una opción predefinida y luego edita manualmente el texto de
  `txtMotivoEdicionManual`
- **THEN** el textarea acepta la edición manual sin quedar bloqueado ni revertir al texto predefinido

#### Scenario: Elegir "Ninguno" vacía el textarea

- **WHEN** el desarrollador selecciona la opción "Ninguno" del select de motivos, con o sin texto
  previamente escrito en `txtMotivoEdicionManual`
- **THEN** `txtMotivoEdicionManual` queda vacío y el desarrollador puede seguir escribiendo
  libremente como hoy

#### Scenario: El guardado sigue enviando el texto final del textarea

- **WHEN** el desarrollador guarda la edición manual de horas, sin importar si el motivo se originó
  por selección del select o por tipeo manual
- **THEN** el webservice de edición manual recibe el texto final presente en `txtMotivoEdicionManual`
  en ese momento
