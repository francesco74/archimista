/* Upgrade 2.0.0 inizio */
// This is a manifest file that'll be compiled into application.js, which will include all the files
// listed below.
//
// Any JavaScript/Coffee file within this directory, lib/assets/javascripts, vendor/assets/javascripts,
// or vendor/assets/javascripts of plugins, if any, can be referenced here using a relative path.
//
// It's not advisable to add code directly here, but if you do, it'll appear at the bottom of the
// compiled file.
//
// Read Sprockets README (https://github.com/sstephenson/sprockets#sprockets-directives) for details
// about supported directives.
//
// jQuery 3 dalla gemma jquery-rails (si aggiorna con le gemme). Prima c'erano due jQuery:
// l'1.12.4 della gemma, sostituito subito dopo dall'1.7.1 in vendor/ (vulnerabilità XSS note).
//= require jquery3
//= require jquery.browser-compat
//= require jquery_ujs
//#= require_tree .
// ATTENZIONE: la riga sopra NON è commentata per Sprockets ("//#=" è una direttiva valida):
// tutti i file di questa cartella vengono inclusi qui.

//= require bootstrap.min
//= require jquery-ui-1.13.3.min
//= require jquery.ui.datepicker-it
//= require jquery.cookie
//= require jquery.blockUI
//= require markitup/jquery.markitup
//= require markitup/settings
//= require jquery.magnific-popup-1.2.0.min
//= require provincia
//= require csrf
/* Upgrade 2.0.0 fine */
