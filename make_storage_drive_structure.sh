#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: Run this script with sudo."
  exit 1
fi

# ---------- helpers ----------
ensure_user() {
  local u="$1"
  if ! id "$u" >/dev/null 2>&1; then
    adduser --disabled-password --gecos automatic "$u" >/dev/null
  fi
}

ensure_group() {
  local g="$1"
  if ! getent group "$g" >/dev/null 2>&1; then
    groupadd "$g"
  fi
}

add_user_to_group() {
  local u="$1" g="$2"
  usermod -a -G "$g" "$u"
}

safe_ln_hard() {
  local src="$1" dst="$2"
  rm -f "$dst"
  ln "$src" "$dst"
}

# ---------- users (created without passwords) ----------
ensure_user "storageadmin"
ensure_user "user1"
ensure_user "user2"
ensure_user "user3"

# ---------- groups for sharing ----------
# Read-only sharing of user1/file1 with user2 and user3
ensure_group "file1_ro"
add_user_to_group "user2" "file1_ro"
add_user_to_group "user3" "file1_ro"

# Read-write sharing of user3/file6 with user2
ensure_group "u2_u3_rw"
add_user_to_group "user2" "u2_u3_rw"
add_user_to_group "user3" "u2_u3_rw"

# ---------- storage layout ----------
# Starts from scratch: removes any existing ./storage
rm -rf storage
mkdir -p storage
chown storageadmin:storageadmin storage
chmod 0755 storage # users can list storage/ but cannot create anything in it

for u in user1 user2 user3; do
  mkdir -p "storage/${u}/own_files" "storage/${u}/shared_with_me"

  # User root dir: the user can list it, but cannot create files here
  chown "${u}:${u}" "storage/${u}"
  chmod 0500 "storage/${u}"

  # own_files: the user can create and edit here
  chown "${u}:${u}" "storage/${u}/own_files"
  chmod 0700 "storage/${u}/own_files"

  # shared_with_me: owned by root so the user cannot chmod it or add files
  chown root:root "storage/${u}/shared_with_me"
  chmod 0555 "storage/${u}/shared_with_me"
done

# ---------- create files with content ----------
echo "content of file1" > "storage/user1/own_files/file1"
echo "content of file2" > "storage/user1/own_files/file2"
echo "content of file3" > "storage/user2/own_files/file3"
echo "content of file4" > "storage/user2/own_files/file4"
echo "content of file5" > "storage/user3/own_files/file5"
echo "content of file6" > "storage/user3/own_files/file6"

chown user1:user1 "storage/user1/own_files/file1" "storage/user1/own_files/file2"
chown user2:user2 "storage/user2/own_files/file3" "storage/user2/own_files/file4"
chown user3:user3 "storage/user3/own_files/file5" "storage/user3/own_files/file6"

# Default: only the owner can read and write
chmod 0600 "storage/user1/own_files/file2"
chmod 0600 "storage/user2/own_files/file3" "storage/user2/own_files/file4"
chmod 0600 "storage/user3/own_files/file5"

# file1: user1 can edit; user2 and user3 can only read, through the group
chgrp file1_ro "storage/user1/own_files/file1"
chmod 0640 "storage/user1/own_files/file1"

# file6: user3 and user2 can both edit, through the group
chgrp u2_u3_rw "storage/user3/own_files/file6"
chmod 0660 "storage/user3/own_files/file6"

# ---------- create required shares using hard links ----------
safe_ln_hard "storage/user1/own_files/file1" "storage/user2/shared_with_me/data_user1"
safe_ln_hard "storage/user1/own_files/file1" "storage/user3/shared_with_me/info_from_user1"
safe_ln_hard "storage/user3/own_files/file6" "storage/user2/shared_with_me/working_document_with_user3"

echo "OK: storage drive structure created under ./storage"
