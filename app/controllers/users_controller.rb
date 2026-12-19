class UsersController < ApplicationController

  load_and_authorize_resource
# Upgrade 2.2.0 inizio
  skip_load_and_authorize_resource :only => [ :new ]
# Upgrade 2.2.0 fine

  def index
# Upgrade 2.0.0 inizio
#    @users = User.accessible_by(current_ability, :manage).all(:order => "group_id, username", :include => :group)
# Upgrade 2.2.0 inizio
#    @users = User.accessible_by(current_ability, :manage).includes(:group).order("group_id, username")
    @users = User.accessible_by(current_ability, :manage).includes(:rel_user_groups).order("rel_user_groups.group_id, username")
# Upgrade 2.2.0 fine
# Upgrade 2.0.0 fine
    @active_users = @users.select { |u| u.active? }
    @inactive_users = @users.select { |u| u.active? == false }
  end

  def show
    @user = User.find(params[:id])
  end

  def new
    @user = User.new
  end

  def create
# Upgrade 2.0.0 inizio Strong parameters
#    @user = User.new(params[:user])
    @user = User.new(user_params)
# Upgrade 2.0.0 fine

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
# Upgrade 2.0.0 inizio Strong parameters
=begin
    @user = User.find(params[:id])
    if @user.update_attributes(params[:user])
      if current_user.is_at_least_admin?
        redirect_to(users_url, :notice => t('devise.messages.save_ok'))
      else
        redirect_to(root_url, :notice => t('devise.messages.save_ok'))
      end
    else
      render :action => "edit"
    end
=end
#    @user.update(user_params)
    @user = User.find(params[:id])
    if @user.update_attributes(user_params)
# Upgrade 2.2.0 inizio
=begin
      if current_user.is_at_least_admin?
        redirect_to(users_url, :notice => t('devise.messages.save_ok'))
      else
        redirect_to(root_url, :notice => t('devise.messages.save_ok'))
      end
=end
      target_url = ""
      @user.rel_user_groups.each do |rug|
        if current_user.is_at_least_admin?(rug.group_id)
          target_url = users_url
        end
      end
      if target_url == "" then target_url = root_url end
      redirect_to(target_url, :notice => t('devise.messages.save_ok'))
# Upgrade 2.2.0 fine
    else
      render :action => "edit"
    end
# Upgrade 2.0.0 fine
  end

  def toggle_active
    @user = User.find(params[:id])
    @user.toggle!(:active)

    redirect_to(users_url, :notice => t('devise.messages.save_ok'))
  end

# Upgrade 2.0.0 inizio Strong parameters
  private
    def user_params
# Upgrade 2.2.0 inizio
=begin
      wrk_params = params.dup
      rugas = wrk_params[:user][:rel_user_groups_attributes]
      wrk_params[:user].delete :rel_user_groups_attributes

      idx = 0
      rugas_new = {}
      rugas.each do |ruga|
        if str2int(ruga[1][:id]) > 0
          rugas_new = rugas_new.merge!({"#{idx}" => ruga[1]})
          idx = idx + 1
        end
      end
      wrk_params[:user].merge!(:rel_user_groups_attributes => rugas_new)
      params = wrk_params
=end
# Upgrade 2.2.0 fine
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
# Upgrade 2.0.0 fine

end
