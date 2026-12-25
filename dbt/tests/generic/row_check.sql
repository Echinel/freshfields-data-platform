-- Returns rows where the rule is not true
{% test row_check(model, expression) %}
select *
from {{ model }}
where case when {{ expression }} then 1 else 0 end = 0
{% endtest %}
