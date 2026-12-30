# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

# ">=" and "<=" belong to the impact and urgency filters only. On another list
# field they answered 500 on PostgreSQL and a meaningless list on MySQL.
class ItilFilterOperatorsTest < Redmine::IntegrationTest
  include RedmineItilPriority::TestHelper
  fixtures(*FIXTURES, :time_entries, :queries)

  def setup
    itil_setup
    Issue.where(project_id: 1).update_all(impact_id: 1)
    Issue.find(1).update_columns(impact_id: 2)
    Issue.find(2).update_columns(impact_id: 3)
    log_user('admin', 'admin')
  end

  def issue_ids
    css_select('table.issues tr.issue').map { |row| row['id'].delete_prefix('issue-').to_i }.sort
  end

  def test_only_impact_and_urgency_offer_the_comparisons
    get '/projects/ecookbook/issues'
    assert_response :success
    by_type = JSON.parse(response.body[/var operatorByType = (\{.*\});/, 1])
    filters = JSON.parse(response.body[/var availableFilters = (\{.*\});/, 1])
    assert_equal ['=', '!', '!*', '*'], by_type['list_optional']
    assert_equal ['=', '!', '!*', '*', '>=', '<='], by_type['itil_list_optional']
    typed = filters.select { |_field, filter| filter['type'] == 'itil_list_optional' }
    assert_equal %w[impact_id urgency_id], typed.keys.sort
    assert_select 'script[src*=?]', 'itil_priority_filters'
  end

  def test_impact_at_least_and_at_most
    get '/projects/ecookbook/issues', params: { set_filter: 1, f: ['impact_id'], op: { impact_id: '>=' }, v: { impact_id: ['2'] } }
    assert_response :success
    assert_equal [1, 2], issue_ids

    get '/projects/ecookbook/issues', params: { set_filter: 1, f: %w[impact_id status_id],
                                                op: { impact_id: '<=', status_id: '*' }, v: { impact_id: ['2'] } }
    assert_response :success
    assert_includes issue_ids, 1
    assert_not_includes issue_ids, 2
  end

  def test_impact_at_least_as_short_filter
    get '/projects/ecookbook/issues', params: { set_filter: 1, impact_id: '>=2' }
    assert_response :success
    assert_equal [1, 2], issue_ids
  end

  def test_saved_issue_query_with_a_comparison_on_another_list_field
    %w[>= <=].each do |operator|
      query = saved_query(IssueQuery, 'cf_1', operator, 'MySQL')
      get '/issues', params: { query_id: query.id }
      assert_response :success
      assert_select '#errorExplanation', text: /Database is invalid/
      assert_select 'table.issues', 0

      get "/issues.json?query_id=#{query.id}"
      assert_equal 422, response.status
    end
  end

  def test_saved_time_entry_query_with_a_comparison_on_another_list_field
    query = saved_query(TimeEntryQuery, 'issue.cf_1', '>=', 'MySQL')
    ['/time_entries', '/time_entries/report'].each do |path|
      get path, params: { query_id: query.id }
      assert_response :success
      assert_select '#errorExplanation', text: /is invalid/
    end
  end

  # My page shows a query without asking whether it is valid.
  def test_my_page_lists_nothing_for_such_a_query
    query = saved_query(IssueQuery, 'cf_1', '>=', 'MySQL')
    preference = User.find(1).pref
    preference.my_page_layout = { 'top' => ['issuequery'] }
    preference.my_page_settings = { 'issuequery' => { query_id: query.id.to_s } }
    preference.save!
    get '/my/page'
    assert_response :success
    assert_select '#block-issuequery h3', text: /cf_1 >=\s+\(0\)/
    assert_select '#block-issuequery tr.issue', 0
  end

  def test_other_operators_of_a_list_field_stay_valid
    { '=' => ['MySQL'], '!' => ['MySQL'], '*' => [''], '!*' => [''] }.each do |operator, values|
      query = IssueQuery.new(name: '_', filters: { 'cf_1' => { operator: operator, values: values } })
      assert query.valid?, "cf_1 #{operator}: #{query.errors.full_messages}"
    end
  end

  private

  # As stored while the form still offered the operator.
  def saved_query(klass, field, operator, value)
    query = klass.new(name: "#{field} #{operator}", user: User.find(1), visibility: Query::VISIBILITY_PUBLIC,
                      filters: { field => { operator: operator, values: [value] } })
    query.save(validate: false)
    query
  end
end
