#!/usr/bin/env bash
#here we check previous minute apache access log, and send alert
#email if there is too many
set -euo pipefail
shopt -s extglob

threshold=200
email_destination="root"
apache_var_log_dir="/var/log/apache2"
nginx_var_log_dir="/var/log/nginx"
date_previous_minute="$(date -d "1 minutes ago" '+%d/%b/%Y:%H:%M')"

for log_file in "${apache_var_log_dir}/"*"access.log" "${nginx_var_log_dir}/"*"access.log"; do
  count_successful_requests="$(
    grep -Ein ".*\[${date_previous_minute}.*" "$log_file" \
      | grep -Einv ".*\.css .*" \
      | grep -Einv ".*\.js .*" \
      | grep -Einv ".*\.(\.jpg|\.jpeg|\.png|\.svg) .*" \
      | wc -l || true)"
  if [ "$count_successful_requests" -gt "$threshold" ]; then
    printf "%s" "$log_file received $count_successful_requests requests" \
      " in one minute ($date_previous_minute)" \
"
" \
      "Note that this number does not includes css, js and images" \
      | mail -s "HTTP spam alert on $(hostname -f) ($log_file)" \
        "$email_destination"
   fi
done
