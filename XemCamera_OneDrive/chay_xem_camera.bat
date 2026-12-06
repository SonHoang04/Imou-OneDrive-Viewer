@echo off
setlocal
title Xem lai camera - may chu web cuc bo (dong cua so nay de tat)
cd /d "%~dp0"
if not exist "%~dp0index.html" (
  echo Khong thay file index.html. Hay de file nay chung thu muc voi index.html.
  pause
  exit /b 1
)
set "CAMBAT=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:CAMBAT); $i=$t.IndexOf('#'+'PS_START'); Invoke-Expression $t.Substring($i)"
echo.
pause
exit /b

#PS_START
# May chu web nho chi phuc vu thu muc nay, chi nhan ket noi tu chinh may tinh (localhost).
$ErrorActionPreference = 'Stop'
$port = 8765
$root = [IO.Path]::GetFullPath((Split-Path -Parent $env:CAMBAT)).TrimEnd([IO.Path]::DirectorySeparatorChar)
$rootSep = $root + [IO.Path]::DirectorySeparatorChar
$url = "http://localhost:$port/"
$mime = @{ '.html' = 'text/html; charset=utf-8'; '.htm' = 'text/html; charset=utf-8'; '.js' = 'text/javascript; charset=utf-8';
           '.css' = 'text/css; charset=utf-8'; '.json' = 'application/json'; '.png' = 'image/png'; '.jpg' = 'image/jpeg';
           '.svg' = 'image/svg+xml'; '.ico' = 'image/x-icon'; '.txt' = 'text/plain; charset=utf-8' }
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($url)
try { $listener.Start() } catch {
  Write-Host "Cong $port dang duoc dung (co the app da chay o cua so khac)."
  Write-Host "Mo trinh duyet tai: $url"
  try { Start-Process $url } catch {}
  return
}
Write-Host ""
Write-Host "  Web app xem camera dang chay tai: $url"
Write-Host "  Giu cua so nay mo trong khi xem. Dong cua so nay = tat app."
Write-Host ""
try { Start-Process $url } catch { Write-Host "  Hay tu mo trinh duyet va vao: $url" }
while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $res = $ctx.Response
  try {
    $rel = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath).TrimStart('/')
    if ($rel -eq '') { $rel = 'index.html' }
    $file = [IO.Path]::GetFullPath([IO.Path]::Combine($root, $rel))
    if ($file.StartsWith($rootSep, [StringComparison]::OrdinalIgnoreCase) -and [IO.File]::Exists($file)) {
      $bytes = [IO.File]::ReadAllBytes($file)
      $ext = [IO.Path]::GetExtension($file).ToLower()
      if ($mime.ContainsKey($ext)) { $res.ContentType = $mime[$ext] } else { $res.ContentType = 'application/octet-stream' }
      $res.Headers['Cache-Control'] = 'no-cache'
      $res.ContentLength64 = $bytes.Length
      $res.OutputStream.Write($bytes, 0, $bytes.Length)
    } else {
      $res.StatusCode = 404
    }
  } catch {
    try { $res.StatusCode = 500 } catch {}
  } finally {
    try { $res.Close() } catch {}
  }
}
