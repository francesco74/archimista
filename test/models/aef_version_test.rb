require 'test_helper'

# La versione mostrata (APP_VERSION) è separata da quella del formato aef (AEF_VERSION):
# gli export devono continuare a dichiarare 3.1.1, altrimenti le installazioni 3.1.1
# rifiutano i file all'import.
class AefVersionTest < ActiveSupport::TestCase
  test "i metadati degli export aef dichiarano il formato 3.1.1, non la versione mostrata" do
    dir = Rails.root.join('tmp', "aef-version-test-#{Process.pid}")
    FileUtils.mkdir_p(dir)
    export = Export.new
    export.data_file = dir.join('data.json').to_s
    export.metadata_file = dir.join('metadata.json').to_s
    export.target_class = 'fond'
    export.mode = 'full'
    File.write(export.data_file, '{}')

    export.send(:create_metadata_file)
    version = JSON.parse(File.read(export.metadata_file))['version']

    assert_equal 311, version
    assert_includes AEF_COMPATIBLE_VERSIONS, version
    refute_equal AEF_VERSION, APP_VERSION
  ensure
    FileUtils.rm_rf(dir) if dir
  end
end
