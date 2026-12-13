class AddUniqueIndexToCertificatesGenerationId < ActiveRecord::Migration[8.1]
  def change
    # we need to check prod data for duplicates or nulls and clean them up before running this migration
    remove_index :certificates, :generation_id, name: "index_certificates_on_generation_id"
    add_index :certificates, :generation_id, unique: true, name: "index_certificates_on_generation_id"
    change_column_null :certificates, :generation_id, false
  end
end
