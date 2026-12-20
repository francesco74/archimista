class IccdTermsOaOgtd < ActiveRecord::Base

  def ogtd_ogtt
    [ogtd, ogtt].reject(&:blank?).join(" / ")
  end

  # alias_attribute vale solo per le colonne da Rails 7.2: ogtd_ogtt è un metodo
  def value
    ogtd_ogtt
  end

end
