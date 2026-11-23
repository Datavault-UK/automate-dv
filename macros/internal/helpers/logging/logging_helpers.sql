/*
 * Copyright (c) Business Thinking Ltd. 2019-2026
 * This software includes code developed by the AutomateDV (f.k.a dbtvault) Team at Business Thinking Ltd. Trading as Datavault
 */


{% macro wrap_message(message, type='WARNING') %}

    {%- set new_message = [] -%}
    {%- set length_list = [] -%}

    {%- for ln in message.split('\n') -%}
        {%- do new_message.append((ln | trim)) -%}
        {%- do length_list.append((ln | length)) -%}
    {%- endfor -%}

    {%- set max_line_length = length_list | max -%}
    {%- set padding_length = (max_line_length - 7) // 2 -%}

    {%- set sep = automate_dv.repeat('=', padding_length) %}

    {%- set border = sep ~ (type | upper) ~ sep -%}

    {%- set wrapped_message = '\n' ~ border ~ '\n' ~ new_message | join('\n') ~ '\n' ~ border -%}

    {%- do return(wrapped_message) -%}

{% endmacro %}


{#- True only while a model is being built: dbt run, build or retry, and not a unit test (whose node is
    materialised as 'unit'). Use it for messages about loading a table, which mean nothing under test, compile,
    show, list or docs. -#}
{%- macro is_building_model() -%}

    {%- set which = invocation_args_dict.get('which') if invocation_args_dict is defined else none -%}

    {%- do return(execute and which in ['run', 'build', 'retry'] and config.get('materialized') != 'unit') -%}

{%- endmacro -%}


{%- macro log_warning(message) -%}

    {%- set message = automate_dv.wrap_message(message) -%}

    {%- if execute and automate_dv.is_something(invocation_args_dict.get('which')) and invocation_args_dict.get('which') != 'compile' -%}
        {%- do exceptions.warn(message) -%}
    {%- endif -%}

{%- endmacro -%}


{%- macro log_error(message) -%}

    {%- set message = automate_dv.wrap_message(message, type='ERROR') -%}

    {%- if execute and automate_dv.is_something(invocation_args_dict.get('which')) and invocation_args_dict.get('which') != 'compile' -%}
        {%- do exceptions.raise_compiler_error(message) -%}
    {%- endif -%}

{%- endmacro -%}
