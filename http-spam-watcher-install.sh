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
http_spam_watcher_script_name="http-spam-watcher.sh"
http_spam_watcher_uninstall_script_name="http-spam-watcher-uninstall.sh"


if [ -d "$opt_folder_path" ]; then
  echo "ERROR: $opt_folder_path already exists, please remove it before install"
  exit 1
fi
mkdir "$opt_folder_path"
echo "creating \"${opt_folder_path}\" folder"
cp "${top_dir}/${http_spam_watcher_script_name}" "${opt_folder_path}"
echo "creating \"${top_dir}/${http_spam_watcher_uninstall_script_name}\""
cp "${top_dir}/${http_spam_watcher_uninstall_script_name}" "${opt_folder_path}"
echo "creating \"$http_spam_watcher_cron_file_path\""
cat << _EOF_ > "$http_spam_watcher_cron_file_path"
m h dom m dow user script
*/10 * * * * root "${opt_folder_path}/${http_spam_watcher_script_name}"
_EOF_
echo "installed with success"
