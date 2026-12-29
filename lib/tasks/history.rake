namespace :history do
  desc "Elimina dalla cronologia le modifiche più vecchie di MESI (es. rake history:prune MESI=24)"
  task :prune => :environment do
    months = Integer(ENV['MESI'].to_s, 10, :exception => false)
    abort "Indicare quanti mesi conservare, es. MESI=24" unless months && months.positive?
    old = RecordChange.where("created_at < ?", months.months.ago)
    deleted = 0
    while (count = old.limit(5000).delete_all).positive?
      deleted += count
    end
    puts "Eliminate #{deleted} voci precedenti al #{I18n.l(months.months.ago.to_date)}"
  end
end
