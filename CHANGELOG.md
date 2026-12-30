# Changelog
## Unreleased

* Fix the issue context menu on Redmine 6.0 and later (error 500: missing keywords :records, :associations)
* Allow activesupport 8, so Redmine 7.0 can bundle with the plugin installed
* REST API: journals of an issue have updated_on and updated_by again on Redmine 6.0 and later
* Fix: "is greater or equal" and "is less or equal" are offered on the impact and urgency filters only; on other list fields they ended in an error 500, and a query saved with one now says which filter is invalid
* Fix: no empty priority block in the issue form, and no impact and urgency in the bulk edit, when the priority is hidden for the user (redmine_issue_field_visibility)

## 0.0.2

* Cache project enabled check for improved performance

## 0.0.1

* Initial release with configurable priorities per project and tracker
