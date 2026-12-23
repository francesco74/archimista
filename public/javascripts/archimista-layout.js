// Altezza dell'intestazione fissa in --am-header-h: la usano il contenuto (spazio in alto),
// l'albero dei complessi e le colonne laterali delle schede. Cambia con la larghezza della
// finestra (menu su una o due righe) e con la barra di stato.
(function () {
  function update() {
    var header = document.getElementById("header");
    if (header) {
      document.documentElement.style.setProperty("--am-header-h", header.offsetHeight + "px");
    }
  }
  update();
  window.addEventListener("resize", update);
  window.addEventListener("load", update);
  if (window.ResizeObserver && document.getElementById("header")) {
    new ResizeObserver(update).observe(document.getElementById("header"));
  }
})();

// Schede in visualizzazione (table.table-show): i campi «[non compilato]» si possono nascondere.
// Una sezione con soli campi vuoti sparisce insieme al suo titolo. La scelta resta nel browser.
(function () {
  var tables = document.querySelectorAll("#content table.table-show");
  if (!tables.length) { return; }
  var blankEl = document.querySelector("#content .blank");
  var blankText = blankEl ? blankEl.textContent.replace(/\s+/g, " ").trim() : null;
  var emptyRows = 0;

  Array.prototype.forEach.call(tables, function (table) {
    var rows = table.querySelectorAll(":scope > tbody > tr, :scope > tr");
    var withData = 0, counted = 0;
    Array.prototype.forEach.call(rows, function (row) {
      var td = row.querySelector(":scope > td");
      if (!td) { return; }
      counted++;
      var text = td.textContent.replace(/\s+/g, " ").trim();
      var hasMedia = td.querySelector("img, iframe, input, video, audio, object");
      if (!hasMedia && (text === "" || (blankText && text === blankText))) {
        row.classList.add("am-empty-row");
        emptyRows++;
      } else {
        withData++;
      }
    });
    if (counted && !withData) {
      table.classList.add("am-empty-section");
      var title = table.previousElementSibling;
      if (title && title.matches("h3.section")) { title.classList.add("am-empty-section"); }
    }
  });
  if (!emptyRows) { return; }

  var KEY = "am-show-empty";
  var show = false;
  try { show = window.localStorage.getItem(KEY) === "1"; } catch (e) { /* storage non disponibile */ }

  var box = document.createElement("div");
  box.className = "am-empty-toggle toggles";
  box.innerHTML = '<label for="am-show-empty">Mostra i campi non compilati (' + emptyRows + ')' +
    '<input type="checkbox" id="am-show-empty"><span class="lever"></span></label>';
  var input = box.querySelector("input");
  input.checked = show;

  function apply() {
    document.body.classList.toggle("am-hide-empty", !input.checked);
    try { window.localStorage.setItem(KEY, input.checked ? "1" : "0"); } catch (e) { /* ignorato */ }
  }
  input.addEventListener("change", apply);

  var head = document.querySelector("#content .am-record-head");
  if (head) {
    head.appendChild(box);
  } else {
    var first = tables[0];
    var anchor = (first.previousElementSibling && first.previousElementSibling.matches("h3.section")) ? first.previousElementSibling : first;
    anchor.parentNode.insertBefore(box, anchor);
  }
  apply();
})();

// Elementi con role="button" che non sono pulsanti (es. «Aggiungi»/«Rimuovi» nelle relazioni):
// Invio e Spazio li attivano come un clic.
document.addEventListener("keydown", function (event) {
  var el = event.target;
  if (!el || el.getAttribute("role") !== "button" || /^(BUTTON|A|INPUT)$/.test(el.tagName)) { return; }
  if (event.key === "Enter" || event.key === " ") {
    event.preventDefault();
    el.click();
  }
});

// Sezioni che si aprono (collapse): Bootstrap aggiorna aria-expanded, qui cambia il testo
// "Mostra"/"Nascondi" del pulsante.
["show.bs.collapse", "hide.bs.collapse"].forEach(function (type) {
  document.addEventListener(type, function (event) {
    var open = type === "show.bs.collapse";
    document.querySelectorAll('[data-bs-toggle="collapse"][data-bs-target="#' + event.target.id + '"] .am-qc-more')
      .forEach(function (label) { label.textContent = open ? "Nascondi" : "Mostra"; });
  });
});

// Finestre modali: Bootstrap Italia (Bootstrap 5) al posto di Bootstrap 2.
// Il codice esistente chiama ancora $(...).modal("show"/"hide"/{opzioni}) e ascolta gli eventi
// "show", "shown", "hide", "hidden": qui li si passa a bootstrap.Modal, che porta con sé
// focus dentro la finestra, Esc per chiudere e aria-modal.
if (window.jQuery && window.bootstrap && window.bootstrap.Modal) {
  (function ($) {
    var legacy = { "show.bs.modal": "show", "shown.bs.modal": "shown", "hide.bs.modal": "hide", "hidden.bs.modal": "hidden" };
    $.each(legacy, function (bsEvent, oldEvent) {
      document.addEventListener(bsEvent, function (event) {
        if (event.target.classList && event.target.classList.contains("modal")) {
          $(event.target).triggerHandler(oldEvent);
        }
      });
    });
    $.fn.modal = function (option) {
      return this.each(function () {
        var config = $.isPlainObject(option) ? option : {};
        var modal = bootstrap.Modal.getOrCreateInstance(this, config);
        if (typeof option === "string") {
          if (typeof modal[option] === "function") { modal[option](); }
        } else {
          modal.show();
        }
      });
    };
  })(jQuery);
}

// Righe ripetute dei moduli (nomi, URL, contatti...): le intestazioni di colonna stanno in una
// riga .row-labels e i campi delle righe .fields non hanno un'etichetta propria. Ogni campo
// senza nome prende l'intestazione della sua colonna; vale anche per le righe aggiunte dopo.
(function () {
  var FIELDS = "input:not([type=hidden]):not([type=checkbox]):not([type=radio]):not([type=submit]), select, textarea";
  function hasName(el) {
    return el.getAttribute("aria-label") || el.getAttribute("aria-labelledby") || (el.labels && el.labels.length);
  }
  function labelRows() {
    document.querySelectorAll(".row-labels").forEach(function (header) {
      var cols = [].map.call(header.children, function (c) {
        return c.textContent.replace(/\*|obbligatorio/g, "").replace(/\s+/g, " ").trim();
      });
      header.parentElement.querySelectorAll(".fields").forEach(function (row) {
        [].forEach.call(row.children, function (cell, i) {
          if (!cols[i]) { return; }
          cell.querySelectorAll(FIELDS).forEach(function (el) {
            if (!hasName(el)) { el.setAttribute("aria-label", cols[i]); }
          });
        });
      });
    });
  }
  labelRows();
  var pending = null;
  new MutationObserver(function () {
    if (pending) { return; }
    pending = setTimeout(function () { pending = null; labelRows(); }, 100);
  }).observe(document.body, { childList: true, subtree: true });
})();

// Albero del complesso: la barra Salva / Anteprima / Nuova unità è fissata in fondo e su schermi
// stretti va su due righe. Il modulo (#main) deve finire sopra la barra, qualunque sia la sua
// altezza; il modulo arriva via AJAX, quindi la barra si cerca di nuovo a ogni cambio.
(function () {
  var content = document.getElementById("treeview-content");
  if (!content || !window.ResizeObserver) { return; }
  var observed = null;
  var resize = new ResizeObserver(update);
  function update() {
    var bar = document.getElementById("main-form-controls");
    content.style.setProperty("--am-formbar-h", bar ? bar.offsetHeight + "px" : "0px");
  }
  new MutationObserver(function () {
    var bar = document.getElementById("main-form-controls");
    if (bar !== observed) {
      if (observed) { resize.unobserve(observed); }
      if (bar) { resize.observe(bar); }
      observed = bar;
      update();
    }
  }).observe(content, { childList: true, subtree: true });
})();
