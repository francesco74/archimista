class UsersController < ApplicationController

  load_and_authorize_resource
  skip_load_and_authorize_resource :only => [ :new ]

  def index
    @users = User.accessible_by(current_ability, :manage).includes(:rel_user_groups).order("rel_user_groups.group_id, username")
    @active_users = @users.select { |u| u.active? }
    @inactive_users = @users.select { |u| u.active? == false }
  end

  # Non c'è una scheda utente (la vista non è mai esistita: /users/:id dava errore):
  # si va alla modifica, se permessa, altrimenti all'elenco.
  def show
    redirect_to(can?(:update, @user) ? edit_user_path(@user) : users_path)
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)

    if @user.save
      redirect_to(users_url, :notice => t('devise.messages.create_ok'))
    else
      render :action => "new"
    end
  end

  def edit
    @user = User.find(params[:id])
  end

  def update
    @user = User.find(params[:id])
    if @user.update(user_params)
      target_url = ""
      @user.rel_user_groups.each do |rug|
        if current_user.is_at_least_admin?(rug.group_id)
          target_url = users_url
        end
      end
      if target_url == "" then target_url = root_url end
      redirect_to(target_url, :notice => t('devise.messages.save_ok'))
    else
      render :action => "edit"
    end
  end

  def toggle_active
    @user = User.find(params[:id])
    @user.toggle!(:active)

    redirect_to(users_url, :notice => t('devise.messages.save_ok'))
  end

  private
    def user_params
      # Prima: permit! (qualsiasi attributo, compresi i ruoli): ogni utente poteva darsi il ruolo
      # di superadmin modificando il proprio profilo. Ora solo i campi del form, e i ruoli
      # secondo le stesse regole del form (vedi rel_user_group_change_allowed?).
      p = params.require(:user).permit(:username, :first_name, :last_name, :qualifier, :email,
                                       :password, :password_confirmation,
                                       :rel_user_groups_attributes => [:id, :group_id, :role, :_destroy])
      if p.key?(:rel_user_groups_attributes)
        target = (@user && @user.persisted?) ? @user : nil
        allowed = {}
        (p[:rel_user_groups_attributes] || {}).each do |key, attrs|
          if (attrs.is_a?(Hash) || attrs.is_a?(ActionController::Parameters)) && rel_user_group_change_allowed?(target, attrs)
            allowed[key] = attrs
          else
            logger.warn "Permessi: #{current_user.username} - modifica ai gruppi dell'utente #{target ? target.id : 'nuovo'} ignorata: #{attrs.inspect}"
          end
        end
        p[:rel_user_groups_attributes] = allowed
      end
      p
    end

    # Stesse regole del form utenti:
    # - nessuno modifica i propri ruoli;
    # - il superadmin assegna qualsiasi ruolo;
    # - l'admin di un gruppo assegna author o admin in quel gruppo, e non tocca i superadmin.
    def rel_user_group_change_allowed?(target, attrs)
      return false if target && target.id == current_user.id
      existing = nil
      if attrs[:id].present?
        return false unless target
        existing = target.rel_user_groups.detect { |r| r.id == attrs[:id].to_i }
        return false unless existing
      end
      group_ids = [existing && existing.group_id, attrs[:group_id].presence && str2int(attrs[:group_id])].compact.uniq
      return false if group_ids.empty? || group_ids.include?(-1)
      return true if superadmin_user?
      return false if existing && existing.role == 'superadmin'
      return false unless group_ids.all? { |g| group_roles[g] == 'admin' }
      return true if %w[1 true].include?(attrs[:_destroy].to_s)
      attrs[:role].blank? || User.filter_roles_for('admin').include?(attrs[:role])
    end

end
