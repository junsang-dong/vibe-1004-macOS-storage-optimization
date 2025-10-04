# macOS Storage Cleanup & Optimization
_For Apple Silicon (M‑series) • macOS Sequoia 15.x tested • Safe, step‑by‑step_

> This guide helps you reclaim disk space **safely** by targeting common sources of “**System Data**” bloat: caches, logs, Time Machine local snapshots, app leftovers (Xcode, Docker), iOS backups, etc.

---

## TL;DR – Quick Wins
1. **Empty Trash** and **Restart** (Finder recalculates “System Data”).  
2. Run the cleanup script with preview:  
   ```bash
   bash ~/Downloads/clean_system_data_v2.command --dry-run
   ```
3. If OK, run without `--dry-run`. A log is saved to: `~/Desktop/SystemDataCleanup_YYYY-MM-DD_HH-MM-SS.log`.

- Script download: **[clean_system_data_v2.command](sandbox:/mnt/data/clean_system_data_v2.command)**

---

## Before You Begin (Safety)
- **Back up** important data (Time Machine/Cloud).  
- Ensure you have an **admin account** (some steps need `sudo`).  
- These steps delete **caches, logs, temp files, snapshots**—they are **rebuildable**.  
- If you use corporate devices with endpoint protection, some folders may be **protected**; you might need Full Disk Access for Terminal: `System Settings → Privacy & Security → Full Disk Access`.

---

## Use the One‑Click Script
1. Download the script and place it in `~/Downloads` or Desktop.  
2. Make it executable (first time only):
   ```bash
   chmod +x ~/Downloads/clean_system_data_v2.command
   ```
3. **Preview** (no deletions):
   ```bash
   bash ~/Downloads/clean_system_data_v2.command --dry-run
   ```
4. **Run** (with confirmations per step):
   ```bash
   bash ~/Downloads/clean_system_data_v2.command
   ```
5. Review the log on your Desktop for exactly what changed.

### What the Script Cleans (each step asks for confirmation)
- **User caches & logs:** `~/Library/Caches`, `~/Library/Logs`  
- **Common app caches:** VS Code, Chrome, Slack, Zoom  
- **Mail attachment cache:** `~/Library/Containers/com.apple.mail/.../Mail Downloads`  
- **iOS device backups:** `~/Library/Application Support/MobileSync/Backup`  
- **Xcode build artifacts:** `~/Library/Developer/Xcode/DerivedData`, `.../Archives`  
- **Homebrew caches** (`brew cleanup`) – if Homebrew is installed  
- **Docker leftovers** (when Docker Desktop was removed)  
- **System caches & logs:** `/Library/Caches`, rotate `/private/var/log` via `periodic`  
- **Time Machine local snapshots** via `tmutil`

---

## Manually Find Big Folders (Optional)
Use `du` to list largest directories:
```bash
# User Library
du -h -d 1 ~/Library 2>/dev/null | sort -hr | head -20

# System Library (requires sudo)
sudo du -h -d 1 /Library 2>/dev/null | sort -hr | head -20

# System temp/var (requires sudo)
sudo du -h -d 1 /private/var 2>/dev/null | sort -hr | head -20
```
**Hot spots:** `/private/var/folders`, `/private/var/log`, `/private/var/tmp`, `~/Library/Application Support/*`, `~/Library/Caches/*`.

> Tip: A visual treemap tool like **GrandPerspective** helps you spot giant folders at a glance.

---

## Manual Cleanup Commands (Granular)
> Only use what you need. All are safe for normal use; they remove rebuildable data.

### 1) User caches & logs
```bash
rm -rf ~/Library/Caches/*
rm -rf ~/Library/Logs/*
```

### 2) Common app caches (examples)
```bash
# VS Code
rm -rf ~/Library/Application\ Support/Code/Cache
rm -rf ~/Library/Application\ Support/Code/CachedData

# Chrome (per profile)
rm -rf ~/Library/Application\ Support/Google/Chrome/Default/Service\ Worker/CacheStorage
rm -rf ~/Library/Application\ Support/Google/Chrome/Default/Code\ Cache

# Slack, Zoom
rm -rf ~/Library/Application\ Support/Slack/Cache
rm -rf ~/Library/Application\ Support/Slack/Service\ Worker/CacheStorage
rm -rf ~/Library/Application\ Support/zoom.us/Data/Cache
```

### 3) Mail attachments cache
```bash
rm -rf ~/Library/Containers/com.apple.mail/Data/Library/Mail\ Downloads/*
```

### 4) iOS device backups
```bash
du -sh ~/Library/Application\ Support/MobileSync/Backup 2>/dev/null
rm -rf ~/Library/Application\ Support/MobileSync/Backup/*
```

### 5) Xcode artifacts (if installed)
```bash
du -sh ~/Library/Developer/Xcode/DerivedData 2>/dev/null
du -sh ~/Library/Developer/Xcode/Archives 2>/dev/null
rm -rf ~/Library/Developer/Xcode/DerivedData/*
rm -rf ~/Library/Developer/Xcode/Archives/*
```

### 6) Homebrew caches (if installed)
```bash
brew cleanup --prune=all -s
rm -rf ~/Library/Caches/Homebrew
sudo rm -rf /Library/Caches/Homebrew
```

### 7) Docker leftovers
```bash
rm -rf ~/Library/Containers/com.docker.docker
rm -rf ~/Library/Group\ Containers/group.com.docker
rm -rf ~/Library/Logs/Docker\ Desktop
```

### 8) System caches & logs (sudo)
```bash
sudo rm -rf /Library/Caches/*
sudo periodic daily weekly monthly
sudo rm -rf /private/var/log/*.gz /private/var/log/*.bz2 /private/var/log/asl/* 2>/dev/null || true
```

### 9) Time Machine local snapshots
```bash
tmutil listlocalsnapshots /
# Delete all snapshots (iterate each ID):
for s in $(tmutil listlocalsnapshots / | sed -e 's/com.apple.TimeMachine.//'); do
  sudo tmutil deletelocalsnapshots "$s"
done
```

---

## Fixing “System Data” That Reappears
- **Local snapshots**: Re‑run the `tmutil` step if Time Machine is enabled.  
- **Spotlight reindex** (rare, but can help Finder’s size calc):
  ```bash
  sudo mdutil -E /
  ```
- **iCloud Drive**: Large pending downloads/uploads may be counted; let sync finish or pause/disable “Optimize Mac Storage” temporarily to verify.  
- **Virtualization / Containers**: Hidden images (Docker/Pods) can be large; confirm their locations.  

---

## Troubleshooting
- **`operation not permitted`** → Give Terminal **Full Disk Access** (Privacy & Security).  
- **`command not found`** → Ensure tools exist (`brew`, `tmutil`). Skip related steps.  
- **Line‑ending issues when running `.command`** → Convert to UNIX:
  ```bash
  perl -pi -e 's/\r$//' ~/Downloads/clean_system_data_v2.command
  chmod +x ~/Downloads/clean_system_data_v2.command
  ```
- **Not enough space even after cleanup** → Check large user folders (Videos, Photos, `~/Downloads`) and consider offloading to external/iCloud.

---

## Verify Free Space
```bash
df -h / | tail -1
```

---

## Maintenance Rhythm (Suggested)
- **Monthly**: User & app caches, periodic scripts.  
- **Quarterly**: Xcode/Homebrew cleanups, Docker leftovers.  
- **After big OS updates**: Restart; re‑run inventory and tidy again.

---

## Credits & Notes
- This guide was prepared for an M1 Mac mini (8GB/256GB).  
- All commands target **rebuildable** data; nevertheless, **back up first**.  
- Use at your own discretion; corporate devices may restrict some paths.

**Happy cleaning!** ✨
