$raw = [Console]::In.ReadToEnd()
$j = $raw | ConvertFrom-Json
$esc = [char]27
$reset = "$esc[0m"
$inv = [Globalization.CultureInfo]::InvariantCulture

# 6:40pm, or 5am on the hour
function Format-Clock([DateTimeOffset]$t) {
  $f = if ($t.Minute -eq 0) { '%h' } else { 'h:mm' }
  return $t.ToString($f, $inv) + $t.ToString('tt', $inv).ToLower()
}

# Usage bar (green, yellow from 50%, red from 80%) with a thin white marker showing how far
# through the window we are: a fill ahead of the marker means usage is outpacing time.
function Bar($win, [double]$hours) {
  $p = [math]::Max(0, [math]::Min(100, [double]$win.used_percentage))
  $w = 10
  $filled = [int][math]::Round($p / 100 * $w)
  # Every cell has a background colour (the fill colour, or dark grey behind the dotted
  # unused part), so the marker sits on top of the bar with no gap around it.
  if ($p -ge 80) { $c = "$esc[31m"; $bg = "$esc[41m" } elseif ($p -ge 50) { $c = "$esc[33m"; $bg = "$esc[43m" } else { $c = "$esc[32m"; $bg = "$esc[42m" }
  $track = "$esc[48;5;236m"
  $mark = -1
  if ($win.resets_at) {
    $end = [DateTimeOffset]::FromUnixTimeSeconds([int64]$win.resets_at)
    $frac = ([DateTimeOffset]::Now - $end.AddHours(-$hours)).TotalHours / $hours
    $mark = [math]::Min($w - 1, [int][math]::Floor([math]::Max(0.0, [math]::Min(1.0, $frac)) * $w))
  }
  $bar = ''
  for ($i = 0; $i -lt $w; $i++) {
    $used = $i -lt $filled
    $cell = if ($used) { $bg } else { $track }
    if ($i -eq $mark) { $bar += "$cell$esc[97m" + [char]0x2502 }
    elseif ($used) { $bar += "$cell " }
    else { $bar += "$cell$c" + [char]0x2591 }
  }
  return ("{0}{1} {2}{3:N0}%{4}" -f $bar, $reset, $c, $p, $reset)
}

function ResetAt($win, [bool]$withDate) {
  if (-not $win.resets_at) { return "" }
  $t = [DateTimeOffset]::FromUnixTimeSeconds([int64]$win.resets_at).ToLocalTime()
  $when = if ($withDate) { $t.ToString('MMM d', $inv) + ' ' + (Format-Clock $t) } else { Format-Clock $t }
  return " $esc[90m" + [char]0x21BB + " $when$reset"
}

$parts = @()
$parts += "$esc[36m$($j.model.display_name)$reset"

$ctx = $j.context_window.used_percentage
if ($null -ne $ctx) { $parts += ("ctx {0:N0}%" -f [double]$ctx) } else { $parts += "ctx 0%" }

$rl = $j.rate_limits
if ($rl) {
  try { $rl | ConvertTo-Json -Depth 5 -Compress | Set-Content -Encoding utf8 "$env:USERPROFILE\.claude\usage-cache.json" } catch {}
}
if ($rl -and $rl.five_hour) { $parts += "5h " + (Bar $rl.five_hour 5) + (ResetAt $rl.five_hour $false) }
if ($rl -and $rl.seven_day) { $parts += "7d " + (Bar $rl.seven_day 168) + (ResetAt $rl.seven_day $true) }

$line2 = @()
$dir = $j.workspace.current_dir
if (-not $dir) { $dir = $j.cwd }
if ($dir) {
  $line2 += "$esc[34m$dir$reset"
  $branch = & git --no-optional-locks -C $dir symbolic-ref --short HEAD 2>$null
  if (-not $branch) { $branch = & git --no-optional-locks -C $dir rev-parse --short HEAD 2>$null }
  if ($branch) { $line2 += "$esc[35m$([char]0x2387) $branch$reset" }
}

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Write-Output ($parts -join " | ")
if ($line2.Count -gt 0) { Write-Output ($line2 -join " | ") }
