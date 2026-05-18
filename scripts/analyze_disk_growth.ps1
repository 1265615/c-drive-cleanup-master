param(
    [string]$BasePath = "C:\Users",
    [int]$Days = 7,
    [int]$Top = 20
)

$ErrorActionPreference = "SilentlyContinue"

$cutoff = (Get-Date).AddDays(-1 * $Days)

function Get-FileBytes {
    param([System.IO.FileInfo[]]$Files)
    $sum = ($Files | Measure-Object Length -Sum).Sum
    if ($null -eq $sum) { return 0 }
    return $sum
}

Write-Output "== Capacity =="
$drive = Get-PSDrive -Name C
[pscustomobject]@{
    UsedGB  = [math]::Round(($drive.Used / 1GB), 2)
    FreeGB  = [math]::Round(($drive.Free / 1GB), 2)
    TotalGB = [math]::Round((($drive.Used + $drive.Free) / 1GB), 2)
} | Format-Table -AutoSize

Write-Output ""
Write-Output "== Largest Directories Under $BasePath =="
Get-ChildItem $BasePath -Force -Directory |
    ForEach-Object {
        $files = Get-ChildItem $_.FullName -Recurse -Force -File
        [pscustomobject]@{
            Path   = $_.FullName
            SizeGB = [math]::Round((Get-FileBytes -Files $files) / 1GB, 2)
        }
    } |
    Sort-Object SizeGB -Descending |
    Select-Object -First $Top |
    Format-Table -Wrap -AutoSize

Write-Output ""
Write-Output "== Recent Growth Last $Days Days =="
Get-ChildItem $BasePath -Force -Directory |
    ForEach-Object {
        $files = Get-ChildItem $_.FullName -Recurse -Force -File
        $recent = $files | Where-Object { $_.LastWriteTime -ge $cutoff }
        [pscustomobject]@{
            Path            = $_.FullName
            RecentWriteGB   = [math]::Round((Get-FileBytes -Files $recent) / 1GB, 2)
            RecentFileCount = @($recent).Count
            LatestWrite     = ($files | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime
        }
    } |
    Sort-Object RecentWriteGB -Descending |
    Select-Object -First $Top |
    Format-Table -Wrap -AutoSize

Write-Output ""
Write-Output "== Recent File Types Last $Days Days =="
Get-ChildItem $BasePath -Recurse -Force -File |
    Where-Object { $_.LastWriteTime -ge $cutoff } |
    Group-Object Extension |
    ForEach-Object {
        $ext = if ([string]::IsNullOrWhiteSpace($_.Name)) { "[no extension]" } else { $_.Name }
        [pscustomobject]@{
            Extension = $ext
            Count     = $_.Count
            SizeGB    = [math]::Round((Get-FileBytes -Files $_.Group) / 1GB, 2)
        }
    } |
    Sort-Object SizeGB -Descending |
    Select-Object -First $Top |
    Format-Table -AutoSize
