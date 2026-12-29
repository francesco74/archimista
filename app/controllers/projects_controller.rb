class ProjectsController < ApplicationController
  include FondsHelper
  load_and_authorize_resource
  skip_load_and_authorize_resource :only => [ :list ]

  def current_ability
    if @current_ability.nil?
      if (current_user.is_multi_group_user?())
        if (["show","edit","update","destroy"].include?(params[:action]))
          p = Project.find(params[:id])
          @current_ability ||= Ability.new(current_user, p.group_id)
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
    @projects = Project.search(params[:q],params[:qpt],params[:qps]).with_completeness(params[:completeness]).accessible_by(current_ability, :read).order("name").page(params[:page])
  end

  def list
    search_param  = [params[:term], params[:q]].find(&:present?)
    projects      = Project.accessible_by(current_ability, :read).autocomplete_list(search_param)

    respond_to do |format|
      format.json { render :json => projects.map(&:attributes) }
    end
  end

  def show
    @project = Project.find(params[:id])
  end

  def new
    @project = Project.new
    terms
    setup_relation_collections
  end

  def edit
    @project = Project.find(params[:id])
    terms
    setup_relation_collections
  end

  def create
#    @project = Project.new(params[:project]).tap do |project|
    @project = Project.new(project_params).tap do |project|
      project.created_by = current_user.id
      project.updated_by = current_user.id
        if current_user.is_multi_group_user?()
          project.group_id = current_ability.target_group_id
        else
          project.group_id = current_user.rel_user_groups[0].group_id
        end
    end
    @project.save
    setup_relation_collections

    if @project.valid?
      if params[:save_and_continue]
        redirect_to(edit_project_url(@project), :notice => 'Scheda creata')
      else
        redirect_to(@project, :notice => 'Scheda creata')
      end
    else
      terms
      render :action => "new"
    end
  end

  def update
    @project = Project.find(params[:id]).tap {|project| project.updated_by = current_user.id}
    @project.update(project_params)
    setup_relation_collections

    if @project.valid?
      if params[:save_and_continue]
        redirect_to(edit_project_url(@project), :notice => 'Scheda aggiornata')
      else
        redirect_to(@project, :notice => 'Scheda aggiornata')
      end
    else
      terms
      render :action => "edit"
    end
  end

  def destroy
    @project = Project.find(params[:id])
    @project.destroy

    redirect_to(projects_url, :notice => 'Scheda eliminata')
  end

# Aggiunte azioni di pubblicazione e rimozione pubblicazione a cascata progetto/fondi/unità/oggetti
  def publish
    @project = Project.find(params[:id])
    @project.update_attribute(:published, true)
    @related_fonds = RelProjectFond.where(project_id: params[:id])
    if @related_fonds.empty?
      redirect_to(projects_url, :notice => 'Scheda aggiornata')
    else
      @related_fonds.each do |rel_fond|
        publish_fond(rel_fond.fond_id)
      end
      redirect_to(projects_url, :notice => 'Scheda aggiornata')
    end
    
  end

  def unpublish
    @project = Project.find(params[:id])
    @project.update_attribute(:published, false)
    @related_fonds = RelProjectFond.where(project_id: params[:id])
    if @related_fonds.empty?
      redirect_to(projects_url, :notice => 'Scheda aggiornata')
    else
      @related_fonds.each do |rel_fond|
        unpublish_fond(rel_fond.fond_id)
      end
      redirect_to(projects_url, :notice => 'Scheda aggiornata')
    end
  end

  private

  def setup_relation_collections
    return unless @project
    relation_collections  :related => "fonds", :through => "rel_project_fonds",
      :available => Fond.accessible_by(current_ability, :read).roots.active.count('id'),
      :suggested => Proc.new{
      Fond.roots.active.select('id, name').order("name")
    }
  end

  def project_params
    without_server_managed(params.require(:project).permit!)
  end

end

