# Vista per generare gli XML di export (EAD, ICAR, SAN) dai template .xml.builder di una cartella.
#
# Prima: ExporterView.new(cartella) e render(:file => "nome.xml.builder") con percorso relativo.
# Rails 6.1 non accetta più render file: relativo (e il costruttore con i soli percorsi è
# deprecato): qui render(:file => ...) diventa render(:template => "nome", formato xml).
module ExporterView
  def self.new(dir)
    view = ActionView::Base.with_empty_template_cache.with_view_paths([dir.to_s])
    view.extend(FileRender)
    view
  end

  module FileRender
    # Cartella dei template di export dei singoli record, usata dai template stessi
    # (prima definita con "def" dentro icar-import.xml.builder).
    def views_path(record)
      Rails.root.join("lib/exporter/views", record.to_s).to_s
    end

    def render(options = {}, locals = {}, &block)
      if options.is_a?(Hash) && options.key?(:file)
        name = File.basename(options[:file].to_s).sub(/\.builder\z/, '').sub(/\.xml\z/, '')
        options = options.reject { |k, _| k == :file }.merge(:template => name, :formats => [:xml], :handlers => [:builder])
      elsif options.is_a?(Hash) && options[:partial].to_s =~ /\.xml(\.builder)?\z/
        # render(:partial => "nome.xml"): il formato nel nome è deprecato da Rails 6.1
        options = options.merge(:partial => options[:partial].to_s.sub(/\.xml(\.builder)?\z/, ''), :formats => [:xml])
      end
      super(options, locals, &block)
    end
  end
end
