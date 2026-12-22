# Tabelle da utf8 (utf8mb3, massimo 3 byte per carattere) a utf8mb4: si possono salvare anche emoji,
# simboli e ideogrammi rari, che prima davano errore ("Incorrect string value").
# utf8mb4_unicode_ci ha le stesse regole di confronto di utf8_unicode_ci (maiuscole e accenti
# non distinti): ricerche, ordinamenti e indici unici si comportano come prima.
# CONVERT allarga i tipi TEXT di un livello (TEXT -> MEDIUMTEXT ...): qui si riportano al tipo di
# prima, che contiene comunque i dati esistenti (i caratteri già salvati occupano gli stessi byte).
# Richiede in database.yml "encoding: utf8mb4" (docker/database.yml; su Kubernetes la ConfigMap database-config).
class ConvertToUtf8mb4 < ActiveRecord::Migration[8.1]
  CHARSET = "utf8mb4"
  COLLATION = "utf8mb4_unicode_ci"

  def up
    db = connection.current_database
    execute "ALTER DATABASE #{connection.quote_table_name(db)} CHARACTER SET #{CHARSET} COLLATE #{COLLATION}"
    tables = select_values(<<~SQL)
      SELECT TABLE_NAME FROM information_schema.TABLES
      WHERE TABLE_SCHEMA = #{connection.quote(db)} AND TABLE_TYPE = 'BASE TABLE'
        AND (TABLE_COLLATION IS NULL OR TABLE_COLLATION <> '#{COLLATION}')
      ORDER BY TABLE_NAME
    SQL
    tables.each do |table|
      say_with_time "#{table} -> #{CHARSET}" do
        texts = text_columns(db, table)
        quoted = connection.quote_table_name(table)
        execute "ALTER TABLE #{quoted} CONVERT TO CHARACTER SET #{CHARSET} COLLATE #{COLLATION}"
        changed = text_columns(db, table).reject { |name, col| col[0] == texts[name]&.first }
        if changed.any?
          specs = changed.map do |name, _|
            type, nullable, comment = texts[name]
            spec = "MODIFY #{connection.quote_column_name(name)} #{type} CHARACTER SET #{CHARSET} COLLATE #{COLLATION}"
            spec += nullable == "YES" ? " NULL" : " NOT NULL"
            spec += " COMMENT #{connection.quote(comment)}" if comment.present?
            spec
          end
          execute "ALTER TABLE #{quoted} #{specs.join(', ')}"
        end
      end
    end
  end

  private

  # colonne TEXT della tabella: nome => [tipo, nullable, commento]
  def text_columns(db, table)
    select_rows(<<~SQL).to_h { |name, type, nullable, comment| [name, [type, nullable, comment]] }
      SELECT COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_COMMENT FROM information_schema.COLUMNS
      WHERE TABLE_SCHEMA = #{connection.quote(db)} AND TABLE_NAME = #{connection.quote(table)}
        AND DATA_TYPE IN ('tinytext', 'text', 'mediumtext', 'longtext')
    SQL
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
