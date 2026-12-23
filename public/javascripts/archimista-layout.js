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
