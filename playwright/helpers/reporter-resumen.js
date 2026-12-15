'use strict';

// Reporter de resumen: al terminar la corrida imprime, en UN solo lugar, las tres
// causas que este change necesita mantener distinguibles (design D8):
//
//   1. Fallas reales           -> hay algo roto en el formulario.
//   2. Formulario no disponible -> no existe o no hay permiso en esa base.
//   3. Entorno inalcanzable     -> el servidor de ese entorno no respondió.
//
// Sin esto, un entorno caído se lee como N líneas de net::ERR_CONNECTION_TIMED_OUT
// repartidas entre los tests, indistinguible a simple vista de una regresión.

const { MOTIVO_INALCANZABLE, MOTIVO_NO_DISPONIBLE } = require('./motivos');

function motivosDe(test, resultado) {
  return []
    .concat(test.annotations || [])
    .concat((resultado && resultado.annotations) || [])
    .map((anotacion) => anotacion.description || '')
    .filter(Boolean);
}

class ReporterResumen {
  constructor() {
    this.fallados = [];
    this.inalcanzables = new Map(); // entorno -> motivo
    this.noDisponibles = []; // { entorno, titulo, motivo }
    this.omitidosOtros = []; // { entorno, titulo, motivo }
    this.pasados = 0;
    this.loginsRehechos = []; // { entorno, titulo }
  }

  total() {
    return (
      this.pasados +
      this.fallados.length +
      this.inalcanzables.size +
      this.noDisponibles.length +
      this.omitidosOtros.length
    );
  }

  onTestEnd(test, resultado) {
    const entorno = (test.parent && test.parent.project && test.parent.project().name) || '(sin project)';
    const titulo = test.titlePath().slice(3).join(' › ') || test.title;

    if (motivosDe(test, resultado).some((motivo) => motivo.startsWith('login rehecho'))) {
      this.loginsRehechos.push({ entorno, titulo });
    }

    if (resultado.status === 'passed' && test.outcome() === 'expected') {
      this.pasados += 1;
      return;
    }
    if (test.outcome() === 'unexpected' || test.outcome() === 'flaky') {
      this.fallados.push({ entorno, titulo, error: (resultado.error && resultado.error.message) || '' });
      return;
    }
    if (resultado.status !== 'skipped' && test.outcome() !== 'skipped') {
      return;
    }

    const motivos = motivosDe(test, resultado);
    const inalcanzable = motivos.find((motivo) => motivo.includes(MOTIVO_INALCANZABLE));
    if (inalcanzable) {
      if (!this.inalcanzables.has(entorno)) {
        this.inalcanzables.set(entorno, inalcanzable);
      }
      return;
    }
    const noDisponible = motivos.find((motivo) => motivo.includes(MOTIVO_NO_DISPONIBLE));
    if (noDisponible) {
      this.noDisponibles.push({ entorno, titulo, motivo: noDisponible });
      return;
    }
    this.omitidosOtros.push({ entorno, titulo, motivo: motivos[0] || '(sin motivo)' });
  }

  onEnd() {
    // `--list` no ejecuta ningún test: imprimir el resumen ahí sería ruido.
    if (this.total() === 0) {
      return;
    }

    const lineas = ['', '─── Resumen por causa ───'];

    lineas.push(`  Pasados: ${this.pasados}`);

    lineas.push(`  Fallas reales: ${this.fallados.length}`);
    for (const falla of this.fallados) {
      lineas.push(`    ✗ [${falla.entorno}] ${falla.titulo}`);
    }

    lineas.push(`  Omitidos por formulario no disponible: ${this.noDisponibles.length}`);
    for (const omitido of this.noDisponibles) {
      lineas.push(`    - [${omitido.entorno}] ${omitido.titulo} — ${omitido.motivo}`);
    }

    lineas.push(`  Entornos inalcanzables: ${this.inalcanzables.size}`);
    for (const [entorno, motivo] of this.inalcanzables) {
      lineas.push(`    - ${entorno} — ${motivo}`);
    }

    // Con la sesión de globalSetup reutilizada, esto debería ser 0: un login por
    // entorno en el setup y ninguno dentro de los tests (design D7).
    lineas.push(`  Logins rehechos dentro de un test: ${this.loginsRehechos.length}`);
    for (const login of this.loginsRehechos) {
      lineas.push(`    - [${login.entorno}] ${login.titulo}`);
    }

    if (this.omitidosOtros.length > 0) {
      lineas.push(`  Otros omitidos: ${this.omitidosOtros.length}`);
      for (const omitido of this.omitidosOtros) {
        lineas.push(`    - [${omitido.entorno}] ${omitido.titulo} — ${omitido.motivo}`);
      }
    }

    lineas.push('');
    console.log(lineas.join('\n'));
  }
}

module.exports = ReporterResumen;
