# frozen_string_literal: true

RSpec.describe Relaton::Index do
  let(:file) { File.join(Dir.home, ".relaton", "iso", "index.yaml") }

  before do
    described_class.reset_pool!
  end

  it "has a version number" do
    expect(Relaton::Index::VERSION).not_to be nil
  end

  context "#find_or_create" do
    subject { described_class.find_or_create("ISO", url: :url, file: :file, id_keys: :keys) }
    it { is_expected.to be_a(Relaton::Index::Type) }
  end

  it "remove local index" do
    idx = described_class.find_or_create("ISO", url: true)
    expect(described_class.config.storage).to receive(:remove).with(file)
    idx.remove_file
  end

  it "close" do
    type = described_class.find_or_create("IHO", file: "iho.yaml", id_keys: %i[id])

    described_class.close :IHO

    # The pool holds the type no longer: the next lookup builds a new one
    # instead of answering the one it closed.
    expect(described_class.find_or_create("IHO", file: "iho.yaml", id_keys: %i[id]))
      .not_to be(type)
  end

  context "config" do
    it "default" do
      expect(Relaton::Index.config).to be_a Relaton::Index::Config
      expect(Relaton::Index.config.storage).to eq Relaton::Index::FileStorage
      expect(Relaton::Index.config.storage_dir).to eq Dir.home
    end

    it "configure storage" do
      Relaton::Index.configure do |config|
        config.storage = :custom_storage
      end
      expect(Relaton::Index.config.storage).to eq :custom_storage
    end

    it "configure storage_dir" do
      Relaton::Index.configure do |config|
        config.storage_dir = "/"
      end
      expect(Relaton::Index.config.storage_dir).to eq "/"
    end

    it "configure filename" do
      Relaton::Index.configure do |config|
        config.filename = "index-new.yml"
      end
      expect(Relaton::Index.config.filename).to eq "index-new.yml"
    end
  end
end
