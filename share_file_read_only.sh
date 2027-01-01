#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: Run this script with sudo."
  exit 1
fi

if [[ $# -ne 4 ]]; then
  echo "Usage: $0 <sharing_user> <file_name> <target_user> <new_name>"
  echo "Example: $0 user2 file3 user3 file7"
  exit 1
fi

sharing_user="$1"
file_name="$2"
target_user="$3"
new_name="$4"

# Validate users exist
if ! id "${sharing_user}" >/dev/null 2>&1; then
  echo "ERROR: user '${sharing_user}' does not exist"
  exit 1
fi
if ! id "${target_user}" >/dev/null 2>&1; then
  echo "ERROR: user '${target_user}' does not exist"
  exit 1
fi

src="storage/${sharing_user}/own_files/${file_name}"
dst_dir="storage/${target_user}/shared_with_me"
dst="${dst_dir}/${new_name}"

if [[ ! -f "${src}" ]]; then
  echo "ERROR: source file not found: ${src}"
  exit 1
fi
if [[ ! -d "${dst_dir}" ]]; then
  echo "ERROR: destination folder not found: ${dst_dir}"
  exit 1
fi

# Create a per-share group to grant read-only access to the target user
# (Keep it simple + deterministic; file names here are simple.)
group_name="ro_${sharing_user}_${file_name}"

if ! getent group "${group_name}" >/dev/null 2>&1; then
  groupadd "${group_name}"
fi

# Ensure target user is in the group
usermod -a -G "${group_name}" "${target_user}"

# Set file group + permissions: owner keeps rw, group gets r, others none
chgrp "${group_name}" "${src}"
chmod 0640 "${src}"

# Create hard-link in target user's shared_with_me
rm -f "${dst}"
ln "${src}" "${dst}"

echo "OK: shared ${src} -> ${dst} (read-only)"
