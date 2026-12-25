-- Keeps existing surrogate keys and numbers only new rows after the current maximum.
-- Changed attributes are overwritten (SCD Type 1).
{% macro keyed_dimension(source_query, key_name, business_keys) %}
with source_rows as (
    {{ source_query }}
)
{% if is_incremental() %}
, matched as (
    select t.{{ key_name }} as existing_key, s.*
    from source_rows as s
    left join {{ this }} as t
        on {% for k in business_keys %}s.{{ k }} = t.{{ k }}{% if not loop.last %} and {% endif %}{% endfor %}
)
select
    cast(coalesce(
        existing_key,
        (select coalesce(max({{ key_name }}), 0) from {{ this }})
        + row_number() over (
            partition by case when existing_key is null then 1 else 0 end
            order by {{ business_keys | join(', ') }})
    ) as int) as {{ key_name }},
    {% for c in adapter.get_columns_in_relation(this) if c.name != key_name %}{{ c.name }}{% if not loop.last %}, {% endif %}{% endfor %}
from matched
{% else %}
select
    cast(row_number() over (order by {{ business_keys | join(', ') }}) as int) as {{ key_name }},
    *
from source_rows
{% endif %}
{% endmacro %}
