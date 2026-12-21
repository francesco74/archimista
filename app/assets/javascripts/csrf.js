// Protezione CSRF: aggiunge il token di Rails (meta csrf-token) a tutte le richieste
// che modificano dati.
// La configurazione si ripete a pagina caricata nel caso un'altra copia di jQuery sostituisca
// window.jQuery (fino alla 4.0 c'erano due jQuery); ogni istanza è configurata una sola volta.
(function () {
  function csrfToken() {
    var meta = document.querySelector('meta[name="csrf-token"]');
    return meta ? meta.getAttribute('content') : null;
  }

  function setup($) {
    if (!$ || !$.ajaxPrefilter || $.__archimistaCsrf) { return; }
    $.__archimistaCsrf = true;

    // Chiamate AJAX (jqGrid, fileupload, $.post, $.ajax...)
    $.ajaxPrefilter(function (options, originalOptions, xhr) {
      if (!options.crossDomain && !/^(GET|HEAD|OPTIONS)$/i.test(options.type || 'GET')) {
        var token = csrfToken();
        if (token) { xhr.setRequestHeader('X-CSRF-Token', token); }
      }
    });

    // Form inviate normalmente o con $(form).submit(): aggiunge il token se manca
    $(document).on('submit', 'form', function () {
      var form = $(this);
      var method = (form.attr('method') || 'get').toLowerCase();
      if (method !== 'get' && form.find('input[name="authenticity_token"]').length === 0) {
        var token = csrfToken();
        if (token) {
          $('<input type="hidden" name="authenticity_token">').val(token).appendTo(form);
        }
      }
    });
  }

  setup(window.jQuery);
  document.addEventListener('DOMContentLoaded', function () { setup(window.jQuery); });
})();
