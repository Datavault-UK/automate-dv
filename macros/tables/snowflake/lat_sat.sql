/*
 * Copyright (c) Business Thinking Ltd. 2019-2024
 * This software includes code developed by the AutomateDV (f.k.a dbtvault) Team at Business Thinking Ltd. Trading as Datavault
 */

{%- macro lat_sat(src_pk, src_extra_columns, src_start_date, src_end_date, src_eff, src_ldts, src_source, source_model) -%}

    {{- automate_dv.check_required_parameters(src_pk=src_pk,
                                              src_start_date=src_start_date, src_end_date=src_end_date,
                                              src_eff=src_eff, src_ldts=src_ldts, src_source=src_source,
                                              source_model=source_model) -}}

    {{- automate_dv.prepend_generated_by() }}

    {{ adapter.dispatch('lat_sat', 'automate_dv')(src_pk=src_pk,
                                                  src_extra_columns=src_extra_columns,
                                                  src_start_date=src_start_date, src_end_date=src_end_date,
                                                  src_eff=src_eff, src_ldts=src_ldts, src_source=src_source,
                                                  source_model=source_model) -}}
{%- endmacro -%}

{%- macro default__lat_sat(src_pk, src_extra_columns, src_start_date, src_end_date, src_eff, src_ldts, src_source, source_model) -%}

{%- set source_cols = automate_dv.expand_column_list(columns=[src_pk, src_extra_columns, src_start_date, src_end_date, src_eff, src_ldts, src_source]) -%}
{%- set is_auto_end_dating = config.get('is_auto_end_dating', default=false) %}

SELECT *
FROM {{ source_model }}
QUALIFY RANK() OVER (PARTITION BY {{ src_pk }} ORDER BY {{ src_eff }} DESC) = 1

{%- endmacro -%}
