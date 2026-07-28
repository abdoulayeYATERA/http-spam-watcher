#!/bin/bash
set -euo pipefail
#extend globbing
shopt -s extglob

my_name=${0##*/}
my_path=$(readlink -f "$0")
top_dir=${my_path%/*}
my_real_name=${my_path##*/}

opt_folder_path="/opt/http-spam-watcher"
http_spam_watcher_cron_file_path="/etc/cron.d/http-spam-watcher"
echo "removing $http_spam_watcher_cron_file_path"
[ -f "$http_spam_watcher_cron_file_path" ] && rm "$http_spam_watcher_cron_file_path"
echo "removing $opt_folder_path folder"
[ -d "$opt_folder_path" ] && rm -r "$opt_folder_path"
echo "uninstalled with success"
