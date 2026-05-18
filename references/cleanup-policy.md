# Cleanup Policy

Use this file to classify findings before deleting anything.

## Low Risk

These are usually rebuildable caches or disposable artifacts.

- GPU shader caches
- package manager caches
- temp files
- updater caches clearly separated from active app data
- crash dumps no longer needed for debugging

Typical impact:

- slower first launch
- cache rebuild on next run

## Medium Risk

These are usually safe to remove after exiting the owning app, but they can reset local state.

- browser service worker storage
- browser code cache
- browser extension activity databases
- application sqlite logs
- large app-local caches with user session implications

Typical impact:

- offline cache reset
- background sync reset
- sign-in refresh on some sites
- application rebuilds its local database

## High Risk

Do not directly delete these unless the user explicitly narrows scope and approves the action.

- drive-root protected directories
- `C:\$WINDOWS.~BT`
- `C:\Windows`
- `C:\Program Files`
- `C:\ProgramData`
- `AppData\Local\Packages`
- active repositories, documents, desktops, downloads

## Deletion Method

For user-space cleanup:

- prefer recycle-bin deletion
- verify the target path literally
- stop the owning process before deleting locked files

For high-risk targets:

- report size and purpose
- recommend system-native cleanup tools first
- avoid recursive hard deletion
