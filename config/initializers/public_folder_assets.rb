# Molti JavaScript e CSS dell'applicazione stanno in public/javascripts e public/stylesheets,
# non nell'asset pipeline. Sprockets li trova comunque, ma a ogni pagina scrive un avviso di
# deprecazione per ciascuno. Qui gli asset che la pipeline non conosce sono serviti
# direttamente da public/ (come prima), senza avviso.
#
# Al loro indirizzo si aggiunge "?v=" con un'impronta del contenuto: quando un file cambia
# (aggiornamento dell'applicazione) cambia anche l'indirizzo, e i browser non usano la copia
# vecchia rimasta in cache. Senza, dopo un aggiornamento si potevano avere insieme
# application.js nuovo e global.js vecchio (errori JavaScript fino alla scadenza della cache).
module PublicFolderAssets
  @versions = {}

  def self.versioned(url)
    return url if url.include?("?") || url.match?(%r{\A(?:[a-z]+:)?//}i)
    file = Rails.public_path.join(url.delete_prefix("/"))
    version = if Rails.configuration.cache_classes
                @versions[file.to_s] ||= digest(file)
              else
                digest(file)
              end
    version ? "#{url}?v=#{version}" : url
  end

  def self.digest(file)
    Digest::SHA256.file(file).hexdigest[0, 10] if file.file?
  end

  def compute_asset_path(path, options = {})
    if !options[:skip_pipeline] && respond_to?(:public_compute_asset_path, true) &&
       !resolve_asset_path(path, options[:debug])
      return PublicFolderAssets.versioned(public_compute_asset_path(path, options))
    end
    super
  end
end

ActiveSupport.on_load(:action_view) { prepend PublicFolderAssets }
