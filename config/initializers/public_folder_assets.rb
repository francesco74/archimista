# Molti JavaScript e CSS dell'applicazione stanno in public/javascripts e public/stylesheets,
# non nell'asset pipeline. Sprockets li trova comunque, ma a ogni pagina scrive un avviso di
# deprecazione per ciascuno. Qui gli asset che la pipeline non conosce sono serviti
# direttamente da public/ (come prima), senza avviso.
module PublicFolderAssets
  def compute_asset_path(path, options = {})
    if !options[:skip_pipeline] && respond_to?(:public_compute_asset_path, true) &&
       !resolve_asset_path(path, options[:debug])
      return public_compute_asset_path(path, options)
    end
    super
  end
end

ActiveSupport.on_load(:action_view) { prepend PublicFolderAssets }
