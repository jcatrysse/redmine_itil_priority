# frozen_string_literal: true

require_dependency 'query'

module RedmineItilPriority
  module Patches
    # Gives the impact and urgency filters a type of their own: core's optional
    # list plus ">=" and "<=". Core's own type stays as it is, because on other
    # list fields these operators end in an SQL error.
    # assets/javascripts/itil_priority_filters.js renders the type.
    module QueryPatch
      FILTER_TYPE = :itil_list_optional
      COMPARISONS = %w[>= <=].freeze

      def self.prepended(base)
        operators = base.operators_by_filter_type
        base.operators_by_filter_type = operators.merge(FILTER_TYPE => operators[:list_optional] | COMPARISONS)
      end

      # A query saved while every optional list offered ">=" and "<=" is
      # reported as invalid, like any other unusable filter.
      def validate_query_filters
        super
        comparisons_on_other_lists.each { |field| add_filter_error(field, :invalid) }
      end

      # Core leaves the filters of an invalid query out. My page, which does not
      # ask whether a query is valid, would list every issue.
      def statement
        comparisons_on_other_lists.any? ? [super, '1=0'].compact_blank.join(' AND ') : super
      end

      private

      def comparisons_on_other_lists
        (filters || {}).keys.select do |field|
          type_for(field) == :list_optional && COMPARISONS.include?(operator_for(field))
        end
      end
    end
  end
end
