# Linux File Sharing with Permissions

Bash scripts that build a small multi-user file storage and sharing service on Linux, similar to a basic Dropbox, using only users, groups and file permissions.

## What it does

### `make_storage_drive_structure.sh`
Creates the whole storage system from scratch:

- A `storage/` root with a folder per user (`user1`, `user2`, `user3`), each with `own_files/` and `shared_with_me/`
- System users `storageadmin`, `user1`, `user2`, `user3` (created without passwords) and the groups needed to manage access
- Example files, plus files shared between users:
  - a **read-only** share (user1 → user2 and user3)
  - a **read-write** share (user3 → user2)
- Ownership and permissions so that:
  - only `storageadmin` can create or delete folders directly under `storage/`
  - each user can create and edit files only in their own `own_files/`
  - users can list the other users but cannot see inside their folders
  - shared files reflect the owner's changes and respect read-only or read-write access

### `share_file_read_only.sh`
Shares a file read-only with another user:

```bash
sudo bash share_file_read_only.sh <owner> <file> <recipient> <new_name>
```

## Usage

Run on a test Linux machine (Debian or Ubuntu) or WSL with sudo rights. The first script creates real system users and **deletes any existing `storage/` folder** in the current directory.

```bash
sudo bash make_storage_drive_structure.sh

# user2 shares file3 with user3, who sees it as file7
sudo bash share_file_read_only.sh user2 file3 user3 file7
```

## Tech stack

Bash, Linux users/groups, `chmod`/`chown`/`chgrp`, hard links

## Team

Built by Sean Dureke and Fredrick Tamilore Oloyede as university coursework.
