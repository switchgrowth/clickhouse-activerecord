# frozen_string_literal: true

module CoreExtensions
  module ActiveRecord
    module AbstractAdapter
      # The gem's patches to Rails classes ask the connection, so the adapter owns the answer.
      # `ClickhouseAdapter` returns true.
      def clickhouse?
        false
      end
    end
  end
end
