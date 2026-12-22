class EditorsController < ApplicationController
  load_and_authorize_resource

  def current_ability
    if @current_ability.nil?
      if (current_user.is_multi_group_user?())
        if (["show","edit","update","destroy"].include?(params[:action]))
          e = Editor.find(params[:id])
          @current_ability ||= Ability.new(current_user, e.group_id)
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
        elsif (["modal_new","modal_create"].include?(params[:action]))
          group_id = str2int(params[:group_id])
          @current_ability ||= Ability.new(current_user, group_id)
        end
      end
    end
    if @current_ability.nil?
      @current_ability = super
    end
    return @current_ability
  end

  def index
    @editors = Editor.accessible_by(current_ability, :read).order('last_name, first_name').page(params[:page])
  end

  def show
    @editor = Editor.find(params[:id])
  end

  def new
    @editor = Editor.new
  end

  def edit
    @editor = Editor.find(params[:id])
  end

  def create
#    @editor = Editor.new(params[:editor]).tap do |editor|
    @editor = Editor.new(editor_params).tap do |editor|
      editor.created_by = current_user.id
      editor.updated_by = current_user.id
        if current_user.is_multi_group_user?()
          editor.group_id = current_ability.target_group_id
        else
          editor.group_id = current_user.rel_user_groups[0].group_id
        end
    end

    if @editor.save
      redirect_to(editors_url, :notice => 'Scheda creata')
    else
      render :action => "new"
    end
  end

  def update
    @editor = Editor.find(params[:id])
    if @editor.update(editor_params)
      redirect_to(editors_url, :notice => 'Scheda aggiornata')
    else
      render :action => "edit"
    end
  end

  def destroy
    @editor = Editor.find(params[:id])
    @editor.destroy

    redirect_to(editors_url)
  end

  def modal_new
    render :partial => 'editors/new_editor', :layout => false
  end

  def modal_create
#    @editor = Editor.new(params[:editor]).tap do |editor|
    @editor = Editor.new(editor_params).tap do |editor|
      editor.created_by = current_user.id
      editor.updated_by = current_user.id
        if current_user.is_multi_group_user?()
          editor.group_id = current_ability.target_group_id
        else
          editor.group_id = current_user.rel_user_groups[0].group_id
        end

    end
    respond_to do |format|
      if @editor.save
        format.json { render :json => {:status => "success", :msg => "Scheda creata"} }
      else
        format.json { render :json => {:status => "failure", :msg => "Scheda non valida oppure già presente"} }
      end
    end
  end

  def list
    term = params[:term] || ""
    term = term.downcase

    @fonds = Editor.accessible_by(current_ability, :read).
      select("id, first_name, last_name").
      where(["LOWER(first_name) LIKE :term OR LOWER(last_name) LIKE :term", {:term => "%#{term}%"}]).
      order("first_name, last_name").limit(10)

    ActiveRecord::Base.include_root_in_json = false
    response = @fonds.to_json(:methods => [:id, :value], :only => :methods)

    respond_to do |format|
      format.json { render :json => response }
    end
  end

  def editor_params
    without_server_managed(params.require(:editor).permit!)
  end

end
