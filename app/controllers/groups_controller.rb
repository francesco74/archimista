class GroupsController < ApplicationController
  helper_method :sort_column

  load_and_authorize_resource

  def index

    @groups = Group.accessible_by(current_ability, :manage).order(Arel.sql(lower_sort_column + ' ' + sort_direction))
    @assets = DigitalObject.group("group_id").sum(:asset_file_size)
  end

  # Non c'è una scheda gruppo (la vista non è mai esistita: /groups/:id dava errore):
  # si va alla modifica, se permessa, altrimenti all'elenco.
  def show
    redirect_to(can?(:update, @group) ? edit_group_path(@group) : groups_path)
  end

  def new
    @group = Group.new
  end

  def create
    @group = Group.new(group_params)

    if @group.save
      redirect_to(groups_url, :notice => "Creato il gruppo: #{@group.name}")
    else
      render :action => "new"
    end
  end

  def edit
    @group = Group.find(params[:id])
  end

  def update
    @group = Group.find(params[:id])

    if @group.update(group_params)
      redirect_to(groups_url, :notice => "Gruppo aggiornato.")
    else
      render :action => "edit"
    end
  end

  def destroy
    @group = Group.find(params[:id])
    if @group.destroy
      redirect_to(groups_url, :notice => "Eliminato il gruppo: #{@group.name}")
    else
      redirect_to(groups_url, :alert => "Il gruppo #{@group.name} ha ancora utenti associati: non è stato eliminato")
    end
  end

  private

  def sort_column
    safe_sort_column(params[:sort], "created_at")
  end

  def group_params
    without_server_managed(params.require(:group).permit!)
  end

end
