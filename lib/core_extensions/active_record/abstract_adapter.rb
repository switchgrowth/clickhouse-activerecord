# frozen_string_literal: true

module CoreExtensions
  module ActiveRecord
    module AbstractAdapter
      # Code that this gem patches into every model asks the connection, so the adapter owns the answer.
      # `ClickhouseAdapter` returns true.
      def clickhouse?
        false
      end
    end
  end
end
