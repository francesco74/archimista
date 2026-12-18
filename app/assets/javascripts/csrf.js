// Protezione CSRF: aggiunge il token di Rails (meta csrf-token) a tutte le richieste
// che modificano dati. Va caricato dopo jquery-1.7.1, che sostituisce il jQuery di jquery_ujs.
(function ($) {
  function csrfToken() {
    return $('meta[name="csrf-token"]').attr('content');
  }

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
})(jQuery);
