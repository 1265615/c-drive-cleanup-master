---
name: c-drive-cleanup-master
description: Use when Windows C drive space drops unexpectedly, storage usage grows over days or weeks, or the user asks what is safe to clean on a Windows machine. Analyze disk usage with size trees, recent-growth windows, file-type clustering, and process/config correlation, then produce a recycle-bin-first cleanup plan with low, medium, and high risk buckets.
---

# C Drive Cleanup Master

## Overview

Use this skill to investigate Windows disk growth before deleting anything. Build a storage-growth picture first, then recommend cleanup in risk order, preferring recycle-bin deletion for user-space caches and refusing direct recursive deletion of drive-root or protected system directories.

## Requirements

This skill is designed for Windows hosts and assumes:

- PowerShell is available
- the agent can read the target filesystem paths
- the agent can inspect running Windows processes

No third-party Python or Node packages are required for the bundled analysis script.

Optional capabilities:

- recycle-bin deletion support for safe cleanup
- administrator privileges for some process inspection or system-native cleanup flows
- Git only if the user wants to version or publish the skill itself

If these assumptions are not met, say so explicitly before running the workflow. Do not pretend the script can analyze a path it cannot read. If the environment is not Windows, explain that the bundled script is Windows-specific and either adapt the workflow conceptually or ask the user whether they want a platform-specific variant.

## Workflow

1. Measure current capacity.
2. Build a directory size tree.
3. Measure recent growth over 3-7 days.
4. Cluster recent growth by file type.
5. Correlate hot paths with running processes and app configs.
6. Perform root cause analysis.
7. Grade cleanup candidates by risk.
8. Delete only after identifying the target and expected impact.

## Step 1: Measure Capacity

Start with the drive-level picture so the report uses actual numbers instead of guesses.

```powershell
$drive = Get-PSDrive -Name C
[pscustomobject]@{
  UsedGB  = [math]::Round(($drive.Used / 1GB), 2)
  FreeGB  = [math]::Round(($drive.Free / 1GB), 2)
  TotalGB = [math]::Round((($drive.Used + $drive.Free) / 1GB), 2)
}
```

Report the current used, free, and total space first.

## Step 2: Build a Size Tree

Find the largest directories before focusing on time windows. Start at `C:\Users\<user>` and `AppData`, then drill down into the largest branches.

Use the bundled script for repeatable analysis:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\analyze_disk_growth.ps1 -BasePath 'C:\Users\hh\AppData' -Days 7
```

When drilling down manually, prioritize:

- `AppData\Local`
- `AppData\Roaming`
- browser profile directories
- development caches (`npm-cache`, `pip`, `uv`, `CrashDumps`, `.codex`)
- game launchers and chat clients

If PowerShell execution is blocked, explain that the workflow can still be followed manually with native shell commands, but the bundled script will not run until execution policy or script permissions allow it.

## Step 3: Measure Recent Growth

Do not rely only on total size. A directory can be huge but inactive. Compute recent growth over 3, 5, and 7 days to separate old occupancy from current growth.

Questions to answer:

- Which directories wrote the most bytes in the last week?
- Which large files were modified recently?
- Is this a single-file spike or many small files?

Prefer `3` days for "suddenly today/yesterday" and `7` days for "recently" unless the user asks otherwise.

## Step 4: Cluster by File Type

Group recent files by extension to understand what kind of growth happened.

Useful signals:

- `[no extension]`, `.sqlite`, `.db`, `.db-wal`: app databases
- `.log`, `.jsonl`, `.dmp`: logs or crash artifacts
- `.nvph`, `.ushaderprecache`, `D3DSCache`: GPU shader caches
- browser `Cache_Data`, `Service Worker`, `Code Cache`: browser and PWA caches
- `.exe`, updater directories: application updates or cached installers

Use this to classify growth as cache, database, logs, crashes, model downloads, or installer residue.

## Step 5: Correlate with Processes and Config

When a directory keeps regrowing, inspect the application behind it.

Examples:

- `Edge\User Data\Default\ExtensionActivityEdge` -> inspect `msedge` background processes and extension settings
- `.git\objects` growth -> inspect `git` processes and parent command lines
- `.codex` growth -> inspect session, sqlite, and temp files
- `NVIDIA\DXCache` -> confirm it is shader cache rather than driver installers

Check:

- running processes
- parent process command lines
- app config files such as browser `Local State` or `Preferences`
- extension directories or local extension settings for recent writes

## Step 6: Root Cause Analysis

Do not stop at "what is large." Explain why it grew and whether it will grow back.

For each major growth source, classify it into one of these patterns:

- active cache rebuild
- background process or extension loop
- updater or installer residue
- long-lived logs or sqlite databases
- crash dump accumulation
- user-created large artifacts
- stale system residue

For each top growth source, answer:

1. What path grew?
2. What process, app, extension, or subsystem owns it?
3. Is the growth active, stale, or one-time?
4. If cleaned, will it likely regrow?
5. What change would prevent recurrence?

Examples:

- `Edge\User Data\Default\ExtensionActivityEdge` -> likely extension activity database; correlate with `msedge` background processes and recently active extensions
- `NVIDIA\DXCache` -> shader cache rebuild driven by GPU workloads; safe to clean but will regrow
- `.git\objects` -> repository object growth; correlate with live `git` command lines and parent processes
- `.codex\logs_2.sqlite` -> application log growth; correlate with session volume and logging behavior

If the evidence is insufficient to identify the owner confidently, say so and report the leading hypotheses instead of overstating certainty.

## Step 7: Grade Cleanup Candidates by Risk

Always present cleanup in three buckets.

### Low Risk

Safe to recommend first. Usually rebuilds automatically.

- shader caches (`NVIDIA\DXCache`, `D3DSCache`)
- temporary files
- package manager caches (`npm-cache`, `pip`, `uv`)
- old updater caches clearly tied to unused installers

### Medium Risk

Usually safe, but app behavior may reset or rebuild data.

- browser `Service Worker`
- browser `Code Cache`
- browser activity databases such as `ExtensionActivityEdge`
- app sqlite logs
- crash dumps

Explain the likely side effect before cleanup, such as slower first launch, sign-in refresh, or cache rebuild.

### High Risk

Report, but do not directly delete unless the user narrows scope and explicitly approves.

- drive-root system directories
- `C:\$WINDOWS.~BT`
- `C:\Windows`, `C:\Program Files`, `C:\ProgramData`
- `AppData\Local\Packages`
- user documents, project repos, or active workspaces

## Deletion Rules

Prefer recycle-bin deletion for user-space files and directories.

On Windows:

- Use recycle-bin workflows instead of `del`, `rm`, or permanent `Remove-Item`
- Refuse direct recursive deletion of drive-root targets and protected system directories
- If the user asks to partially clean a cache, prefer "oldest half by timestamp" or a narrowed subtree

If a target is currently in use:

- stop the owning process first if the user approves
- verify the process is gone
- delete
- re-check whether the file immediately regrows

If recycle-bin deletion is unavailable in the current environment, do not silently fall back to permanent deletion. Say that the cleanup target was identified but a recycle-bin-safe delete method is missing.

## Output Format

End with a short report containing:

1. Current C drive used/free numbers
2. Top recent-growth sources
3. Root cause findings for each major source:
   - what grew
   - why it grew
   - whether it will regrow
   - how to prevent recurrence
4. A cleanup priority table:
   - low risk, high reward
   - medium risk, explain impact
   - high risk, report only
5. Suggested next action

Use the template in `assets/cleanup-report-template.md` when you want a reusable structure.

## Resources

- `scripts/analyze_disk_growth.ps1`
  Use for repeatable size-tree, recent-growth, and file-type reports on Windows PowerShell hosts.
- `references/cleanup-policy.md`
  Use when deciding whether a candidate belongs in low, medium, or high risk.
- `assets/cleanup-report-template.md`
  Use as a concise user-facing report format.
