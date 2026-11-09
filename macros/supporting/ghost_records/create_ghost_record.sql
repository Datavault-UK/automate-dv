/*
 * Copyright (c) Business Thinking Ltd. 2019-2026
 * This software includes code developed by the AutomateDV (f.k.a dbtvault) Team at Business Thinking Ltd. Trading as Datavault
 */

{%- macro create_ghost_record(src_pk, src_hashdiff, src_payload, src_extra_columns, src_eff, src_ldts, src_source, source_model) -%}

    {{- adapter.dispatch('create_ghost_record', 'automate_dv')(src_pk=src_pk, src_hashdiff=src_hashdiff,
                                                               src_payload=src_payload, src_extra_columns=src_extra_columns,
                                                               src_eff=src_eff, src_ldts=src_ldts,
                                                               src_source=src_source, source_model=source_model) -}}

{%- endmacro -%}

{%- macro default__create_ghost_record(src_pk, src_hashdiff, src_payload, src_extra_columns, src_eff, src_ldts, src_source, source_model) -%}

{%- set hash = var('hash', 'MD5') -%}
{%- set source_str = var('system_record_value', 'AUTOMATE_DV_SYSTEM') -%}
{%- set enable_native_hashes = var('enable_native_hashes', false) -%}

{%- set source_relation = automate_dv.ghost_record_source_relation(source_model=source_model) -%}

{#- A unit test can override ghost_record_source_relation with a string:
    'identifier', 'schema.identifier' or 'database.schema.identifier' -#}
{%- if source_relation is string -%}
    {%- set parts = source_relation.split('.') -%}
    {%- set source_relation = adapter.get_relation(database=(parts[-3] if parts | length > 2 else model.database),
                                                   schema=(parts[-2] if parts | length > 1 else model.schema),
                                                   identifier=parts[-1]) -%}
{%- endif -%}

{%- set columns_in_source = adapter.get_columns_in_relation(source_relation) if source_relation else [] -%}

{%- if columns_in_source | length == 0 -%}
    {%- do automate_dv.ghost_record_error(
        "could not read the columns of '" ~ source_model ~ "'. "
        ~ "Ghost records take their column types from the source model, so it must exist "
        ~ "as a table or view (e.g. dbt run --select " ~ source_model ~ " --empty). "
        ~ "Ephemeral source models are not supported. In a dbt unit test the source model is "
        ~ "looked up in the model's database and schema; if it lives elsewhere (or the test uses --defer), "
        ~ "override automate_dv.ghost_record_source_relation in the unit test with "
        ~ "'database.schema.identifier'.") -%}
{%- endif -%}
{%- set src_hashdiff_name = src_hashdiff['source_column'] | default(src_hashdiff) -%}
{%- set col_definitions = [] -%}

{%- set binary_columns = automate_dv.expand_column_list([src_pk, src_hashdiff_name]) | map('lower') | list -%}
{%- set null_columns = automate_dv.expand_column_list([src_payload, src_extra_columns]) | map('lower') | list -%}
{%- set time_columns = automate_dv.expand_column_list([src_ldts, src_eff]) | map('lower') | list -%}

{%- set all_columns = automate_dv.expand_column_list([src_pk, src_hashdiff_name, src_payload, src_extra_columns,
                                                      src_eff, src_ldts, src_source]) | list -%}

{%- if target.type == 'bigquery' and not enable_native_hashes -%}
    {%- set warning_message -%}
    WARNING: In AutomateDV v0.10.2 and earlier, BigQuery used the STRING data type for hashes.
          If native hashes are disabled for BigQuery, all columns in the src_pk and src_hashdiff
          parameters will use a string of zeros (0000...) instead of the correct hash data type.
          To resolve this, enable native hashes at your earliest convenience.
    {%- endset -%}
    {%- do automate_dv.log_warning(warning_message) -%}
{%- endif -%}

{%- set filtered_source_columns = [] -%}
{%- for column in columns_in_source -%}
    {%- if column.column | lower in all_columns | map('lower') -%}
        {%- do filtered_source_columns.append(column) -%}
    {%- endif -%}
{%- endfor -%}

{%- set all_columns = all_columns | map('lower') | list -%}

{#- The key, hashdiff, load date and record source columns must all be present,
    otherwise the ghost record would be missing columns (e.g. a stale source relation) -#}
{%- if columns_in_source | length > 0 -%}
    {%- set found_columns = filtered_source_columns | map(attribute='column') | map('lower') | list -%}
    {%- set required_columns = automate_dv.expand_column_list([src_pk, src_hashdiff_name, src_ldts, src_source]) | map('lower') | list -%}
    {%- set missing_columns = [] -%}
    {%- for column in required_columns if column not in found_columns -%}
        {%- do missing_columns.append(column | upper) -%}
    {%- endfor -%}
    {%- if missing_columns | length > 0 -%}
        {%- do automate_dv.ghost_record_error(
            "the source relation " ~ source_relation ~ " for '" ~ source_model ~ "' has no column(s) "
            ~ missing_columns | join(', ') ~ ". It may be out of date: rebuild it "
            ~ "(e.g. dbt run --select " ~ source_model ~ ").") -%}
    {%- endif -%}
{%- endif -%}

{%- for col in filtered_source_columns -%}

    {%- set col_name = col.column -%}
    {%- set col_compare = col_name | lower -%}
    {%- set col_type = col.dtype | lower -%}
    {%- set source_system_str = var('system_record_value', 'AUTOMATE_DV_SYSTEM') -%}

    {# If src_pk col, use binary ghost unless composite #}
    {%- if col_compare in binary_columns -%}
        {%- if target.type == 'bigquery' and not enable_native_hashes -%}
            {%- do col_definitions.append(automate_dv.binary_ghost(alias=col_name, hash=hash)) -%}
        {%- else -%}
            {%- do col_definitions.append(automate_dv.ghost_for_type(col_type, col_name)) -%}
        {%- endif -%}
    {# If record source col, replace with system value #}
    {%- elif col_compare == (src_source | lower) -%}
        {%- set col_sql -%}
            CAST('{{ source_system_str }}' AS {{ col.dtype }}) AS {{ src_source }}
        {%- endset -%}
        {%- do col_definitions.append(col_sql) -%}
    {# If column in payload, make its ghost representation NULL  #}
    {%- elif col_compare in null_columns -%}
        {%- do col_definitions.append(automate_dv.null_ghost(data_type=col_type, alias=col_name)) -%}
    {# Handle anything else as its correct ghost representation #}
    {%- else -%}
        {%- do col_definitions.append(automate_dv.ghost_for_type(col_type, col_name)) -%}
    {%- endif -%}

{%- endfor -%}

SELECT
    {% for column_def in col_definitions -%}
    {{ column_def }}
    {%- if not loop.last -%},
    {% endif %}
    {%- endfor -%}

{%- endmacro -%}

{#- Returns the relation whose columns give the ghost record its data types.

    Normally this is ref(source_model). When ref() resolves to a CTE:
      - in a dbt unit test, the inputs are CTEs and dbt does not expose their real location
        (the graph is empty while rendering a unit test), so the relation with the same name
        is looked up in the model's database and schema;
      - otherwise the source model is ephemeral and has no relation, so none is returned.

    A unit test can override this macro with a string ('identifier', 'schema.identifier' or
    'database.schema.identifier'), e.g. when the source model is in another schema or the
    test runs with --defer. -#}
{%- macro ghost_record_source_relation(source_model) -%}
    {{- return(adapter.dispatch('ghost_record_source_relation', 'automate_dv')(source_model=source_model)) -}}
{%- endmacro -%}

{%- macro default__ghost_record_source_relation(source_model) -%}

    {%- set relation = ref(source_model) -%}
    {%- set cte_prefix = '__dbt__cte__' -%}

    {%- if not relation.is_cte -%}
        {{- return(relation) -}}
    {%- elif model.resource_type == 'unit_test' and relation.identifier.startswith(cte_prefix) -%}
        {{- return(adapter.get_relation(database=model.database,
                                        schema=model.schema,
                                        identifier=relation.identifier[cte_prefix | length:])) -}}
    {%- else -%}
        {{- return(none) -}}
    {%- endif -%}

{%- endmacro -%}

{#- Raise an error when the ghost record SQL is going to be executed; otherwise
    (dbt compile, docs generate, parse, ...) only log a warning, so a project can be compiled
    before its source models are built. -#}
{%- macro ghost_record_error(message) -%}

    {%- set which = invocation_args_dict.get('which') if invocation_args_dict is defined else none -%}
    {%- set message = 'create_ghost_record: ' ~ message -%}

    {%- if execute and which in ['run', 'build', 'test', 'show', 'retry', 'snapshot'] -%}
        {{- exceptions.raise_compiler_error(message) -}}
    {%- elif execute -%}
        {%- do exceptions.warn(message) -%}
    {%- endif -%}

{%- endmacro -%}
