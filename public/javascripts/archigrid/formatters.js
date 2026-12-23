/* FILE: formatters.js */

$(document).ready(function(){

// Reference: http://www.trirand.com/jqgridwiki/doku.php?id=wiki:custom_formatter
  $.archigrid.formatters = {

    // level_string : function(cellvalue, options, rowObject){
    //   var unit     = $.archigrid.i18n.formatters.unit;
    //   var subunit  = $.archigrid.i18n.formatters.subunit;
    //   var subsubunit  = $.archigrid.i18n.formatters.subsubunit;
    // 
    //   switch(cellvalue) {
    //     case 0:
    //       return unit;
    //     break;
    //     case 1:
    //       return subunit;
    //     break;
    //     case 2:
    //       return subsubunit;
    //     break;
    //     default:
    //       return unit;
    //   }
    // },

    // Testo semplice: il valore viene mostrato come testo, non interpretato come HTML
    // (un titolo con "<script>" o "<img onerror=...>" non deve eseguire codice).
    plain_text : function(cellvalue, options, rowObject){
      if (cellvalue === undefined || cellvalue === null || cellvalue === '') { return '&#160;'; }
      return $.jgrid.htmlEncode(String(cellvalue));
    },

    // Per la modifica della cella: jqGrid passa il testo già decodificato della cella
    plain_text_unformat : function(cellvalue, options, cell){
      return cellvalue === '\u00a0' ? '' : cellvalue;
    },

    // FIXME: rinominare in check_record
    destroy_record : function(cellvalue, options, rowObject){
      var checkbox = '<input type="checkbox" class="record-ids selected-record-id" name="record_ids[]" value="'+ cellvalue +'" tabindex="-1" aria-label="Seleziona la riga" />';
      return checkbox;
    }
  };

});

