/* Stato di completezza delle unità selezionate: gli id nella form della finestra */
$(document).ready(function () {
  $("#mass-completeness").on("click", function () {
    var $selected = $("input:checkbox.selected-record-id:checked");
    var $fields = $("#mass-completeness-form .fields-wrapper").empty();
    $("#mass-completeness-form .am-selected-count").text($selected.length);
    $selected.each(function () {
      $("<input>", { type: "hidden", name: "record_ids[]", value: this.value }).appendTo($fields);
    });
  });
});
