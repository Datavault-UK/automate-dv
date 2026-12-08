/*
 * Copyright (c) Business Thinking Ltd. 2019-2026
 * This software includes code developed by the AutomateDV (f.k.a dbtvault) Team at Business Thinking Ltd. Trading as Datavault
 */

{%- macro standard_column_wrapper(is_hashdiff=false) -%}

    {%- set available_case_configs = ['upper', 'disabled'] -%}

    {#- Hashdiffs follow hash_content_casing unless hashdiff_content_casing is set,
        so projects that already disable hash casing keep the same hashdiffs. -#}
    {%- if is_hashdiff -%}
        {%- set casing = var('hashdiff_content_casing', var('hash_content_casing', 'upper')) -%}
        {%- set casing_var_name = 'hashdiff_content_casing' -%}
    {%- else -%}
        {%- set casing = var('hash_content_casing', 'upper') -%}
        {%- set casing_var_name = 'hash_content_casing' -%}
    {%- endif -%}

    {%- if execute and (casing | lower) not in available_case_configs  -%}
        {%- do exceptions.raise_compiler_error("Must provide a valid casing config for {}.
                                                '{}' was provided. Can be one of {} (case insensitive)".format(
                                                                                casing_var_name,
                                                                                casing,
                                                                                available_case_configs | join(','))) -%}
    {%- endif -%}

    {{ return(adapter.dispatch('standard_column_wrapper', 'automate_dv')(hash_content_casing=casing | lower)) }}
{%- endmacro %}


{%- macro default__standard_column_wrapper(hash_content_casing) -%}

    {%- if hash_content_casing == 'upper' -%}
        {%- set standardise -%}
            NULLIF(UPPER(TRIM(CAST([EXPRESSION] AS {{ automate_dv.type_string() }}))), '')
        {%- endset -%}
    {%- else -%}
        {%- set standardise -%}
            NULLIF(TRIM(CAST([EXPRESSION] AS {{ automate_dv.type_string() }})), '')
        {%- endset -%}
    {%- endif -%}

    {% do return(standardise) -%}

{%- endmacro -%}


{%- macro databricks__standard_column_wrapper(hash_content_casing) -%}

{%- do return(automate_dv.default__standard_column_wrapper(hash_content_casing=hash_content_casing)) -%}

{%- endmacro -%}


{%- macro sqlserver__standard_column_wrapper(hash_content_casing) -%}

    {%- if hash_content_casing == 'upper' -%}
        {%- set standardise -%}
            NULLIF(UPPER(TRIM(CAST([EXPRESSION] AS {{ automate_dv.type_string() }}(MAX)))), '')
        {%- endset -%}
    {%- else -%}
        {%- set standardise -%}
            NULLIF(TRIM(CAST([EXPRESSION] AS {{ automate_dv.type_string() }}(MAX))), '')
        {%- endset -%}
    {%- endif -%}

    {% do return(standardise) -%}

{%- endmacro -%}