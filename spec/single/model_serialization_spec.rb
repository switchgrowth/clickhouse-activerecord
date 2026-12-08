# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Model serialization', :migrations do
  let(:model) do
    Class.new(ActiveRecord::Base) do
      self.table_name = 'session_events'
      self.primary_key = %w[company_id source_id source_type session_id]
    end
  end

  before do
    connection = ActiveRecord::Base.connection
    connection.execute(<<~SQL)
      CREATE TABLE session_events (
        company_id UInt64,
        source_id UInt64,
        source_type Nullable(String),
        session_id UInt64,
        event String
      ) ENGINE = MergeTree
      ORDER BY (company_id, source_id, source_type, session_id)
      SETTINGS allow_nullable_key = 1
    SQL
    connection.execute("INSERT INTO session_events VALUES (1, 2, NULL, 3, 'login')", format: nil)
  end

  it 'omits unselected parts of the composite primary key from JSON' do
    record = model.select(:session_id, :event).take

    expect(JSON.parse(record.to_json)).to eq('session_id' => 3, 'event' => 'login')
  end

  it 'includes a selected NULL primary key column in JSON' do
    record = model.select(:session_id, :event, :source_type).take

    expect(record.as_json).to eq('session_id' => 3, 'event' => 'login', 'source_type' => nil)
  end

  it 'includes all columns when loading the full record' do
    expect(model.take.as_json).to eq(
      'company_id' => 1, 'source_id' => 2, 'source_type' => nil, 'session_id' => 3, 'event' => 'login'
    )
  end

  it 'omits an unselected single-column primary key from JSON' do
    single_key_model = Class.new(ActiveRecord::Base) do
      self.table_name = 'session_events'
      self.primary_key = :session_id
    end

    expect(single_key_model.select(:event).take.as_json).to eq('event' => 'login')
  end

  it 'rebuilds the attributes builder when reloading the schema' do
    builder = model.attributes_builder

    model.reset_column_information

    expect(model.attributes_builder).not_to equal(builder)
  end

  it 'asks the adapter once per class, not once per loaded record' do
    connection = model.lease_connection
    allow(connection).to receive(:clickhouse?).and_call_original

    model.attributes_builder
    model.attributes_builder

    expect(connection).to have_received(:clickhouse?).once
  end

  it 'returns the connection to the pool after asking the adapter' do
    model.connection_pool.release_connection

    model.attributes_builder

    expect(model.connection_pool.active_connection?).to be_falsey
  end

  context 'with a model on another adapter' do
    let(:single_key_model) do
      Class.new(ActiveRecord::Base) do
        self.table_name = 'session_events'
        self.primary_key = :session_id
      end
    end
    let(:connection) { single_key_model.lease_connection }

    before do
      allow(connection).to receive(:clickhouse?).and_return(false)
    end

    it "keeps Rails' attributes builder" do
      expect(single_key_model.select(:event).take.as_json).to eq('session_id' => nil, 'event' => 'login')
    end

    it 'asks the adapter once per class, not once per loaded record' do
      single_key_model.attributes_builder
      single_key_model.attributes_builder

      expect(connection).to have_received(:clickhouse?).once
    end

    it 'decides the adapter again when reloading the schema' do
      single_key_model.attributes_builder
      allow(connection).to receive(:clickhouse?).and_call_original

      single_key_model.reset_column_information

      expect(single_key_model.select(:event).take.as_json).to eq('event' => 'login')
    end
  end
end
