# frozen_string_literal: true

# The index pool, the configuration and the file locks were class variables
# and class instance variables, which a non-main Ractor cannot read
# (`Ractor::IsolationError`). Each Ractor keeps its own now
# (Relaton::Index::Context); these are the paths that raised.
RSpec.describe "Ractor safety",
               if: RUBY_ENGINE == "ruby" && defined?(Ractor) do
  def ractor_result(ractor)
    # Ruby 4.0 renamed Ractor#take to Ractor#value.
    Ractor.method_defined?(:value) ? ractor.value : ractor.take
  end

  it "reads the configuration from a non-main Ractor" do
    storage = ractor_result(Ractor.new { Relaton::Index.config.storage.to_s })

    expect(storage).to eq("Relaton::Index::FileStorage")
  end

  it "gives every Ractor its own pool" do
    main_pool = Relaton::Index.pool
    Relaton::Index.find_or_create("ISO", file: "index.yaml", id_keys: %i[id])

    klass, size = ractor_result(Ractor.new do
      pool = Relaton::Index.pool
      pool.type("IHO", file: "index.yaml", id_keys: %i[id])
      [pool.class.name, Relaton::Index.pool.equal?(pool)]
    end)

    aggregate_failures do
      expect(klass).to eq("Relaton::Index::Pool")
      expect(size).to be(true)
      expect(Relaton::Index.pool).to be(main_pool)
    end
  end

  # `read` takes the per-file lock before it decides whether the index on disk
  # is current — the path that raised on `@@file_locks_mutex`.
  it "reads an index under a file lock from a non-main Ractor" do
    dir = Dir.mktmpdir("relaton-index-ractor")
    File.write(File.join(dir, "index.yaml"), [{ id: "ISO 1", file: "iso-1.yaml" }].to_yaml)

    read = ractor_result(Ractor.new(dir) do |path|
      io = Relaton::Index::FileIO.new(path, nil, File.join(path, "index.yaml"), %i[id])
      io.read_file
    end)

    expect(read).to eq([{ id: "ISO 1", file: "iso-1.yaml" }])
  ensure
    FileUtils.remove_entry(dir)
  end
end
