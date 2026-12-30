// Renders the filter type itil_list_optional in Redmine's filter form: core's
// optional list plus ">=" and "<=" (see lib/.../patches/query_patch.rb).
//
// buildFilterRow draws a value list only for the types it knows, so during one
// call the filter is presented as "list_optional" with the longer operator list.
(function() {
  var TYPE = 'itil_list_optional';
  var original = window.buildFilterRow;
  if (typeof original !== 'function') return;

  window.buildFilterRow = function(field, operator, values) {
    var options = (typeof availableFilters !== 'undefined') ? availableFilters[field] : null;
    if (!options || options['type'] !== TYPE || !operatorByType[TYPE]) {
      return original.apply(this, arguments);
    }
    var listOperators = operatorByType['list_optional'];
    options['type'] = 'list_optional';
    operatorByType['list_optional'] = operatorByType[TYPE];
    try {
      return original.apply(this, arguments);
    } finally {
      operatorByType['list_optional'] = listOperators;
      options['type'] = TYPE;
    }
  };
})();
