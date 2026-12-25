<#
  Dọn lịch sử chạy cũ trong DB metadata của Airflow (dag_run, task_instance, xcom, log...). Giữ AIRFLOW_DB_KEEP_DAYS ngày (mặc định 30).
  Chạy bằng tác vụ Windows hằng tuần, vì Airflow 3 không cho task đọc DB metadata nên không làm được bằng DAG.
  Chỉ đụng DB metadata của Airflow, không đụng lakehouse. Cần container ioc-airflow đang chạy.
#>
$days = if ($env:AIRFLOW_DB_KEEP_DAYS) { [int]$env:AIRFLOW_DB_KEEP_DAYS } else { 30 }
$before = (Get-Date).ToUniversalTime().AddDays(-$days).ToString('yyyy-MM-dd')
docker exec ioc-airflow airflow db clean --clean-before-timestamp $before --skip-archive --yes 2>&1 | Select-Object -Last 8