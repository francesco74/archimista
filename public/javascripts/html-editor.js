// Editor visuale (Quill 2) per i campi HTML: <textarea data-html-editor>.
// La textarea resta nel form e riceve l'HTML al salvataggio; senza JavaScript si usa come prima.
// Il pulsante "HTML" mostra il codice, per chi vuole correggerlo a mano.
(function () {
  'use strict';

  var TOOLBAR = [
    [{ header: [1, 2, 3, false] }],
    ['bold', 'italic'],
    [{ list: 'ordered' }, { list: 'bullet' }],
    ['link', 'clean']
  ];

  var TITLES = {
    'ql-header': 'Stile del paragrafo',
    'ql-bold': 'Grassetto',
    'ql-italic': 'Corsivo',
    'ql-list[value="ordered"]': 'Elenco numerato',
    'ql-list[value="bullet"]': 'Elenco puntato',
    'ql-link': 'Collegamento',
    'ql-clean': 'Togli la formattazione'
  };

  // Quill 2.0.3 scrive gli spazi come &nbsp;: si riportano a spazi normali, così il testo va a capo
  function editorHtml(quill) {
    if (quill.getText().trim() === '' && !quill.root.querySelector('img')) { return ''; }
    return quill.getSemanticHTML().replace(/&nbsp;/g, ' ');
  }

  function setup(textarea) {
    // .html-editor-field contiene: pulsante HTML, editor visuale, textarea (codice)
    var field = document.createElement('div');
    field.className = 'html-editor-field';
    textarea.parentNode.insertBefore(field, textarea);
    var wrapper = document.createElement('div');
    wrapper.className = 'html-editor';
    var box = document.createElement('div');
    wrapper.appendChild(box);
    field.appendChild(wrapper);
    field.appendChild(textarea);

    var quill = new Quill(box, {
      theme: 'snow',
      modules: { toolbar: TOOLBAR }
    });
    quill.clipboard.dangerouslyPasteHTML(textarea.value || '', 'silent');
    quill.history.clear();
    // avviso "modifiche non salvate" di global.js: scatta sul change dei campi del form
    quill.on('text-change', function (delta, old, source) {
      if (source === 'user' && window.jQuery) { window.jQuery(textarea).trigger('change'); }
    });

    var toolbar = wrapper.querySelector('.ql-toolbar');
    toolbar.setAttribute('role', 'toolbar');
    toolbar.setAttribute('aria-label', 'Formattazione');
    Object.keys(TITLES).forEach(function (sel) {
      var parts = sel.split('[');
      var css = 'button.' + parts[0] + (parts[1] ? '[' + parts[1] : '') + ', .' + parts[0] + ' .ql-picker-label';
      Array.prototype.forEach.call(toolbar.querySelectorAll(css), function (el) {
        el.setAttribute('title', TITLES[sel]);
        el.setAttribute('aria-label', TITLES[sel]);
      });
    });
    quill.root.setAttribute('role', 'textbox');
    quill.root.setAttribute('aria-multiline', 'true');
    quill.root.setAttribute('aria-label', textarea.labels && textarea.labels[0] ? textarea.labels[0].textContent : 'Testo');

    // Passaggio tra editor visuale e codice HTML
    var toggle = document.createElement('button');
    toggle.type = 'button';
    toggle.className = 'btn btn-mini html-editor-toggle';
    toggle.textContent = 'HTML';
    toggle.title = 'Mostra o nascondi il codice HTML';
    toggle.setAttribute('aria-pressed', 'false');
    field.insertBefore(toggle, wrapper);

    var htmlMode = false;
    textarea.style.display = 'none';
    toggle.addEventListener('click', function () {
      if (htmlMode) {
        quill.setContents([], 'silent');
        quill.clipboard.dangerouslyPasteHTML(textarea.value || '', 'silent');
        textarea.style.display = 'none';
        wrapper.style.display = '';
      } else {
        textarea.value = editorHtml(quill);
        wrapper.style.display = 'none';
        textarea.style.display = '';
        textarea.focus();
      }
      htmlMode = !htmlMode;
      toggle.setAttribute('aria-pressed', String(htmlMode));
      toggle.classList.toggle('active', htmlMode);
    });

    textarea.form.addEventListener('submit', function () {
      if (!htmlMode) { textarea.value = editorHtml(quill); }
    });
  }

  document.addEventListener('DOMContentLoaded', function () {
    if (typeof Quill === 'undefined') { return; }
    Array.prototype.forEach.call(document.querySelectorAll('textarea[data-html-editor]'), setup);
  });
})();
