class ApplicationController < ActionController::Base
  helper :all # Include all helpers, all the time
  helper_method :sort_direction # Make the method available to the view
  # Protezione CSRF (prima era disattivata). Le richieste senza token valido vengono rifiutate.
  # Solo in emergenza, se qualche funzione non invia il token: CSRF_MODE=log registra
  # l'errore nel log senza bloccare, in attesa della correzione.
  # prepend: il controllo deve precedere quelli di Devise, che autenticano già in require_no_authentication
  protect_from_forgery with: :exception, prepend: true

  before_action :authenticate_user!
  # per la cronologia delle modifiche (RecordChange)
  before_action { Current.user = current_user; Current.request_id = request.request_id }
  # Dopo l'autenticazione: gruppo dei record indicati nei parametri (vedi concerns/group_access.rb)
  include GroupAccess
  include EditConflicts
  layout :layout_by_resource

  rescue_from CanCan::AccessDenied do |exception|
    redirect_to(root_url, :alert => t('access_denied'))
  end

  # Token CSRF mancante o scaduto (es. pagina aperta da molto tempo): invece della pagina
  # di errore si torna alla pagina precedente o al login con un messaggio.
  rescue_from ActionController::InvalidAuthenticityToken do |exception|
    logger.warn "CSRF: token non valido per #{request.method} #{request.path}"
    if request.xhr? || request.format.json?
      head :unprocessable_entity
    else
      # warden.authenticated? legge solo la sessione: user_signed_in? qui eseguirebbe il login
      # con i parametri del form (Devise), annullando il blocco della richiesta.
      redirect_to (warden.authenticated?(:user) ? (request.referer || root_url) : new_user_session_url),
                  :alert => "Sessione scaduta o richiesta non valida: riprova."
    end
  end

  def current_ability
    if (current_user.is_multi_group_user?())
      @current_ability ||= Ability.new(current_user, -1)
    else
      @current_ability ||= Ability.new(current_user, current_user.rel_user_groups[0].group_id)
    end
    return @current_ability
  end

  def str2int(svalue, ivalue_default=-1)
    begin
      ivalue = Integer(svalue)
    rescue
      ivalue = ivalue_default
    end
    return ivalue
  end

  protected

  def handle_unverified_request
    if ENV['CSRF_MODE'] == 'log'
      logger.warn "CSRF (solo log): token non valido per #{request.method} #{request.path}"
    else
      super
    end
  end

  public

  # --- Sicurezza: valori della richiesta che finiscono in SQL o in percorsi di file ---
  # Nome di colonna per ORDER BY: solo "colonna" o "tabella.colonna".
  def safe_sort_column(value, default)
    value.to_s =~ /\A[a-z_]+(\.[a-z_]+)?\z/i ? value.to_s : default
  end

  def safe_sort_direction(value, default = "asc")
    %w[asc desc].include?(value.to_s.downcase) ? value.to_s.downcase : default
  end

  # Elenco di id interi (array o stringa separata da virgole); scarta il resto.
  # Campi che assegna il server (autore e data della scheda, origine dei dati):
  # i form li accettavano con permit! e una richiesta modificata poteva falsificarli.
  SERVER_MANAGED_ATTRIBUTES = %w[created_by updated_by created_at updated_at db_source].freeze

  # Parametri di un form accettati con permit! (i form hanno molti campi annidati), senza
  # i campi del server e, al primo livello, senza l'id del record. Gruppo, complesso e
  # altri riferimenti sono controllati da GroupAccess.
  def without_server_managed(attrs, top_level = true)
    attrs = attrs.to_h if attrs.is_a?(ActionController::Parameters)
    case attrs
    when Hash
      attrs = attrs.with_indifferent_access
      drop = top_level ? SERVER_MANAGED_ATTRIBUTES + ['id'] : SERVER_MANAGED_ATTRIBUTES
      attrs.each_with_object(ActiveSupport::HashWithIndifferentAccess.new) do |(k, v), h|
        h[k] = without_server_managed(v, false) unless drop.include?(k.to_s)
      end
    when Array
      attrs.map { |v| without_server_managed(v, false) }
    else
      attrs
    end
  end

  # Import CSV di voci d'indice e schede anagrafiche: anteprima e conferma sono due richieste.
  # Prima la conferma riceveva in un campo nascosto il percorso del file da leggere: si poteva
  # indicare qualsiasi file del server (anche /proc/self/environ, con chiavi e password).
  # Ora il file caricato è copiato in tmp/csv_imports con un nome casuale, valido solo per
  # la sessione che l'ha caricato.
  CSV_IMPORT_DIR = Rails.root.join('tmp', 'csv_imports')
  CSV_IMPORT_TOKEN = /\A\h{32}\z/

  def stash_csv_upload(upload)
    FileUtils.mkdir_p(CSV_IMPORT_DIR)
    Dir.glob(CSV_IMPORT_DIR.join('*.csv')).each { |f| File.delete(f) if File.mtime(f) < 1.day.ago rescue nil }
    token = SecureRandom.hex(16)
    FileUtils.cp(upload.path, CSV_IMPORT_DIR.join("#{token}.csv"))
    session[:csv_imports] = (Array(session[:csv_imports]) + [token]).last(5)
    token
  end

  # Percorso del CSV caricato da questa sessione, o nil.
  def stashed_csv_path(token)
    token = token.to_s
    return nil unless CSV_IMPORT_TOKEN.match?(token) && Array(session[:csv_imports]).include?(token)
    path = CSV_IMPORT_DIR.join("#{token}.csv").to_s
    File.file?(path) ? path : nil
  end

  def discard_stashed_csv(token)
    path = stashed_csv_path(token)
    File.delete(path) if path
    session[:csv_imports] = Array(session[:csv_imports]) - [token.to_s]
  end

  def safe_id_list(values)
    Array(values).flat_map { |v| v.to_s.split(',') }.map { |v| Integer(v.strip, 10) rescue nil }.compact
  end

  # Condizione " AND id NOT IN (...)" per gli autocompletamenti, solo con id interi.
  def exclude_ids_condition(values)
    ids = safe_id_list(values)
    ids.empty? ? "" : " AND id NOT IN (#{ids.join(',')})"
  end

  # Modello indicato da un parametro (es. related_entity): solo tra quelli ammessi.
  def safe_model_from_param(value, allowed)
    name = value.to_s.singularize.camelize
    raise ActiveRecord::RecordNotFound, "Entità non ammessa" unless allowed.include?(name)
    name.constantize
  end

  # File in public/downloads: solo il nome, niente percorsi (evita ../../config/...).
  def safe_download_path(name)
    dir = File.join(Rails.root.to_s, 'public', 'downloads')
    path = File.expand_path(File.basename(name.to_s), dir)
    (path.start_with?(dir + File::SEPARATOR) && File.file?(path)) ? path : nil
  end

  # Comandi rake costruiti dal codice (export batch): eseguiti senza shell. Prima system("...")
  # con gli id della richiesta dentro la stringa: chiunque fosse autenticato poteva eseguire
  # comandi sul server. Gli id vanno comunque passati da sql_int / sql_id_list.
  def run_rake_command(command)
    require 'shellwords'
    logger.info "Esecuzione rake task: #{command}"
    system(*Shellwords.split(command))
  end

  # Id intero per le query dei task rake (solleva ArgumentError se non lo è).
  def sql_int(value)
    Integer(value.to_s, 10).to_s
  end

  # "(1\,2\,3)" per le query dei task rake (la virgola separa gli argomenti di rake).
  def sql_id_list(values)
    ids = safe_id_list(values)
    raise ArgumentError, "Nessun id valido" if ids.empty?
    "(" + ids.join("\\,") + ")"
  end

  # Suffisso dei file generati in public/downloads: data e ora più una parte casuale,
  # perché il nome non si possa indovinare (il download è per nome file).
  def download_suffix
    "#{Time.now.strftime('%Y%m%d%H%M%S')}-#{SecureRandom.hex(8)}"
  end

  # Sortable Columns
  def sort_direction
    %w[asc desc].include?(params[:direction]) ? params[:direction] : "asc"
  end

  def lower_sort_column
    ["created_at", "updated_at"].any? { |c| sort_column.include?(c) } ? sort_column : "lower(#{sort_column})"
  end

  def terms
    @terms = Term.for_select_options
  end

  def iccd_terms
    @iccd_terms = IccdTerm.joins(:iccd_vocabulary).
      select("iccd_terms.*, iccd_vocabularies.name AS vocabulary_name").
      order("iccd_vocabularies.name, iccd_terms.position")
  end

  def sc2_terms
    @sc2_terms = Sc2Term.joins(:sc2_vocabulary).
      select("sc2_terms.*, sc2_vocabularies.name AS vocabulary_name").
      order("sc2_vocabularies.name, sc2_terms.position")
  end

  def langs
    @langs = Lang.where(active: true).order("active DESC, it_name ASC")
  end

  private

  def layout_by_resource
    if devise_controller? && controller_name == "sessions"
      "login"
    else
      "application"
    end
  end

  # Options: if @fond has_many :creators through :rel_creator_fonds...
  # - :for is the current_object, for example @fond (optional)
  # - :related the target association, ex. :creators (required)
  # - :through is the linking association, ex. :rel_creator_fonds (required)
  # - :available is the available target size, ex. @available_creators
  #   optional, if not provide will be automatically computed, as Creator.count('id')
  # - :suggested is a proc that defines the collection of possible related objects;
  #   this colleciton will be presented for rapid choice (optional);
  #   the block (and then the query), will be executed only if the available target size
  #   is greater than the threshold value;
  #   example: Proc.new{ Creator.all(:select => "id, name", :order => "name") }
  # - :threshold is the maximum size that will be allowed for the collection of
  #   suggested elements, (optional, default 5)
  # - :if is an additional condition (intended as boolean value) that will be checked together with the threshold
  #
  # Given the options, the method will then define the following instance variables
  # - @fond
  # - @rel_creator_fonds
  # - @available_creators
  # - @creators_threshold
  # - @suggested_creators (only if a proc is given as :suggested, and the conditions are met)
  def relation_collections(opts={})
    current_object  = opts[:for]       # => @fond
    related         = opts[:related]   # => :creators
    through         = opts[:through]   # => :rel_creator_fonds
    suggested       = opts[:suggested] # => a block containing a query
    threshold       = opts[:threshold] || 5
    available       = opts[:available]
    conditions      = opts.key?(:if) ? opts[:if] : true

    # @fond
    current_object ||= instance_variable_get("@#{controller_name.classify.underscore}".to_sym)
    # @rel_creator_fonds = @fond.sorted_rel_creator_fonds
    instance_variable_set("@#{through}".to_sym, current_object.send("sorted_#{through}"))
    # @creators_threshold = 5
    instance_variable_set("@#{related}_threshold", threshold)
    # @available_creators   = Creator.count('id') // fixed, warning: the process is different from ather variables
    available = instance_variable_set("@available_#{related}", (available || related.classify.constantize.accessible_by(current_ability, :read).count('id')))
    # @suggested_creators
    if suggested && available <= threshold && conditions
      instance_variable_set("@suggested_#{related}", suggested.call)
    end
  end

# Overwriting the sign_out redirect path method
  def after_sign_out_path_for(resource_or_scope)
    new_user_session_path
  end

end


