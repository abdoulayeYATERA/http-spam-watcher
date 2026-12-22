#!/usr/bin/env bash
#here we check previous minute apache access log, and send alert
#email if there is too many
set -euo pipefail
shopt -s extglob
# unmatched globs expand to nothing (e.g. nginx not installed): the loop skips
# that dir instead of grep-ing a literal "*access.log" path
shopt -s nullglob


my_name=${0##*/}
my_path=$(readlink -f "$0")
top_dir=${my_path%/*}
my_real_name=${my_path##*/}

threshold=200

app_name="http-spam-watcher"
app_version="1.1.1"

opt_folder_path="/opt/http-spam-watcher"
http_spam_watcher_cron_file_path="/etc/cron.d/http-spam-watcher"
http_spam_watcher_script_name="http-spam-watcher.sh"
http_spam_watcher_conf_name="http-spam-watcher.conf"
apache_var_log_dir="/var/log/apache2"
nginx_var_log_dir="/var/log/nginx"

default_config="mail_destination=
mail_sender=
gotify_url=
gotify_app_token=
gotify_priority=
"
default_cron="#m h dom m dow user script
*/10 * * * * root \"${opt_folder_path}/${http_spam_watcher_script_name}\" > /dev/null"

function install() {
  if [ -d "$opt_folder_path" ]; then
    echo "ERROR: $opt_folder_path already exists, please remove it before install"
    exit 1
  fi
  echo "creating \"${opt_folder_path}\" folder"
  mkdir "$opt_folder_path"
  echo "creating \"${opt_folder_path}/${http_spam_watcher_script_name}\""
  cp "${top_dir}/${http_spam_watcher_script_name}" "${opt_folder_path}"
  echo "creating \"${opt_folder_path}/${http_spam_watcher_conf_name}\""
  echo "$default_config" > "${opt_folder_path}/${http_spam_watcher_conf_name}"
  echo "creating \"$http_spam_watcher_cron_file_path\""
  echo "$default_cron" > "$http_spam_watcher_cron_file_path"
  echo "installed with success"
}

function uninstall() {
  echo "removing $http_spam_watcher_cron_file_path"
  [ -f "$http_spam_watcher_cron_file_path" ] && rm "$http_spam_watcher_cron_file_path"
  echo "removing $opt_folder_path folder"
  [ -d "$opt_folder_path" ] && rm -r "$opt_folder_path"
  echo "uninstalled with success"
}

function is_gotify_setup() {
  [ -n "$gotify_app_token" ] \
    && [ -n "$gotify_url" ] \
    && [ -n "$gotify_priority" ] \
    && return 0 \
    || return 1
}

function is_mail_setup() {
  [ -n "$mail_destination" ] \
    && [ -n "$mail_sender" ] \
    && return 0 \
    || return 1
}

gotify_send_message() {
  curl --silent --show-error -X 'POST' \
  "$gotify_url/message" \
  -H 'accept: application/json' \
  -H "X-Gotify-Key: $gotify_app_token" \
  --data-urlencode "title=$1" \
  --data-urlencode "message=$2" \
  --data-urlencode "priority=${gotify_priority}"
}

function send_mail {
  local subject=$1
  local message=$2
  printf "%s" "$2" | mail -s "$1" -r "$mail_sender" "$mail_destination"
}

if [ "${1:-}" = "install" ]; then
    install
    exit 0
fi

if [ "${1:-}" = "uninstall" ]; then
    uninstall
    exit 0
fi

if ! [ -f "${opt_folder_path}/${http_spam_watcher_conf_name}" ]; then
  echo "ERROR: ${opt_folder_path}/${http_spam_watcher_conf_name} not found"
  exit 1
fi

source "${opt_folder_path}/${http_spam_watcher_conf_name}"
#mail_destination=
#mail_sender=
#gotify_priority
#gotify_app_token
#gotify_url

if [ "${1:-}" = "test-notifications" ]; then
    echo "Testing notifications"
    if is_mail_setup; then
    echo "Mail is set up, sending test mail notifications to $mail_sender from $mail_destination"
      send_mail "Test mail notification from $app_name $app_version $(hostname -f)" \
        "This is a test"
    else
      echo "Mail is NOT set up, please edit ${opt_folder_path}/${http_spam_watcher_conf_name}"
    fi

    if is_gotify_setup; then
    echo "Gotify is set up, sending gotify mail notifications"
      gotify_send_message "Test mail notification from $app_name $app_version $(hostname -f)" \
        "This is a test"
    else 
      echo "Gotify is NOT set up please edit ${opt_folder_path}/${http_spam_watcher_conf_name}"
    fi
    exit 0
fi

date_previous_minute="$(LC_ALL=C date -d "1 minutes ago" '+%d/%b/%Y:%H:%M')"

static_request_methods='GET|HEAD|POST|PUT|PATCH|DELETE|OPTIONS|TRACE|CONNECT|PROPFIND|PROPPATCH|MKCOL|COPY|MOVE|LOCK|UNLOCK|ACL|REPORT|SEARCH|PURGE|MKCALENDAR'
static_request_path='\.(css|js|jpe?g|png|svg)([? "])'

for log_file in "${apache_var_log_dir}/"*"access.log" "${nginx_var_log_dir}/"*"access.log"; do
  count_requests="$(
    grep -Ein ".*\[${date_previous_minute}.*" "$log_file" \
      | grep -Eiv "\"(${static_request_methods}) [^\"?]*${static_request_path}" \
      | wc -l || true)"

  if [ "$count_requests" -gt "$threshold" ]; then
    subject="HTTP spam alert on $(hostname -f) ($log_file)"
    message="$log_file received $count_requests requests
in one minute ($date_previous_minute)
Note that this number does not include css, js and images"
    if is_mail_setup; then
      send_mail "$subject" "$message"
    fi

    if is_gotify_setup; then
      gotify_send_message "$subject" "$message"
    fi
 fi
done
