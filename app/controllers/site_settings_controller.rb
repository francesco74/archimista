# "Sito pubblico": logo e testi dell'intestazione di ArchiVista. Solo superadmin
# (le regole di Ability danno SiteSetting solo con "can :manage, :all").
class SiteSettingsController < ApplicationController
  before_action { authorize! :manage, SiteSetting }

  def edit
    @site_setting = SiteSetting.instance
  end

  def update
    @site_setting = SiteSetting.instance
    @site_setting.assign_attributes(prv_site_setting_params)
    @site_setting.updated_by = current_user.id
    if @site_setting.logo.dirty? && !IM_ENABLED
      @site_setting.errors.add(:logo, "non può essere caricato: ImageMagick non è disponibile")
      render :edit, :status => :unprocessable_entity
    elsif @site_setting.save
      redirect_to edit_site_setting_path, :notice => "Impostazioni del sito pubblico salvate"
    else
      render :edit, :status => :unprocessable_entity
    end
  end

  private

  def prv_site_setting_params
    params.require(:site_setting).permit(:owner_name, :owner_url, :tagline, :logo, :remove_logo,
      :carousel_autoplay, :carousel_interval)
  end
end
