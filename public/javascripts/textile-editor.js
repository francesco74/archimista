// Editor visuale (Quill 2) per i campi in formato Textile: <textarea class="textile">.
//
// Il dato resta Textile (lo leggono archivista, i report e gli export AEF/EAD/ICAR): l'editor
// converte il testo in formattazione quando apre il campo e lo riscrive in Textile al salvataggio.
// Formati gestiti: *grassetto*, _corsivo_, "testo":https://link, righe "* " e "# " (elenchi).
// - Un campo non modificato si salva identico, carattere per carattere.
// - Se un testo contiene Textile che l'editor non riprodurrebbe uguale, il campo si apre come testo.
// - Il pulsante "Textile" mostra il testo con i simboli, modificabile a mano.
(function () {
  'use strict';

  var TOOLBAR = [['bold', 'italic'], [{ list: 'ordered' }, { list: 'bullet' }], ['link', 'clean']];
  var FORMATS = ['bold', 'italic', 'link', 'list'];
  var TITLES = {
    'button.ql-bold': 'Grassetto',
    'button.ql-italic': 'Corsivo',
    'button.ql-list[value="ordered"]': 'Elenco numerato',
    'button.ql-list[value="bullet"]': 'Elenco puntato',
    'button.ql-link': 'Collegamento',
    'button.ql-clean': 'Togli la formattazione'
  };

  // ---- Textile -> contenuto dell'editor (Delta di Quill) ----

  var PATTERNS = [
    // "testo":https://indirizzo (la punteggiatura finale resta fuori dall'indirizzo)
    { re: /"([^"\n]+)":(https?:\/\/[^\s"<>]+?)(?=[.,;:!?)\]]*(?:\s|$))/, kind: 'link' },
    { re: /(^|[\s(\["'])\*(?=\S)([^*\n]*?\S)\*(?=$|[\s.,;:!?)\]"'])/, kind: 'bold' },
    { re: /(^|[\s(\["'])_(?=\S)([^_\n]*?\S)_(?=$|[\s.,;:!?)\]"'])/, kind: 'italic' }
  ];

  function clone(attrs) {
    var c = {};
    for (var k in attrs) { if (attrs.hasOwnProperty(k)) { c[k] = attrs[k]; } }
    return c;
  }

  function pushText(ops, text, attrs) {
    if (!text) { return; }
    var op = { insert: text };
    if (Object.keys(attrs).length) { op.attributes = clone(attrs); }
    ops.push(op);
  }

  function parseInline(text, attrs, ops) {
    while (text) {
      var best = null;
      PATTERNS.forEach(function (p) {
        if (attrs[p.kind]) { return; }
        var m = p.re.exec(text);
        if (m) {
          var start = m.index + (p.kind === 'link' ? 0 : m[1].length);
          if (!best || start < best.start) { best = { m: m, kind: p.kind, start: start }; }
        }
      });
      if (!best) { pushText(ops, text, attrs); return; }
      pushText(ops, text.slice(0, best.start), attrs);
      var inner = clone(attrs);
      if (best.kind === 'link') {
        inner.link = best.m[2];
        pushText(ops, best.m[1], inner);
      } else {
        inner[best.kind] = true;
        parseInline(best.m[2], inner, ops);
      }
      text = text.slice(best.m.index + best.m[0].length);
    }
  }

  function textileToDelta(text) {
    var ops = [];
    String(text || '').replace(/\r\n?/g, '\n').split('\n').forEach(function (line) {
      var list = /^([*#]) (.*)$/.exec(line);
      parseInline(list ? list[2] : line, {}, ops);
      ops.push(list ? { insert: '\n', attributes: { list: list[1] === '#' ? 'ordered' : 'bullet' } } : { insert: '\n' });
    });
    return { ops: ops };
  }

  // ---- contenuto dell'editor -> Textile ----

  // Le righe del Delta: [{ segs: [{text, attrs}], list }]
  function deltaLines(delta) {
    var lines = [], segs = [];
    delta.ops.forEach(function (op) {
      if (typeof op.insert !== 'string') { return; } // immagini o altro: ignorati
      var attrs = op.attributes || {};
      var parts = op.insert.split('\n');
      parts.forEach(function (part, i) {
        if (part) { segs.push({ text: part, attrs: attrs }); }
        if (i < parts.length - 1) {
          lines.push({ segs: segs, list: attrs.list });
          segs = [];
        }
      });
    });
    if (segs.length) { lines.push({ segs: segs, list: null }); }
    return lines;
  }

  // Racchiude i segmenti consecutivi con lo stesso attributo (grassetto fuori, corsivo dentro,
  // collegamento più interno); gli spazi ai bordi restano fuori dai simboli.
  var LEVELS = ['bold', 'italic', 'link'];

  function wrap(text, level, value) {
    var m = /^(\s*)([\s\S]*?)(\s*)$/.exec(text);
    if (!m[2]) { return text; }
    var body = m[2];
    if (level === 'bold') { body = '*' + body + '*'; }
    else if (level === 'italic') { body = '_' + body + '_'; }
    else if (/^https?:\/\//.test(value)) { body = '"' + body + '":' + value; }
    return m[1] + body + m[3];
  }

  function serializeSegs(segs, depth) {
    if (depth === LEVELS.length) {
      return segs.map(function (s) { return s.text; }).join('');
    }
    var level = LEVELS[depth], out = '', i = 0;
    while (i < segs.length) {
      var value = segs[i].attrs[level] || null, j = i;
      while (j < segs.length && (segs[j].attrs[level] || null) === value) { j++; }
      var inner = serializeSegs(segs.slice(i, j), depth + 1);
      out += value ? wrap(inner, level, value) : inner;
      i = j;
    }
    return out;
  }

  function deltaToTextile(delta) {
    return deltaLines(delta).map(function (line) {
      var text = serializeSegs(line.segs, 0);
      if (line.list === 'bullet') { return '* ' + text; }
      if (line.list === 'ordered') { return '# ' + text; }
      return text;
    }).join('\n');
  }

  // ---- campo ----

  function setup(textarea) {
    if (textarea.getAttribute('data-textile-editor') === 'on') { return; }
    textarea.setAttribute('data-textile-editor', 'on');
    var field = document.createElement('div');
    field.className = 'html-editor-field textile-editor-field';
    textarea.parentNode.insertBefore(field, textarea);
    var wrapper = document.createElement('div');
    wrapper.className = 'html-editor';
    var box = document.createElement('div');
    wrapper.appendChild(box);
    field.appendChild(wrapper);
    field.appendChild(textarea);
    var size = /\b(x-short|short|medium|x-long|long)-content\b/.exec(textarea.className);
    if (size) { wrapper.classList.add('size-' + size[1]); }

    var quill = new Quill(box, { theme: 'snow', modules: { toolbar: TOOLBAR }, formats: FORMATS });
    var toolbar = wrapper.querySelector('.ql-toolbar');
    toolbar.setAttribute('role', 'toolbar');
    toolbar.setAttribute('aria-label', 'Formattazione');
    Object.keys(TITLES).forEach(function (sel) {
      Array.prototype.forEach.call(toolbar.querySelectorAll(sel), function (el) {
        el.setAttribute('title', TITLES[sel]);
        el.setAttribute('aria-label', TITLES[sel]);
      });
    });
    var label = textarea.id && document.querySelector('label[for="' + textarea.id + '"]');
    quill.root.setAttribute('role', 'textbox');
    quill.root.setAttribute('aria-multiline', 'true');
    quill.root.setAttribute('aria-label', label ? label.textContent.trim() : 'Testo');

    var toggle = document.createElement('button');
    toggle.type = 'button';
    toggle.className = 'btn btn-mini html-editor-toggle';
    toggle.textContent = 'Textile';
    toggle.title = 'Mostra il testo con i simboli di formattazione (Textile)';
    field.insertBefore(toggle, wrapper);
    var notice = document.createElement('span');
    notice.className = 'textile-editor-notice muted';
    notice.textContent = 'Formattazione non gestita dall\'editor visuale: il testo si modifica con i simboli Textile.';
    field.insertBefore(notice, wrapper);

    var textMode = false, dirty = false;

    function showEditor() {
      var text = textarea.value.replace(/\r\n?/g, '\n');
      quill.setContents(textileToDelta(text), 'silent');
      // l'editor deve restituire esattamente lo stesso testo, altrimenti il campo resta testo
      if (deltaToTextile(quill.getContents()) !== text) { return false; }
      quill.history.clear();
      dirty = false;
      textarea.style.display = 'none';
      wrapper.style.display = '';
      notice.style.display = 'none';
      return true;
    }

    function showText(withNotice) {
      if (dirty) { textarea.value = deltaToTextile(quill.getContents()); }
      wrapper.style.display = 'none';
      textarea.style.display = '';
      notice.style.display = withNotice ? '' : 'none';
    }

    textMode = !showEditor();
    if (textMode) { showText(true); }
    toggle.setAttribute('aria-pressed', String(textMode));
    toggle.classList.toggle('active', textMode);

    toggle.addEventListener('click', function () {
      if (textMode) {
        if (!showEditor()) { notice.style.display = ''; return; }
        textMode = false;
      } else {
        showText(false);
        textMode = true;
        textarea.focus();
      }
      toggle.setAttribute('aria-pressed', String(textMode));
      toggle.classList.toggle('active', textMode);
    });

    quill.on('text-change', function (delta, old, source) {
      if (source !== 'user') { return; }
      dirty = true;
      // avviso "modifiche non salvate" di global.js
      if (window.jQuery) { window.jQuery(textarea).trigger('change'); }
    });

    // non modificato nell'editor: la textarea conserva il testo originale
    if (textarea.form) {
      textarea.form.addEventListener('submit', function () {
        if (!textMode && dirty) { textarea.value = deltaToTextile(quill.getContents()); }
      });
    }
  }

  // init(contenitore): da richiamare anche per i form caricati via AJAX (albero dei complessi)
  function init(root) {
    if (typeof Quill === 'undefined') { return; }
    Array.prototype.forEach.call((root || document).querySelectorAll('textarea.textile'), setup);
  }

  window.ArchimistaTextile = { init: init, toDelta: textileToDelta, fromDelta: deltaToTextile };

  document.addEventListener('DOMContentLoaded', function () { init(document); });
})();
