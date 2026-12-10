# Windows helper for SDK/cache paths containing spaces. No SDK files are moved.
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$sdkCommand = Get-Command flutter.bat -ErrorAction Stop
$sdkRoot = Split-Path -Parent (Split-Path -Parent $sdkCommand.Source)
$aliasRoot = Join-Path $projectRoot '.toolchain'
$previousCache = $env:PUB_CACHE
$previousJavaOptions = $env:JAVA_TOOL_OPTIONS
$packageCache = if ($env:PUB_CACHE) { $env:PUB_CACHE } else { Join-Path $env:LOCALAPPDATA 'Pub\Cache' }

function Get-SpaceFreePath([string]$Target, [string]$Name) {
    if ($Target -notmatch '\s') { return $Target }
    New-Item -ItemType Directory -Path $aliasRoot -Force | Out-Null
    $aliasPath = Join-Path $aliasRoot $Name
    if (Test-Path -LiteralPath $aliasPath) {
        $item = Get-Item -LiteralPath $aliasPath
        if ($item.LinkType -ne 'Junction' -or $item.Target -ne $Target) {
            throw "Existing SDK alias has a different target: $aliasPath"
        }
    } else {
        New-Item -ItemType Junction -Path $aliasPath -Target $Target | Out-Null
    }
    return $aliasPath
}

try {
    $flutterArgs = @($args)
    $sdkRoot = Get-SpaceFreePath $sdkRoot 'flutter'
    if (Test-Path -LiteralPath $packageCache) {
        $env:PUB_CACHE = Get-SpaceFreePath $packageCache 'pub-cache'
    }
    if ($flutterArgs.Length -gt 0 -and $flutterArgs[0] -in @('build', 'run', 'install', 'drive')) {
        # This host cannot connect JVM AF_UNIX pipes. A non-existent socket
        # directory makes the JDK use its supported TCP loopback fallback.
        $socketDirectory = Join-Path $aliasRoot 'tcp-fallback'
        $env:JAVA_TOOL_OPTIONS = "$previousJavaOptions -Djdk.net.unixdomain.tmpdir=`"$socketDirectory`"".Trim()
    }
    if ($flutterArgs.Length -gt 0 -and $flutterArgs[0] -in @('build', 'run', 'drive')) {
        $localDefines = Join-Path $projectRoot 'config\dart_defines.local.json'
        $hasDefineFromFile = $flutterArgs | Where-Object { $_ -like '--dart-define-from-file*' }
        if ($env:FINGERTIP_SKIP_LOCAL_DEFINES -ne '1' -and -not $hasDefineFromFile -and (Test-Path -LiteralPath $localDefines)) {
            $flutterArgs += "--dart-define-from-file=$localDefines"
        }
    }
    & (Join-Path $sdkRoot 'bin\flutter.bat') @flutterArgs
    $commandExitCode = $LASTEXITCODE
} finally {
    $env:PUB_CACHE = $previousCache
    $env:JAVA_TOOL_OPTIONS = $previousJavaOptions
}
exit $commandExitCode
