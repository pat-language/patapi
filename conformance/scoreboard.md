# patapi against FastAPI: the tutorial's examples

FastAPI 0.163.2 (b283119); each example's requests are those FastAPI's own tests send (requests.json).
An example matches when every request gets the same status, significant headers and body (JSON compared as values); `/openapi.json` is compared with key order and `description` ignored.

**166 of 166 apps match**; 166 ported; 17 fragments (no app of their own). Over the ported ones, 714 of 714 requests get the same answer.

| chapter | example | result | requests | openapi |
|---|---|---|---|---|
| background-tasks | background_tasks.tutorial001 | **match** | 1/1 | — |
| background-tasks | background_tasks.tutorial002 | **match** | 1/1 | — |
| bigger-applications | bigger_applications.app.dependencies | fragment |  |  |
| bigger-applications | bigger_applications.app.internal.admin | fragment |  |  |
| bigger-applications | bigger_applications.app.main | **match** | 25/25 | same |
| bigger-applications | bigger_applications.app.routers.items | fragment |  |  |
| bigger-applications | bigger_applications.app.routers.users | fragment |  |  |
| body-fields | body_fields.tutorial001 | **match** | 4/4 | same |
| body-multiple-params | body_multiple_params.tutorial001 | **match** | 5/5 | same |
| body-multiple-params | body_multiple_params.tutorial002 | **match** | 9/9 | same |
| body-multiple-params | body_multiple_params.tutorial003 | **match** | 4/4 | same |
| body-multiple-params | body_multiple_params.tutorial004 | **match** | 6/6 | same |
| body-multiple-params | body_multiple_params.tutorial005 | **match** | 6/6 | same |
| body-nested-models | body_nested_models.tutorial001 | **match** | 5/5 | same |
| body-nested-models | body_nested_models.tutorial002 | **match** | 5/5 | same |
| body-nested-models | body_nested_models.tutorial003 | **match** | 5/5 | same |
| body-nested-models | body_nested_models.tutorial004 | **match** | 6/6 | same |
| body-nested-models | body_nested_models.tutorial005 | **match** | 7/7 | same |
| body-nested-models | body_nested_models.tutorial006 | **match** | 5/5 | same |
| body-nested-models | body_nested_models.tutorial007 | **match** | 6/6 | same |
| body-nested-models | body_nested_models.tutorial008 | **match** | 4/4 | same |
| body-nested-models | body_nested_models.tutorial009 | **match** | 3/3 | same |
| body-updates | body_updates.tutorial001 | **match** | 3/3 | same |
| body-updates | body_updates.tutorial002 | **match** | 4/4 | same |
| body | body.tutorial001 | **match** | 18/18 | same |
| body | body.tutorial002 | **match** | 6/6 | same |
| body | body.tutorial003 | **match** | 4/4 | same |
| body | body.tutorial004 | **match** | 4/4 | same |
| cookie-param-models | cookie_param_models.tutorial001 | **match** | 5/5 | same |
| cookie-param-models | cookie_param_models.tutorial002 | **match** | 5/5 | same |
| cookie-param-models | cookie_param_models.tutorial003 | **match** | 4/4 | same |
| cookie-params | cookie_params.tutorial001 | **match** | 5/5 | same |
| cors | cors.tutorial001 | **match** | 3/3 | — |
| debugging | debugging.tutorial001 | **match** | 2/2 | same |
| dependencies/classes-as-dependencies | dependencies.tutorial001 | **match** | 6/6 | same |
| dependencies/classes-as-dependencies | dependencies.tutorial002 | **match** | 7/7 | same |
| dependencies/classes-as-dependencies | dependencies.tutorial003 | **match** | 7/7 | same |
| dependencies/classes-as-dependencies | dependencies.tutorial004 | **match** | 7/7 | same |
| dependencies/dependencies-in-path-operation-decorators | dependencies.tutorial006 | **match** | 5/5 | same |
| dependencies/dependencies-with-yield | dependencies.tutorial007 | fragment |  |  |
| dependencies/dependencies-with-yield | dependencies.tutorial008 | fragment |  |  |
| dependencies/dependencies-with-yield | dependencies.tutorial008b | **match** | 3/3 | — |
| dependencies/dependencies-with-yield | dependencies.tutorial008c | **match** | 3/3 | — |
| dependencies/dependencies-with-yield | dependencies.tutorial008d | **match** | 3/3 | — |
| dependencies/dependencies-with-yield | dependencies.tutorial008e | **match** | 1/1 | — |
| dependencies/dependencies-with-yield | dependencies.tutorial010 | fragment |  |  |
| dependencies/global-dependencies | dependencies.tutorial012 | fragment |  |  |
| dependencies/index | dependencies.tutorial001_02 | **match** | 6/6 | same |
| dependencies/sub-dependencies | dependencies.tutorial005 | **match** | 4/4 | same |
| encoder | encoder.tutorial001 | **match** | 3/3 | same |
| extra-data-types | extra_data_types.tutorial001 | **match** | 2/2 | same |
| extra-models | extra_models.tutorial001 | **match** | 2/2 | same |
| extra-models | extra_models.tutorial002 | **match** | 2/2 | same |
| extra-models | extra_models.tutorial003 | **match** | 3/3 | same |
| extra-models | extra_models.tutorial004 | **match** | 2/2 | same |
| extra-models | extra_models.tutorial005 | **match** | 2/2 | same |
| first-steps | first_steps.tutorial001 | **match** | 3/3 | same |
| first-steps | first_steps.tutorial003 | **match** | 3/3 | same |
| frontend | frontend.tutorial001 | fragment |  |  |
| frontend | frontend.tutorial002 | fragment |  |  |
| frontend | frontend.tutorial003 | fragment |  |  |
| frontend | frontend.tutorial004 | fragment |  |  |
| frontend | frontend.tutorial005 | fragment |  |  |
| frontend | frontend.tutorial006 | fragment |  |  |
| handling-errors | handling_errors.tutorial001 | **match** | 3/3 | same |
| handling-errors | handling_errors.tutorial002 | **match** | 3/3 | same |
| handling-errors | handling_errors.tutorial003 | **match** | 3/3 | same |
| handling-errors | handling_errors.tutorial004 | **match** | 4/4 | same |
| handling-errors | handling_errors.tutorial005 | **match** | 3/3 | same |
| handling-errors | handling_errors.tutorial006 | **match** | 4/4 | same |
| header-param-models | header_param_models.tutorial001 | **match** | 5/5 | same |
| header-param-models | header_param_models.tutorial002 | **match** | 5/5 | same |
| header-param-models | header_param_models.tutorial003 | **match** | 6/6 | same |
| header-param-models | header_param_models.tutorial004 | **match** | 4/4 | same |
| header-params | header_params.tutorial001 | **match** | 3/3 | same |
| header-params | header_params.tutorial002 | **match** | 5/5 | same |
| header-params | header_params.tutorial003 | **match** | 4/4 | same |
| metadata | metadata.tutorial001 | **match** | 2/2 | same |
| metadata | metadata.tutorial001_1 | **match** | 2/2 | same |
| metadata | metadata.tutorial002 | **match** | 3/3 | same |
| metadata | metadata.tutorial003 | **match** | 5/5 | same |
| metadata | metadata.tutorial004 | **match** | 3/3 | same |
| middleware | middleware.tutorial001 | **match** | 1/1 | same |
| path-operation-configuration | path_operation_configuration.tutorial001 | **match** | 2/2 | same |
| path-operation-configuration | path_operation_configuration.tutorial002 | **match** | 4/4 | same |
| path-operation-configuration | path_operation_configuration.tutorial002b | **match** | 3/3 | same |
| path-operation-configuration | path_operation_configuration.tutorial003 | **match** | 2/2 | same |
| path-operation-configuration | path_operation_configuration.tutorial004 | **match** | 2/2 | same |
| path-operation-configuration | path_operation_configuration.tutorial005 | **match** | 2/2 | same |
| path-operation-configuration | path_operation_configuration.tutorial006 | **match** | 4/4 | same |
| path-params-numeric-validations | path_params_numeric_validations.tutorial001 | **match** | 4/4 | same |
| path-params-numeric-validations | path_params_numeric_validations.tutorial002 | **match** | 5/5 | same |
| path-params-numeric-validations | path_params_numeric_validations.tutorial002_non_an | **match** | 5/5 | same |
| path-params-numeric-validations | path_params_numeric_validations.tutorial003 | **match** | 5/5 | same |
| path-params-numeric-validations | path_params_numeric_validations.tutorial003_non_an | **match** | 5/5 | same |
| path-params-numeric-validations | path_params_numeric_validations.tutorial004 | **match** | 6/6 | same |
| path-params-numeric-validations | path_params_numeric_validations.tutorial005 | **match** | 7/7 | same |
| path-params-numeric-validations | path_params_numeric_validations.tutorial006 | **match** | 7/7 | same |
| path-params | path_params.tutorial001 | **match** | 3/3 | same |
| path-params | path_params.tutorial002 | **match** | 3/3 | same |
| path-params | path_params.tutorial003 | **match** | 3/3 | same |
| path-params | path_params.tutorial003b | **match** | 2/2 | same |
| path-params | path_params.tutorial004 | **match** | 3/3 | same |
| path-params | path_params.tutorial005 | **match** | 5/5 | same |
| query-param-models | query_param_models.tutorial001 | **match** | 5/5 | same |
| query-param-models | query_param_models.tutorial002 | **match** | 5/5 | same |
| query-param-models | query_param_models.tutorial003 | **match** | 2/2 | — |
| query-param-models | query_param_models.tutorial004 | **match** | 4/4 | same |
| query-params-str-validations | query_params_str_validations.tutorial001 | **match** | 4/4 | same |
| query-params-str-validations | query_params_str_validations.tutorial002 | **match** | 5/5 | same |
| query-params-str-validations | query_params_str_validations.tutorial002_non_an | **match** | 5/5 | same |
| query-params-str-validations | query_params_str_validations.tutorial003 | **match** | 5/5 | same |
| query-params-str-validations | query_params_str_validations.tutorial004 | **match** | 4/4 | same |
| query-params-str-validations | query_params_str_validations.tutorial005 | **match** | 4/4 | same |
| query-params-str-validations | query_params_str_validations.tutorial006 | **match** | 4/4 | same |
| query-params-str-validations | query_params_str_validations.tutorial006c | **match** | 7/7 | same |
| query-params-str-validations | query_params_str_validations.tutorial007 | **match** | 4/4 | same |
| query-params-str-validations | query_params_str_validations.tutorial008 | **match** | 4/4 | same |
| query-params-str-validations | query_params_str_validations.tutorial009 | **match** | 4/4 | same |
| query-params-str-validations | query_params_str_validations.tutorial010 | **match** | 5/5 | same |
| query-params-str-validations | query_params_str_validations.tutorial011 | **match** | 3/3 | same |
| query-params-str-validations | query_params_str_validations.tutorial012 | **match** | 3/3 | same |
| query-params-str-validations | query_params_str_validations.tutorial013 | **match** | 3/3 | same |
| query-params-str-validations | query_params_str_validations.tutorial014 | **match** | 3/3 | same |
| query-params-str-validations | query_params_str_validations.tutorial015 | **match** | 5/5 | same |
| query-params | query_params.tutorial001 | **match** | 4/4 | same |
| query-params | query_params.tutorial002 | **match** | 3/3 | same |
| query-params | query_params.tutorial003 | **match** | 11/11 | same |
| query-params | query_params.tutorial004 | **match** | 4/4 | same |
| query-params | query_params.tutorial005 | **match** | 3/3 | same |
| query-params | query_params.tutorial006 | **match** | 3/3 | same |
| request-files | request_files.tutorial001 | **match** | 6/6 | same |
| request-files | request_files.tutorial001_02 | **match** | 5/5 | same |
| request-files | request_files.tutorial001_03 | **match** | 3/3 | same |
| request-files | request_files.tutorial002 | **match** | 6/6 | same |
| request-files | request_files.tutorial003 | **match** | 4/4 | same |
| request-form-models | request_form_models.tutorial001 | **match** | 6/6 | same |
| request-form-models | request_form_models.tutorial002 | **match** | 7/7 | same |
| request-form-models | request_form_models.tutorial003 | **match** | 3/3 | same |
| request-form-models | request_form_models.tutorial004 | **match** | 3/3 | same |
| request-form-models | request_form_models.tutorial005 | **match** | 4/4 | — |
| request-form-models | request_form_models.tutorial006 | **match** | 7/7 | — |
| request-form-models | request_form_models.tutorial007 | **match** | 9/9 | — |
| request-forms-and-files | request_forms_and_files.tutorial001 | **match** | 6/6 | same |
| request-forms | request_forms.tutorial001 | **match** | 6/6 | same |
| request-forms | request_forms.tutorial002 | **match** | 2/2 | — |
| response-model | response_model.tutorial001 | **match** | 4/4 | same |
| response-model | response_model.tutorial001_01 | **match** | 4/4 | same |
| response-model | response_model.tutorial002 | **match** | 2/2 | same |
| response-model | response_model.tutorial003 | **match** | 2/2 | same |
| response-model | response_model.tutorial003_01 | **match** | 2/2 | same |
| response-model | response_model.tutorial003_02 | **match** | 3/3 | same |
| response-model | response_model.tutorial003_03 | **match** | 2/2 | same |
| response-model | response_model.tutorial003_04 | fragment |  |  |
| response-model | response_model.tutorial003_05 | **match** | 3/3 | same |
| response-model | response_model.tutorial004 | **match** | 4/4 | same |
| response-model | response_model.tutorial005 | **match** | 3/3 | same |
| response-model | response_model.tutorial006 | **match** | 3/3 | same |
| response-status-code | response_status_code.tutorial001 | **match** | 2/2 | same |
| response-status-code | response_status_code.tutorial002 | **match** | 2/2 | same |
| schema-extra-example | schema_extra_example.tutorial001 | **match** | 2/2 | same |
| schema-extra-example | schema_extra_example.tutorial002 | **match** | 2/2 | same |
| schema-extra-example | schema_extra_example.tutorial003 | **match** | 2/2 | same |
| schema-extra-example | schema_extra_example.tutorial004 | **match** | 2/2 | same |
| schema-extra-example | schema_extra_example.tutorial005 | **match** | 2/2 | same |
| security/first-steps | security.tutorial001 | **match** | 4/4 | same |
| security/get-current-user | security.tutorial002 | **match** | 3/3 | same |
| security/oauth2-jwt | security.tutorial004 | **match** | 14/14 | same |
| security/simple-oauth2 | security.tutorial003 | **match** | 9/9 | same |
| server-sent-events | server_sent_events.tutorial001 | **match** | 5/5 | same |
| server-sent-events | server_sent_events.tutorial002 | **match** | 2/2 | same |
| server-sent-events | server_sent_events.tutorial003 | **match** | 2/2 | same |
| server-sent-events | server_sent_events.tutorial004 | **match** | 4/4 | same |
| server-sent-events | server_sent_events.tutorial005 | **match** | 2/2 | same |
| sql-databases | sql_databases.tutorial001 | **match** | 8/8 | same |
| sql-databases | sql_databases.tutorial002 | **match** | 10/10 | same |
| static-files | static_files.tutorial001 | **match** | 3/3 | same |
| stream-json-lines | stream_json_lines.tutorial001 | **match** | 5/5 | same |
| testing | app_testing.app_a.main | **match** | 2/2 | same |
| testing | app_testing.app_a.test_main | fragment |  |  |
| testing | app_testing.app_b.main | **match** | 6/6 | — |
| testing | app_testing.app_b.test_main | fragment |  |  |
| testing | app_testing.tutorial001 | **match** | 2/2 | same |

## Differences by cause

Over the ported examples: the requests each cause affects (a request may have several), the examples, one instance.

| cause | requests | examples | instance |
|---|---|---|---|

## Not ported: the features they need

| feature | examples |
|---|---|
