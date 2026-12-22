require 'csv'

class HeadingsController < ApplicationController
  helper_method :sort_column

  load_and_authorize_resource :except => [:ajax_list, :modal_new, :modal_link, :import_csv]

  def current_ability
    if @current_ability.nil?
      if (current_user.is_multi_group_user?())
        # import_csv,modal_new,ajax_list non hanno bisogno di una gestione in current_ability
        if (["show","edit","update","destroy"].include?(params[:action]))
          h = Heading.find(params[:id])
          @current_ability ||= Ability.new(current_user, h.group_id)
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
        elsif (["preview_csv","save_csv"].include?(params[:action]))
          if params[:heading][:group_id].present?
            group_id = str2int(params[:heading][:group_id])
            @current_ability ||= Ability.new(current_user, group_id)
          end
        elsif (["modal_link","modal_create"].include?(params[:action]))
          related_entity_controller = if params["related_entity"].present? then params["related_entity"] else nil end
          related_entity_id = if params["related_entity_id"].present? then params["related_entity_id"] else nil end
          if !related_entity_controller.nil? && !related_entity_id.nil?
            if related_entity_controller == "units"
              group_id = str2int(Fond.find(Unit.find(related_entity_id).fond_id).group_id)
            elsif related_entity_controller == "fonds"
              group_id = str2int(Fond.find(related_entity_id).group_id)
            else
              group_id = nil
            end
            if !group_id.nil?
              @current_ability ||= Ability.new(current_user, group_id)
            end
          end
        elsif (["ajax_link","ajax_remove"].include?(params[:action]))
          if params[:heading_id].present?
            group_id = str2int(Heading.find(params[:heading_id]).group_id)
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
    conditions = params[:view] ? {:heading_type => params[:view].to_s} : ""

    @headings = Heading.list.accessible_by(current_ability, :read).where(conditions).order(sort_column + ' ' + sort_direction).page(params[:page])

    @counts_by_type = Heading.accessible_by(current_ability, :read).group(:heading_type).count("id")

    @units_counts = RelUnitHeading.where({:heading_id => @headings.map(&:id)}).group(:heading_id).count("id")
  end

  def list
    terms
    term = params[:term] || ""

    unless params[:exclude].blank?
      exclude_condition = exclude_ids_condition(params[:exclude])
    end

    @headings = Heading.accessible_by(current_ability, :read).
      where(["(LOWER(heading_type) LIKE :term
                                  OR LOWER(name) LIKE :term
                                  OR LOWER(dates) LIKE :term
                                  OR LOWER(qualifier) LIKE :term)
                                  #{exclude_condition}", {:term => "%#{term}%"}]).order("name")

    ActiveRecord::Base.include_root_in_json = false
    response = @headings.to_json(:methods => [:id, :value], :only => :methods)

    respond_to do |format|
      format.json { render :json => response }
    end
  end

  def show
    terms
    @heading = Heading.find(params[:id])
    @units = Unit.includes(:rel_unit_headings).where("rel_unit_headings.heading_id = #{@heading.id}").references(:rel_unit_headings).page(params[:page])
  end

  def new
    terms
    @heading = Heading.new
  end

  def edit
    terms
    @heading = Heading.find(params[:id])
  end

  def create
    terms
    @heading = Heading.new(heading_params).tap do |heading|
      if current_user.is_multi_group_user?()
        heading.group_id = current_ability.target_group_id
      else
        heading.group_id = current_user.rel_user_groups[0].group_id
      end
    end

    if @heading.save
      redirect_to(headings_url, :notice => 'Lemma creato')
    else
      render :action => "new"
    end
  end

  def modal_new
    terms
    render :partial => 'headings/new_heading', :layout => false
  end

  def modal_link
    terms
    model = safe_model_from_param(params[:related_entity], %w[Fond Unit])
    @entity = model.includes(:headings).find(params[:related_entity_id])
    render :partial => 'headings/link_heading', :object => @entity.heading_ids, :layout => false, :as => "object"
  end

  def modal_create
    @heading = Heading.find_or_initialize(heading_params)

    model = safe_model_from_param(params[:related_entity], %w[Fond Unit])
    @entity = model.find(params[:related_entity_id])
    respond_to do |format|
      if @heading.new_record?
        @entity.headings.create(heading_params)
        format.json { render :json => {:status => "success" }}
      else
        @entity.headings.push(@heading) unless @entity.headings.include? @heading
        format.json { render :json => {:status => "success" }}
      end
    end
  end

  def ajax_list
    model = safe_model_from_param(params[:related_entity], %w[Fond Unit])
    @entity = model.includes(:headings).find(params[:related_entity_id])
    render :partial => 'headings/list_for', :object => @entity.headings, :layout => false, :as => "object"
  end

  def ajax_remove
    @heading = Heading.find(params[:heading_id])
    model = safe_model_from_param(params[:related_entity], %w[Fond Unit])
    @entity = model.find(params[:related_entity_id])
    @entity.headings.delete(@heading)

    respond_to do |format|
      if @entity.save
        format.json { render :json => {:status => "success"} }
      else
        format.json { render :json => {:status => "failure", :msg => 'Rimozione non riuscita'} }
      end
    end
  end

  def ajax_link
    @heading = Heading.find(params[:heading_id])
    model = safe_model_from_param(params[:related_entity], %w[Fond Unit])
    @entity = model.find(params[:related_entity_id])
    @entity.headings.push(@heading) unless @entity.headings.include? @heading
    respond_to do |format|
      format.json { render :json => {:status => "success"} }
    end
  end

  def update
    terms
    @heading = Heading.find(params[:id])

    if @heading.update(heading_params)
      redirect_to(headings_url(:view => @heading.heading_type), :notice => 'Lemma aggiornato')
    else
      render :action => "edit"
    end
  end

  def destroy
    @heading = Heading.find(params[:id])
    @heading.destroy

    redirect_to(headings_url)
  end

  def import_csv
  end

  def preview_csv
    terms

    if params[:upload].present?
      begin
        @csv = CSV.read(params[:upload][:csv].path(), :col_sep => ";", :headers => headers)
        @csv_token = stash_csv_upload(params[:upload][:csv])
      rescue Exception => e
        flash.now[:alert] = "CSV non valido"
        render :action => "import_csv"
      end
    else
      render :action => "import_csv"
    end
  end

  def save_csv
    terms
    csv_path = stashed_csv_path(params[:csv_token])
    if csv_path
      @file = File.new(csv_path, "r")
      @csv = CSV.new(@file, :col_sep => ";", :headers => headers)
      @csv.each do |row|
        @record = Heading.new(
          :heading_type => row[0],
          :name => row[1],
          :dates => row[2],
          :qualifier => row[3],
#          :group_id => current_user.group_id
          :group_id => if current_user.is_multi_group_user?() then current_ability.target_group_id else current_user.rel_user_groups[0].group_id end
        )
        @record.save
      end
      @file.close
      discard_stashed_csv(params[:csv_token])
      redirect_to(headings_url, :notice => "Lemmi importati")
    else
      redirect_to(headings_url, :alert => "Si è verificato un errore durante l'importazione dei lemmi")
    end
  end

  private

  def sort_column
    safe_sort_column(params[:sort], "headings.name")
  end

  def heading_params
    if !params[:group_id].present?
      if current_user.is_multi_group_user?()
        group_id = current_ability.target_group_id
      else
        group_id = current_user.rel_user_groups[0].group_id
      end
      without_server_managed(params.require(:heading).merge(group_id: group_id).permit!)
    else
      without_server_managed(params.require(:heading).permit!)
    end
  end

end
