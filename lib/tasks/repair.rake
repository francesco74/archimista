namespace :repair do

  desc "Clear the relations of non-root fonds specific to root fonds"
  task :fonds_relations => :environment do
    @non_root_fonds = Fond.all(:conditions => "ancestry_depth > 0", :order => :ancestry)

    @non_root_fonds.each do |fond|
      puts "#{fond.id.to_s.rjust(5)} => #{fond.name}"
      fond.rel_custodian_fonds.clear
      fond.rel_project_fonds.clear
    end
  end

  desc "Clear the relations where foreign keys are NULL"
  task :null_relations => :environment do
    tables = {
      "rel_creator_creators" => ["creator_id", "related_creator_id"],
      "rel_creator_fonds" => ["creator_id", "fond_id"],
      "rel_creator_institutions" => ["creator_id", "institution_id"],
      "rel_creator_sources" => ["creator_id", "source_id"],
      "rel_custodian_fonds" => ["custodian_id", "fond_id"],
      "rel_custodian_sources" => ["custodian_id", "source_id"],
      "rel_fond_document_forms" => ["fond_id", "document_form_id"],
      "rel_fond_headings" => ["fond_id", "heading_id"],
      "rel_fond_sources" => ["fond_id", "source_id"],
      "rel_project_fonds" => ["project_id", "fond_id"],
      "rel_unit_headings" => ["unit_id", "heading_id"],
      "rel_unit_sources" => ["unit_id", "source_id"],
	  "rel_unit_anagraphics" => ["unit_id", "anagraphic_id"]
    }

    tables.each do |table, foreign_keys|
      puts "- #{table}"
      table.classify.constantize.where("#{foreign_keys[0]} IS NULL OR #{foreign_keys[1]} IS NULL").delete_all
    end
  end

  desc "Righe rimaste senza la loro unità: le conta; con ESEGUI=si le cancella (OGGETTI_DIGITALI=si: anche gli oggetti digitali e i loro file)"
  task :orphans => :environment do
    cleaner         = OrphanCleaner.new
    run             = ENV['ESEGUI'] == 'si'
    digital_objects = ENV['OGGETTI_DIGITALI'] == 'si'
    print_counts    = lambda do |counts|
      counts.each { |model, n| puts "#{n.to_s.rjust(8)}  #{model.table_name}" }
      puts "#{counts.values.sum.to_s.rjust(8)}  in tutto"
    end

    puts "Database: #{ActiveRecord::Base.connection.current_database}"
    puts "Righe senza unità:"
    print_counts.call(cleaner.counts)

    files = cleaner.digital_objects.order(:id).to_a
    if files.any?
      puts "Oggetti digitali senza unità: #{files.size}#{' (esclusi senza OGGETTI_DIGITALI=si)' unless digital_objects}"
      files.each { |o| puts "  #{o.id}  unità #{o.attachable_id}  #{o.access_token}  #{o.asset_file_name}" }
    end

    if run
      puts "Cancellate:"
      print_counts.call(cleaner.clean(:include_digital_objects => digital_objects))
    else
      puts "Nessuna modifica. Per cancellarle, dopo una copia di sicurezza: rake repair:orphans ESEGUI=si"
    end
  end

end
