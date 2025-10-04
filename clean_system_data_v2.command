#!/bin/bash
set -euo pipefail
DRY_RUN=false
if [[ "${1:-}" == "--dry-run" ]]; then DRY_RUN=true; fi
NOW="$(date +"%Y-%m-%d_%H-%M-%S")"
LOGFILE="$HOME/Desktop/SystemDataCleanup_$NOW.log"
mkdir -p "$HOME/Desktop"
exec > >(tee -a "$LOGFILE") 2>&1
echo "=============================================="
echo "  macOS System Data Cleanup  |  $NOW"
echo "  Log: $LOGFILE"
echo "  Dry-run: $DRY_RUN"
echo "=============================================="
echo
confirm () { local msg="$1"; while true; do read -r -p "$msg [y/N] " yn; case "$yn" in [Yy]* ) return 0;; [Nn]*|"" ) return 1;; * ) echo "Please answer y or n.";; esac; done; }
run_cmd () { local cmd="$1"; if $DRY_RUN; then echo "DRY-RUN: $cmd"; else echo "RUN: $cmd"; eval "$cmd"; fi; }
section () { echo; echo "----------------------------------------------"; echo "$1"; echo "----------------------------------------------"; }
section "0) Inventory – top disk consumers (this may take a moment)"
echo; echo "User Library (~/Library):"
du -h -d 1 "$HOME/Library" 2>/dev/null | sort -hr | head -20 || true
echo; echo "/Library:"
sudo du -h -d 1 /Library 2>/dev/null | sort -hr | head -20 || true
echo; echo "/private/var:"
sudo du -h -d 1 /private/var 2>/dev/null | sort -hr | head -20 || true
section "1) Clean user caches & logs (~Library/Caches, ~Library/Logs)"
if confirm "Delete user caches and logs? (safe; they will be rebuilt)"; then
  run_cmd 'rm -rf "$HOME/Library/Caches/"*'
  run_cmd 'rm -rf "$HOME/Library/Logs/"*'
else echo "Skipped user caches/logs."; fi
section "2) Clean common app caches (VS Code, Chrome, Slack, Zoom)"
if confirm "Delete common app caches?"; then
  run_cmd 'rm -rf "$HOME/Library/Application Support/Code/Cache"'
  run_cmd 'rm -rf "$HOME/Library/Application Support/Code/CachedData"'
  run_cmd 'rm -rf "$HOME/Library/Application Support/Google/Chrome/Default/Service Worker/CacheStorage"'
  run_cmd 'rm -rf "$HOME/Library/Application Support/Google/Chrome/Default/Code Cache"'
  run_cmd 'rm -rf "$HOME/Library/Application Support/Slack/Cache"'
  run_cmd 'rm -rf "$HOME/Library/Application Support/Slack/Service Worker/CacheStorage"'
  run_cmd 'rm -rf "$HOME/Library/Application Support/zoom.us/Data/Cache"'
else echo "Skipped app caches."; fi
section "3) Mail attachments cache (Mail Downloads)"
if confirm "Delete Mail Downloads cache?"; then
  run_cmd 'rm -rf "$HOME/Library/Containers/com.apple.mail/Data/Library/Mail Downloads/"*'
else echo "Skipped Mail Downloads."; fi
section "4) iOS backups (MobileSync/Backup) – sometimes very large"
if [[ -d "$HOME/Library/Application Support/MobileSync/Backup" ]]; then
  du -sh "$HOME/Library/Application Support/MobileSync/Backup" 2>/dev/null || true
  if confirm "Delete all local iOS device backups?"; then
    run_cmd 'rm -rf "$HOME/Library/Application Support/MobileSync/Backup/"*'
  else echo "Skipped MobileSync backups."; fi
else echo "No MobileSync/Backup folder found."; fi
section "5) Xcode DerivedData & Archives (if Xcode present)"
if [[ -d "$HOME/Library/Developer/Xcode" ]]; then
  du -sh "$HOME/Library/Developer/Xcode/DerivedData" 2>/dev/null || true
  du -sh "$HOME/Library/Developer/Xcode/Archives" 2>/dev/null || true
  if confirm "Delete DerivedData and Archives? (safe; rebuildable)"; then
    run_cmd 'rm -rf "$HOME/Library/Developer/Xcode/DerivedData/"*'
    run_cmd 'rm -rf "$HOME/Library/Developer/Xcode/Archives/"*'
  else echo "Skipped Xcode cleanup."; fi
else echo "Xcode folder not found, skipping."; fi
section "6) Homebrew caches (if Homebrew is installed)"
if command -v brew >/dev/null 2>&1; then
  brew --version || true
  if confirm "Run 'brew cleanup --prune=all' and remove cache?"; then
    run_cmd 'brew cleanup --prune=all -s'
    run_cmd 'rm -rf "$HOME/Library/Caches/Homebrew"'
    run_cmd 'sudo rm -rf "/Library/Caches/Homebrew"'
  else echo "Skipped Homebrew cleanup."; fi
else echo "Homebrew not found, skipping."; fi
section "7) Docker leftovers (if Docker Desktop was removed)"
if confirm "Attempt to remove common Docker leftover folders?"; then
  run_cmd 'rm -rf "$HOME/Library/Containers/com.docker.docker"'
  run_cmd 'rm -rf "$HOME/Library/Group Containers/group.com.docker"'
  run_cmd 'rm -rf "$HOME/Library/Logs/Docker Desktop"'
else echo "Skipped Docker leftovers."; fi
section "8) System caches & logs (/Library/Caches, /private/var/log)"
if confirm "Delete system caches & rotate logs? (requires sudo)"; then
  run_cmd 'sudo rm -rf /Library/Caches/*'
  run_cmd 'sudo periodic daily weekly monthly'
  run_cmd 'sudo rm -rf /private/var/log/*.gz /private/var/log/*.bz2 /private/var/log/asl/* || true'
else echo "Skipped system caches/logs."; fi
section "9) Time Machine local snapshots (often huge)"
if command -v tmutil >/dev/null 2>&1; then
  echo "Existing local snapshots:"
  tmutil listlocalsnapshots / || true
  if confirm "Delete ALL local Time Machine snapshots?"; then
    for s in $(tmutil listlocalsnapshots / | sed -e 's/com.apple.TimeMachine.//'); do
      run_cmd "sudo tmutil deletelocalsnapshots $s"
    done
  else echo "Skipped deleting local snapshots."; fi
else echo "tmutil not found; skipping."; fi
section "10) Final check"
echo "Recalculating free space…"
df -h / | tail -1
echo; echo "Tip: Restart your Mac so Finder recalculates 'System Data'."
echo "Log saved to: $LOGFILE"
echo "Done. ✅"
