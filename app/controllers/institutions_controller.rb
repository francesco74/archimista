class InstitutionsController < ApplicationController
  load_and_authorize_resource

  def current_ability
    if @current_ability.nil?
      if (current_user.is_multi_group_user?())
        if (["show","edit","update","destroy"].include?(params[:action]))
          i = Institution.find(params[:id])
          @current_ability ||= Ability.new(current_user, i.group_id)
        elsif (["list"].include?(params[:action]))
          group_id = str2int(params[:group_id])
          @current_ability ||= Ability.new(current_user, group_id)
        elsif (["index"].include?(params[:action]))
          @current_ability ||= Ability.new(current_user, -1)
        elsif (["new","create"].include?(params[:action]))
          if params[:group_id].present?
            group_id = str2int(params[:group_id])
            @current_ability ||= Ability.new(current_user, group_id)
          end
        end
      end
    end
    if @current_ability.nil?
      @current_ability = super
    end
    return @current_ability
  end

  def index
    terms
    @institutions = Institution.accessible_by(current_ability, :read).with_completeness(params[:completeness]).order(Arel.sql('lower(name)')).page(params[:page])
  end

  def list
    @institutions = Institution.accessible_by(current_ability, :read).select("id, name AS value").
      where(["LOWER(name) LIKE ?", "%#{params[:term]}%"]).
      order('name')

    respond_to do |format|
      format.json { render :json => @institutions.map(&:attributes) }
    end
  end

  def show
    terms
    @institution = Institution.find(params[:id])
  end

  def new
    terms
    @institution = Institution.new

  end

  def edit
    terms
    @institution = Institution.find(params[:id])
  end

  def create
    terms
#    @institution = Institution.new(params[:institution]).tap do |institution|
    @institution = Institution.new(institution_params).tap do |institution|
     institution.created_by = current_user.id
     institution.updated_by = current_user.id
        if current_user.is_multi_group_user?()
          institution.group_id = current_ability.target_group_id
        else
          institution.group_id = current_user.rel_user_groups[0].group_id
        end
    end

    if @institution.save
      if params[:save_and_continue]
        redirect_to(edit_institution_url(@institution), :notice => 'Scheda creata')
      else
        redirect_to(@institution, :notice => 'Scheda creata')
      end
    else
      render :action => "new"
    end
  end

  def update
    @institution = Institution.find(params[:id])

    if @institution.update(institution_params)
      if params[:save_and_continue]
        redirect_to(edit_institution_url(@institution), :notice => 'Scheda aggiornata')
      else
        redirect_to(@institution, :notice => 'Scheda aggiornata')
      end
    else
      render :action => "edit"
    end
  end

  def destroy
    @institution = Institution.find(params[:id])
    @institution.destroy

    redirect_to(institutions_url)
  end

  private

  def institution_params
    without_server_managed(params.require(:institution).permit!)
  end

end

