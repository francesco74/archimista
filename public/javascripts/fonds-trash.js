$(document).ready(function () {

  // tree instance
  $(".tree-item").each(function(){
    $(this).jstree({
      core : { strings : { loading : "Caricamento ..." } },
      plugins : ["themes", "json_data"],
      themes : { theme : "apple", dots : false, icons : true },
      json_data : {
        ajax : {
          dataType : "json",
          url : $(this).data("tree-path") // as a relative path, all url will be appended to current url
        }
      }
    });
  });

  // empty trash
  $(document).ajaxStop($.unblockUI);

  // Conferma nativa, come per gli altri "Elimina" (data-confirm)
  $("#empty-trash").on("click", function(event) {
    event.preventDefault();
    var box = $("#confirm-empty-trash");
    var message = box.find("p").map(function() { return $(this).text(); }).get().join("\n");
    if (!window.confirm(message)) { return; }
    $.blockUI({ message: 'Eliminazione in corso...' });
    $.ajax({
      type: "DELETE",
      url: '/fonds/' + box.attr("data-fond-id") + '/destroy_subtree',
      success: function() { location.reload(); }
    });
  });

});

