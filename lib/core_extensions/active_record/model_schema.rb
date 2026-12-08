# frozen_string_literal: true

module CoreExtensions
  module ActiveRecord
    module ModelSchema
      def attributes_builder
        return super unless clickhouse_model?

        # Keep omitted primary key columns out of records loaded by a partial SELECT.
        @clickhouse_attributes_builder ||= ::ActiveModel::AttributeSet::Builder.new(
          attribute_types, _default_attributes.except(*column_names)
        )
      end

      protected

      def reload_schema_from_cache(...)
        @clickhouse_attributes_builder = nil
        @clickhouse_model = nil
        super
      end

      private

      # Rails calls `attributes_builder` once per loaded record, on every model of every adapter,
      # and each check takes a connection from the pool. Decide the adapter once per class.
      # Rails 7.1 has no `with_connection`; remove that branch when support for Rails 7.1 ends,
      # together with the same branch in `Relation#clickhouse_connection?`.
      def clickhouse_model?
        if @clickhouse_model.nil?
          @clickhouse_model = respond_to?(:with_connection) ? with_connection(&:clickhouse?) : connection.clickhouse?
        end
        @clickhouse_model
      end
    end
  end
end
