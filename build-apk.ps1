$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$sdkRoot = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$sdkPlatform = Join-Path $sdkRoot 'platforms\android-35\android.jar'
$toolsRoot = Join-Path $sdkRoot 'build-tools\36.1.0'
$jdkRoot = if ($env:JAVA_HOME -and (Test-Path (Join-Path $env:JAVA_HOME 'bin\javac.exe'))) {
    $env:JAVA_HOME
} else {
    Join-Path $env:USERPROFILE 'AppData\Local\Programs\Microsoft\jdk-17.0.10.7-hotspot'
}

foreach ($required in @(
    $sdkPlatform,
    (Join-Path $toolsRoot 'aapt2.exe'),
    (Join-Path $toolsRoot 'd8.bat'),
    (Join-Path $toolsRoot 'zipalign.exe'),
    (Join-Path $toolsRoot 'apksigner.bat'),
    (Join-Path $jdkRoot 'bin\javac.exe'),
    (Join-Path $jdkRoot 'bin\jar.exe'),
    (Join-Path $jdkRoot 'bin\keytool.exe')
)) {
    if (-not (Test-Path $required)) { throw "Required Android build tool not found: $required" }
}

$buildRoot = Join-Path $projectRoot 'work\CarScreenLiteBuild'
$outputsRoot = Join-Path $projectRoot 'outputs'
$classesRoot = Join-Path $buildRoot 'classes'
$generatedRoot = Join-Path $buildRoot 'generated'
$dexRoot = Join-Path $buildRoot 'dex'
New-Item -ItemType Directory -Force -Path $buildRoot, $classesRoot, $generatedRoot, $dexRoot, $outputsRoot | Out-Null

$env:JAVA_HOME = $jdkRoot
$env:PATH = (Join-Path $jdkRoot 'bin') + ';' + $env:PATH
$env:TEMP = $buildRoot
$env:TMP = $buildRoot

$aapt2 = Join-Path $toolsRoot 'aapt2.exe'
$d8 = Join-Path $toolsRoot 'd8.bat'
$zipalign = Join-Path $toolsRoot 'zipalign.exe'
$apksigner = Join-Path $toolsRoot 'apksigner.bat'
$javac = Join-Path $jdkRoot 'bin\javac.exe'
$jar = Join-Path $jdkRoot 'bin\jar.exe'
$keytool = Join-Path $jdkRoot 'bin\keytool.exe'

$compiledResources = Join-Path $buildRoot 'compiled-resources.zip'
$resourcesApk = Join-Path $buildRoot 'resources.apk'
$buildManifest = Join-Path $buildRoot 'AndroidManifest.xml'
$classJar = Join-Path $buildRoot 'app-classes.jar'
$unalignedApk = Join-Path $buildRoot 'unaligned.apk'
$alignedApk = Join-Path $buildRoot 'aligned.apk'
$debugKey = Join-Path $buildRoot 'debug.keystore'
$outputApk = Join-Path $outputsRoot 'CarScreenLite.apk'

& $aapt2 compile --dir (Join-Path $projectRoot 'app\src\main\res') -o $compiledResources
if ($LASTEXITCODE -ne 0) { throw 'Resource compilation failed.' }

$manifestText = Get-Content (Join-Path $projectRoot 'app\src\main\AndroidManifest.xml') -Raw
$manifestText = $manifestText -replace '<manifest ', '<manifest package="com.carscreen.lite" '
[System.IO.File]::WriteAllText($buildManifest, $manifestText, [System.Text.UTF8Encoding]::new($false))

& $aapt2 link -o $resourcesApk `
    -I $sdkPlatform `
    --manifest $buildManifest `
    --min-sdk-version 21 `
    --target-sdk-version 28 `
    --version-code 1 `
    --version-name '1.0' `
    --auto-add-overlay `
    --java $generatedRoot `
    -R $compiledResources
if ($LASTEXITCODE -ne 0) { throw 'Android resource linking failed.' }

$source = Join-Path $projectRoot 'app\src\main\java\com\carscreen\lite\MainActivity.java'
& $javac -encoding UTF-8 -source 8 -target 8 -classpath $sdkPlatform -d $classesRoot $source
if ($LASTEXITCODE -ne 0) { throw 'Java compilation failed.' }

& $jar cf $classJar -C $classesRoot .
if ($LASTEXITCODE -ne 0) { throw 'Java archive creation failed.' }

& $d8 --lib $sdkPlatform --min-api 21 --output $dexRoot $classJar
if ($LASTEXITCODE -ne 0) { throw 'Android bytecode conversion failed.' }

Copy-Item $resourcesApk $unalignedApk -Force
& $jar uf $unalignedApk -C $dexRoot classes.dex
if ($LASTEXITCODE -ne 0) { throw 'APK assembly failed.' }

& $zipalign -f 4 $unalignedApk $alignedApk
if ($LASTEXITCODE -ne 0) { throw 'APK alignment failed.' }

if (-not (Test-Path $debugKey)) {
    & $keytool -genkeypair -keystore $debugKey -storepass android -alias androiddebugkey `
        -keypass android -keyalg RSA -keysize 2048 -validity 10000 `
        -dname 'CN=Android Debug,O=Android,C=US' -noprompt
    if ($LASTEXITCODE -ne 0) { throw 'Debug signing key creation failed.' }
}

& $apksigner sign --ks $debugKey --ks-pass pass:android --key-pass pass:android --out $outputApk $alignedApk
if ($LASTEXITCODE -ne 0) { throw 'APK signing failed.' }

& $apksigner verify --verbose $outputApk
if ($LASTEXITCODE -ne 0) { throw 'APK signature verification failed.' }

Write-Output "APK created: $outputApk"
