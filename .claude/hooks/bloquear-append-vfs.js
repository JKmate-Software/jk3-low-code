#!/usr/bin/env node
// Hook PreToolUse (Bash|PowerShell): bloquea el append por shell sobre el VFS de JK3.
// El VFS (ADA-JK3-FS sobre WinFsp) no respeta el modo append: reemplaza el archivo entero con el
// buffer escrito, sin error. Change: ap-tarea-6219-bloquear-append-vfs (tarea #6219).
// Fail-open: ante cualquier error de parseo o excepción sale con 0.

'use strict';

const MENSAJE = [
  'BLOQUEADO: append por shell sobre un archivo del VFS de JK3 (JK3-ADA/ o unidad Z:).',
  'El VFS no respeta el modo append: `>>`, `Add-Content`, `Out-File -Append` o `tee -a` reemplazan el',
  'archivo ENTERO con solo lo escrito, sin error, y la compilación sale OK igual. Así se perdieron',
  '`cargarGrid()` y variables de FORM_SCRIPTS.js en 100385023-reasignar_articulos (2026-10-01).',
  'Forma correcta: leer el archivo, escribirlo COMPLETO con Edit/Write y releerlo en frío contra el',
  'original. Detalle en CLAUDE.md, regla "Escritura sobre el VFS".',
].join('\n');

function normalizar(ruta) {
  return String(ruta).trim().replace(/^["']|["']$/g, '').replace(/\\/g, '/').toLowerCase();
}

function esRutaVfs(ruta) {
  const r = normalizar(ruta);
  return r === 'jk3-ada' || r.startsWith('jk3-ada/') || r.includes('/jk3-ada/') || r.endsWith('/jk3-ada') ||
    /^z:/.test(r) || r === '/z' || r.startsWith('/z/');
}

function esAbsoluta(ruta) {
  const r = normalizar(ruta);
  return r.startsWith('/') || /^[a-z]:/.test(r) || r.startsWith('~') || r.startsWith('$');
}

function destinoEsVfs(ruta, cwd) {
  if (!ruta) return false;
  if (esRutaVfs(ruta)) return true;
  return !esAbsoluta(ruta) && !!cwd && esRutaVfs(cwd);
}

// Separa por ; && || | y saltos de línea, respetando comillas.
function segmentos(comando) {
  const out = [];
  let actual = '';
  let comilla = null;
  for (let i = 0; i < comando.length; i++) {
    const c = comando[i];
    if (comilla) {
      actual += c;
      if (c === comilla) comilla = null;
      continue;
    }
    if (c === '"' || c === "'") { comilla = c; actual += c; continue; }
    if (c === ';' || c === '\n' || c === '\r' || c === '|' || (c === '&' && comando[i + 1] === '&')) {
      out.push(actual);
      actual = '';
      if ((c === '|' || c === '&') && comando[i + 1] === c) i++;
      continue;
    }
    actual += c;
  }
  out.push(actual);
  return out.map((s) => s.trim()).filter(Boolean);
}

// Tokeniza un segmento respetando comillas (las comillas se quitan del token).
function tokens(segmento) {
  const out = [];
  const re = /"([^"]*)"|'([^']*)'|(\S+)/g;
  let m;
  while ((m = re.exec(segmento)) !== null) out.push(m[1] !== undefined ? m[1] : m[2] !== undefined ? m[2] : m[3]);
  return out;
}

function esParametro(t) {
  return /^-[a-z]/i.test(t);
}

// Destinos de un cmdlet PowerShell: valores de los parámetros de ruta o, si no hay, el primer posicional.
function destinosCmdlet(args, paramsRuta, switches) {
  const destinos = [];
  const posicionales = [];
  for (let i = 0; i < args.length; i++) {
    const t = args[i];
    if (esParametro(t)) {
      const nombre = t.replace(/:.*$/, '').toLowerCase();
      const conValorPegado = t.includes(':') ? t.slice(t.indexOf(':') + 1) : null;
      if (paramsRuta.some((p) => p.startsWith(nombre) && nombre.length > 2)) {
        if (conValorPegado) destinos.push(conValorPegado);
        else if (i + 1 < args.length) destinos.push(args[++i]);
      } else if (!switches.some((s) => s.startsWith(nombre) && nombre.length > 1) && !conValorPegado) {
        i++; // parámetro con valor que no es ruta (-Value, -Encoding, ...)
      }
      continue;
    }
    posicionales.push(t);
  }
  if (destinos.length === 0 && posicionales.length > 0) destinos.push(posicionales[0]);
  return destinos;
}

function segmentoBloqueado(segmento, cwd) {
  // Redirección append: >>, 2>>, &>>, *>>
  const reAppend = /(?:\d|&|\*)?>>\s*("[^"]*"|'[^']*'|[^\s;|&<>]+)/g;
  let m;
  while ((m = reAppend.exec(segmento)) !== null) {
    if (destinoEsVfs(m[1], cwd)) return true;
  }

  const toks = tokens(segmento);
  for (let i = 0; i < toks.length; i++) {
    const nombre = toks[i].toLowerCase().replace(/^.*[\\/]/, '');
    const args = toks.slice(i + 1);

    if (nombre === 'tee') {
      const append = args.some((a) => a === '--append' || /^-[a-z]*a[a-z]*$/i.test(a));
      if (append && args.filter((a) => !a.startsWith('-')).some((a) => destinoEsVfs(a, cwd))) return true;
    }

    if (nombre === 'add-content' || (nombre === 'ac' && i === 0)) {
      const destinos = destinosCmdlet(args, ['-path', '-literalpath', '-pspath'],
        ['-nonewline', '-force', '-passthru', '-whatif', '-confirm', '-asbytestream']);
      if (destinos.some((d) => destinoEsVfs(d, cwd))) return true;
    }

    if (nombre === 'out-file') {
      const append = args.some((a) => /^-a(p(p(e(n(d)?)?)?)?)?(:\$?true)?$/i.test(a));
      if (append) {
        const destinos = destinosCmdlet(args, ['-filepath', '-literalpath', '-path', '-pspath'],
          ['-append', '-force', '-noclobber', '-nonewline', '-whatif', '-confirm']);
        if (destinos.some((d) => destinoEsVfs(d, cwd))) return true;
      }
    }
  }
  return false;
}

function comandoBloqueado(comando, cwd) {
  return segmentos(comando).some((s) => segmentoBloqueado(s, cwd));
}

function main() {
  let entrada = '';
  process.stdin.setEncoding('utf8');
  process.stdin.on('data', (d) => { entrada += d; });
  process.stdin.on('end', () => {
    try {
      const datos = JSON.parse(entrada);
      const herramienta = datos && datos.tool_name;
      const comando = datos && datos.tool_input && datos.tool_input.command;
      if ((herramienta !== 'Bash' && herramienta !== 'PowerShell') || typeof comando !== 'string') process.exit(0);
      if (comandoBloqueado(comando, datos.cwd || '')) {
        process.stderr.write(MENSAJE + '\n');
        process.exit(2);
      }
      process.exit(0);
    } catch (e) {
      process.exit(0);
    }
  });
  process.stdin.on('error', () => process.exit(0));
}

if (require.main === module) main();

module.exports = { comandoBloqueado, esRutaVfs, segmentos, tokens };
