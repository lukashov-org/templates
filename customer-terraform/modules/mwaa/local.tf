locals {
  airflow_defaults_configuration_options = {
    "core.enable_xcom_pickling"                             = "True"
    "webserver.default_ui_timezone"                         = "Asia/Jerusalem"
    "webserver.navbar_color"                                = "#33BEFF"
    "kubernetes.worker_pods_pending_timeout_check_interval" = 300
    "kubernetes.worker_pods_queued_check_interval"          = 100
    "core.dag_file_processor_timeout"                       = 150
    "core.dagbag_import_timeout"                            = 90
    "core.execute_tasks_new_python_interpreter"             = "True"
    "core.killed_task_cleanup_time"                         = 720
    "core.min_serialized_dag_update_interval"               = 300
    "scheduler.dag_dir_list_interval"                       = 600
    "scheduler.min_file_process_interval"                   = 300
    "scheduler.parsing_processes"                           = 2
    "scheduler.schedule_after_task_execution"               = "False"
  }
}