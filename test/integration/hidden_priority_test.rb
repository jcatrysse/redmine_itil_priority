# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class ItilHiddenPriorityTest < Redmine::IntegrationTest
  include RedmineItilPriority::TestHelper
  fixtures(*FIXTURES)

  def setup
    itil_setup
    log_user('jsmith', 'jsmith')
  end

  # The answer of redmine_issue_field_visibility for a role that may not see the priority.
  def test_form_has_no_empty_block_when_the_priority_is_hidden
    Issue.any_instance.stubs(:hidden_core_field?).with('priority_id').returns(true)
    assert_priority_block 0
    switch_off_priority_in_the_trackers
    assert_priority_block 0
  end

  def test_block_stays_when_the_priority_is_visible_or_switched_off_in_the_tracker
    assert_priority_block 1
    switch_off_priority_in_the_trackers
    assert_priority_block 1
  end

  private

  def switch_off_priority_in_the_trackers
    Tracker.find_each { |tracker| tracker.update!(core_fields: tracker.core_fields - %w[priority_id]) }
  end

  def assert_priority_block(count)
    ['/projects/ecookbook/issues/new', '/issues/1/edit'].each do |path|
      get path
      assert_response :success
      assert_select '#issue_subject'
      assert_select '#itil_priority_field', count
    end
    get '/issues/bulk_edit', params: { ids: [1, 3] }
    assert_response :success
    assert_select '#bulk_edit_form'
    assert_select 'select[name=?]', 'issue[urgency_id]', count
    assert_select 'select[name=?]', 'issue[impact_id]', count
  end
end
