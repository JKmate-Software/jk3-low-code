'use strict';

// Prefijos canónicos de los motivos de omisión. El reporter de resumen agrupa por
// estos prefijos, así que un motivo nuevo tiene que declararse acá para que
// aparezca clasificado en vez de caer en "otros".

const MOTIVO_INALCANZABLE = 'entorno inalcanzable';
const MOTIVO_NO_DISPONIBLE = 'formulario no disponible';

module.exports = { MOTIVO_INALCANZABLE, MOTIVO_NO_DISPONIBLE };
