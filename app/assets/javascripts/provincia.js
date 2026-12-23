/* Provincia di Lucca: pulsante "Copia link IIIF" nella lista degli oggetti digitali.
   Copia negli appunti l'indirizzo dell'immagine sul server IIIF (Cantaloupe) e lo dice
   accanto al pulsante. Se il browser non permette la copia (pagina non in HTTPS), mostra
   l'indirizzo in una finestra da cui copiarlo a mano. */
(function ($) {
  function copyWithTextarea(text) {
    var textArea = document.createElement("textarea");
    textArea.value = text;
    textArea.setAttribute("readonly", "");
    textArea.style.position = "fixed";
    textArea.style.top = "0";
    textArea.style.left = "0";
    textArea.style.opacity = "0";
    document.body.appendChild(textArea);
    textArea.select();
    var ok = false;
    try { ok = document.execCommand("copy"); } catch (err) { ok = false; }
    document.body.removeChild(textArea);
    return ok;
  }

  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) {
      return navigator.clipboard.writeText(text).then(
        function () { return true; },
        function () { return copyWithTextarea(text); });
    }
    return $.Deferred().resolve(copyWithTextarea(text)).promise();
  }

  function announce($button, message) {
    var $status = $button.siblings(".am-copied");
    if (!$status.length) {
      $status = $('<span class="am-copied" role="status"></span>').insertAfter($button);
    }
    $status.text(message);
    clearTimeout($status.data("timer"));
    $status.data("timer", setTimeout(function () { $status.text(""); }, 4000));
  }

  $(document).on("click", ".getiiiflink", function (event) {
    event.preventDefault();
    var $button = $(this);
    var url = $button.data("url");
    if (!url) { return; }
    $.when(copyText(url)).then(function (ok) {
      if (ok) {
        announce($button, "Link IIIF copiato");
      } else {
        window.prompt("Copia il link IIIF:", url);
      }
    });
  });
})(jQuery);
