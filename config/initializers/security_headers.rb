# Header di sicurezza aggiunti a quelli predefiniti di Rails
# (X-Frame-Options SAMEORIGIN, X-Content-Type-Options nosniff, X-XSS-Protection).
# La CSP non limita gli script inline (l'applicazione ne usa molti): impedisce solo
# l'inclusione in frame di altri siti, i plugin, la modifica di <base> e l'invio di form altrove.
Rails.application.config.action_dispatch.default_headers.merge!(
  'Referrer-Policy' => 'strict-origin-when-cross-origin',
  'Permissions-Policy' => 'camera=(), microphone=(), geolocation=()',
  'Content-Security-Policy' => "frame-ancestors 'self'; object-src 'none'; base-uri 'self'; form-action 'self'"
)

# public/downloads, public/imports e public/exports contengono report, export e file importati:
# l'applicazione li consegna solo tramite le azioni download (con login), ma Rails li servirebbe
# anche come file statici a chiunque conosca il nome (sono timestamp). Questo middleware,
# messo prima di tutti gli altri, risponde 404 se l'URL corrisponde a un file di quelle cartelle.
# Le rotte dell'applicazione (/imports/new, /exports/...) non sono file e passano.
class BlockPrivatePublicFiles
  PRIVATE_DIRS = %w[downloads imports exports].freeze

  def initialize(app)
    @app = app
    @public = File.expand_path(Rails.public_path.to_s)
  end

  def call(env)
    private_file?(env['PATH_INFO']) ? [404, { 'Content-Type' => 'text/plain' }, ['Not Found']] : @app.call(env)
  end

  private

  def private_file?(path_info)
    path = Rack::Utils.clean_path_info(Rack::Utils.unescape(path_info.to_s))
    first = path.split('/').reject(&:empty?).first.to_s
    return false unless PRIVATE_DIRS.include?(first.downcase)
    full = File.expand_path(File.join(@public, path))
    # Come ActionDispatch::Static: il file, oppure .html / index.html; le directory non sono elencate
    [full, "#{full}.html", File.join(full, 'index.html'), "#{full}.gz"].any? { |f| File.file?(f) }
  rescue ArgumentError
    true
  end
end

Rails.application.config.middleware.insert_before 0, BlockPrivatePublicFiles
