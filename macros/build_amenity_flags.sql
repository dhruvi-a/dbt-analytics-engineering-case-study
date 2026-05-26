{% macro build_amenity_flags(array_col, amenities) %}
  {% for a in amenities %}
    case
      when list_contains({{ array_col }}, '{{ a }}') then 1 else 0
    end as has_{{ a | lower | replace(' ', '_') }}
    {% if not loop.last %},{% endif %}
  {% endfor %}
{% endmacro %}