class DocumentFormsController < ApplicationController
  helper_method :sort_column
  load_and_authorize_resource

  def current_ability
    if @current_ability.nil?
      if (current_user.is_multi_group_user?())
        if (["show","edit","update","destroy"].include?(params[:action]))
          d = DocumentForm.find(params[:id])
          @current_ability ||= Ability.new(current_user, d.group_id)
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
    @document_forms = DocumentForm.list.with_completeness(params[:completeness]).accessible_by(current_ability, :read).order(sort_column + ' ' + sort_direction).page(params[:page])
  end

  def list
    search_param  = [params[:term], params[:q]].find(&:present?)
    document_forms  = DocumentForm.accessible_by(current_ability, :read).autocomplete_list(search_param)

    respond_to do |format|
      format.json { render :json => document_forms.map(&:attributes) }
    end
  end

  def show
    terms
    @document_form = DocumentForm.find(params[:id])
  end

  def new
    terms
    @document_form = DocumentForm.new

  end

  def edit
    terms
    @document_form = DocumentForm.find(params[:id])
  end

  def create
    terms
#    @document_form = DocumentForm.new(params[:document_form]).tap do |document_form|
    @document_form = DocumentForm.new(document_form_params).tap do |document_form|
      document_form.created_by = current_user.id
      document_form.updated_by = current_user.id
      if current_user.is_multi_group_user?()
        document_form.group_id = current_ability.target_group_id
      else
        document_form.group_id = current_user.rel_user_groups[0].group_id
      end
    end
    if @document_form.save
      if params[:save_and_continue]
        redirect_to(edit_document_form_url(@document_form), :notice => 'Scheda creata')
      else
        redirect_to(@document_form, :notice => 'Scheda creata')
      end
    else
      render :action => "new"
    end
  end

  def update
    @document_form = DocumentForm.find(params[:id])

    if @document_form.update(document_form_params)
      if params[:save_and_continue]
        redirect_to(edit_document_form_url(@document_form), :notice => 'Scheda aggiornata')
      else
        redirect_to(@document_form, :notice => 'Scheda aggiornata')
      end
    else
      render :action => "edit"
    end
  end

  def destroy
    @document_form = DocumentForm.find(params[:id])
    @document_form.destroy

    redirect_to(document_forms_url)
  end

  private

  def sort_column
    safe_sort_column(params[:sort], "document_forms.name")
  end

  def document_form_params
    without_server_managed(params.require(:document_form).permit!)
  end

end

