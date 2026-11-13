/*
 * Copyright (c) Business Thinking Ltd. 2019-2024
 * This software includes code developed by the AutomateDV (f.k.a dbtvault) Team at Business Thinking Ltd. Trading as Datavault
 */

{%- macro lat_sat(src_pk, src_eff, src_ldts, source_model) -%}

    {{- automate_dv.check_required_parameters(src_pk=src_pk, src_eff=src_eff,
                                              src_ldts=src_ldts, source_model=source_model) -}}

    {{- automate_dv.prepend_generated_by() }}

    {{ adapter.dispatch('lat_sat', 'automate_dv')(src_pk=src_pk, src_eff=src_eff,
                                                  src_ldts=src_ldts, source_model=source_model) -}}
{%- endmacro -%}

{%- macro default__lat_sat(src_pk, src_eff, src_ldts, source_model) -%}

SELECT ls.*
FROM {{ source_model }} AS ls
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY {{ automate_dv.prefix([src_pk], 'ls') }}
    ORDER BY {{ automate_dv.prefix([src_eff], 'ls') }} DESC NULLS LAST, {{ automate_dv.prefix([src_ldts], 'ls') }} DESC NULLS LAST
) = 1

{%- endmacro -%}
