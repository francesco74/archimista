class LangsController < ApplicationController

  def index
    @langs = Lang.order("active DESC, code ASC").page(params[:page])
  end

  def show
    @lang = Lang.find(params[:id])
  end

  def new
    @lang = Lang.new
  end

  def edit
    @lang = Lang.find(params[:id])
  end

  def create
    @lang = Lang.new(lang_params)

    if @lang.save
      redirect_to(@lang, :notice => 'Scheda creata')
    else
      render :action => "new"
    end
  end

  def update
    @lang = Lang.find(params[:id])

    if @lang.update(lang_params)
      redirect_to(@lang, :notice => 'Scheda aggiornata')
    else
      render :action => "edit"
    end
  end

  def destroy
    @lang = Lang.find(params[:id])
    @lang.destroy

    redirect_to(langs_url)
  end

  private

  def lang_params
    without_server_managed(params.require(:lang).permit!)
  end

end
