# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Adapter#clickhouse?' do
  it 'answers false on an adapter that is not ClickHouse' do
    expect(ActiveRecord::ConnectionAdapters::AbstractAdapter.new({}).clickhouse?).to be(false)
  end

  it 'answers true on the ClickHouse adapter' do
    expect(ActiveRecord::Base.lease_connection.clickhouse?).to be(true)
  end
end
