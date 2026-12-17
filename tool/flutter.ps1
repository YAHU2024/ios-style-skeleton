$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$tools = if ($env:IOS_UI_TOOLCHAIN) { $env:IOS_UI_TOOLCHAIN }
         elseif (Test-Path -LiteralPath "$root\.local\sdk") { "$root\.local" }
         else { Join-Path (Split-Path $root) 'ios-ui-tools' }
$tools = (Resolve-Path -LiteralPath $tools).Path
$sdk = Join-Path $tools 'sdk'
if ((git -C $sdk rev-parse HEAD) -ne '7ba05ddf9b7af365a5d690bd7c42718d74a17a75') {
  throw 'Set IOS_UI_TOOLCHAIN to a directory containing the pinned Flutter 3.50.2 sdk.'
}

# Match the native hook and Gradle cache locations in the offline host.
foreach ($folder in 'llvm','maven') {
  $source = Join-Path $tools $folder
  $dest = Join-Path $root ".local\$folder"
  if ((Test-Path -LiteralPath $source) -and !(Test-Path -LiteralPath $dest)) {
    New-Item -ItemType Directory -Force -Path "$root\.local" | Out-Null
    Copy-Item -LiteralPath $source -Destination $dest -Recurse
  }
}
# Optional verified sqlite3 3.9.3 binaries for Windows tests and Android arm64.
$hashes = @{
  'sqlite3.dll' = '61c94505a71d0517cc4ad2739419b2392fd9c0300e8d00a6e7435fe9368df292'
  'libsqlite3.so' = 'e4355d77ffdf11117f63fdb1fcec266d93218ea5d9b85ede9d50be8c39cdaff2'
}
if ((Get-Location).Path -eq $root -and ((Get-Content -LiteralPath "$root\pubspec.lock" -Raw) -match '(?ms)^  sqlite3:\r?\n(?:(?!^  \S).)*?^    version: "3\.9\.3"')) {
  foreach ($name in $hashes.Keys) {
    $hash = $hashes[$name]
    $file = "download-$($hash.Substring(0,8))\$name"
    $source = "$tools\sqlite3\$file"
    $dest = "$root\.dart_tool\hooks_runner\shared\sqlite3\build\$file"
    if (Test-Path -LiteralPath $source) {
      if ((Get-FileHash -LiteralPath $source).Hash -ne $hash) { throw "Invalid cached $name" }
      if (!(Test-Path -LiteralPath $dest) -or (Get-FileHash -LiteralPath $dest).Hash -ne $hash) {
        New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
        Copy-Item -LiteralPath $source -Destination $dest -Force
      }
    }
  }
}
$previous = @{}
$settings = @{
  PATH = "$sdk\bin;$tools\cargo\bin;$env:PATH"
  FLUTTER_ROOT = $sdk
  RUSTUP_TOOLCHAIN = "1.99.0-x86_64-pc-windows-msvc"
  CI = 'true'
  RUSTUP_HOME = "$tools\rustup"
  CARGO_HOME = "$tools\cargo"
}
try {
  foreach ($key in $settings.Keys) {
    $previous[$key] = [Environment]::GetEnvironmentVariable($key)
    [Environment]::SetEnvironmentVariable($key,$settings[$key])
  }
  & "$sdk\bin\flutter.bat" @args
  $code = $LASTEXITCODE
} finally {
  foreach ($key in $previous.Keys) { [Environment]::SetEnvironmentVariable($key,$previous[$key]) }
}
exit $code
