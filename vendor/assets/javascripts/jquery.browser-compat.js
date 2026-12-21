/*
 * Compatibilità per i plugin vecchi (jsTree 1.0-rc3, jqGrid 4.3, blockUI) con jQuery 3:
 * $.browser (tolto in jQuery 1.9) e gli alias .andSelf()/.size()/.unload() (tolti in jQuery 3).
 * Solo questo: le altre funzioni rimosse non servono (verificato con jQuery Migrate).
 */
(function ($) {
  // jsTree 1.0-rc3 usa anche .andSelf() e .size(), tolti in jQuery 3: semplici alias
  if (!$.fn.andSelf) { $.fn.andSelf = $.fn.addBack; }
  if (!$.fn.size) { $.fn.size = function () { return this.length; }; }
  // jqGrid 4.3: $(window).unload(fn), tolto in jQuery 3
  if (!$.fn.unload) { $.fn.unload = function (fn) { return this.on('unload', fn); }; }
  if ($.browser) { return; }
  var ua = navigator.userAgent.toLowerCase();
  var match = /(edg)[ \/]([\w.]+)/.exec(ua) || /(chrome)[ \/]([\w.]+)/.exec(ua) ||
              /(webkit)[ \/]([\w.]+)/.exec(ua) || /(opera)(?:.*version|)[ \/]([\w.]+)/.exec(ua) ||
              /(msie) ([\w.]+)/.exec(ua) || /(trident).*rv:([\w.]+)/.exec(ua) ||
              (ua.indexOf("compatible") < 0 && /(mozilla)(?:.*? rv:([\w.]+)|)/.exec(ua)) || [];
  var browser = {};
  if (match[1]) { browser[match[1]] = true; browser.version = match[2] || "0"; }
  if (browser.chrome || browser.edg) { browser.webkit = true; }
  else if (browser.webkit) { browser.safari = true; }
  $.browser = browser;
})(jQuery);
