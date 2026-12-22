class PlacesController < ApplicationController

  def index
    @places = Place.where("qualifier = 'comune'").order("display_name").page(params[:page])
  end
  def cities
    term = params[:term] || ""
    @places = Place.search(term, 'display_name').by_qualifier('comune').list('display_name')
    respond_to do |format|
      format.json { render :json => @places.map(&:attributes) }
    end
  end

  def countries
    term = params[:term] || ""
    @places = Place.search(term, 'name').by_qualifier('nazione').list('name')
    respond_to do |format|
      format.json { render :json => @places.map(&:attributes) }
    end
  end

  def show
    @place = Place.find(params[:id])
  end

  def new
    @place = Place.new
  end

  def edit
    @place = Place.find(params[:id])
  end

  def create
    @place = Place.new(place_params)

    if @place.save
      redirect_to(@place, :notice => 'Scheda creata')
    else
      render :action => "new"
    end
  end

  def update
    @place = Place.find(params[:id])

    if @place.update(place_params)
      redirect_to(@place, :notice => 'Scheda aggiornata')
    else
      render :action => "edit"
    end
  end

  def destroy
    @place = Place.find(params[:id])
    @place.destroy

    redirect_to(places_url)
  end

  private

  def place_params
    without_server_managed(params.require(:place).permit!)
  end

end
