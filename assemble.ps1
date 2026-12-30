param([string]$Gradle='C:\Gradle\gradle-8.7\bin\gradle.bat')
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
Set-Location $PSScriptRoot
if(Test-Path 'C:\Java17\jdk-17.0.11+9') { $env:JAVA_HOME='C:\Java17\jdk-17.0.11+9' }
if(!$env:ANDROID_HOME){$env:ANDROID_HOME='C:\AndroidSdk'}
$engine=Get-Content (Join-Path (Split-Path (Get-Command flutter.bat).Source) 'cache\engine.stamp')
$bt="$env:ANDROID_HOME\build-tools\34.0.0"
$java="$env:JAVA_HOME\bin\java.exe"
flutter.bat pub get --offline
flutter.bat assemble --output=build/aot -dTargetPlatform=android -dBuildMode=release "-dTargetFile=lib/main.dart" -dTreeShakeIcons=true android_aot_bundle_release_android-arm64 android_aot_bundle_release_android-arm android_aot_bundle_release_android-x64
foreach ($abi in @('arm64-v8a','armeabi-v7a','x86_64')){
 New-Item -ItemType Directory -Force "build/libs/$abi" | Out-Null
 $arch=@{'arm64-v8a'='android-arm64';'armeabi-v7a'='android-arm';'x86_64'='android-x64'}[$abi]
 $runtime=Join-Path (Split-Path (Get-Command flutter.bat).Source) "cache/artifacts/engine/$arch-release/flutter.jar"
 $zip=[IO.Compression.ZipFile]::OpenRead($runtime)
 $target=Join-Path $PSScriptRoot "build/libs/$abi/libflutter.so"
 try { [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry("lib/$abi/libflutter.so"),$target,$true) } finally { $zip.Dispose() }
 & 'C:\Program Files\LLVM\bin\llvm-strip.exe' --strip-unneeded $target
 Copy-Item "build/aot/$abi/app.so" "build/libs/$abi/libapp.so"
}
New-Item -ItemType Directory -Force build/assets | Out-Null
Copy-Item build/aot/flutter_assets build/assets -Recurse -Force
& $Gradle -p android "-Pengine=$engine" assembleRelease --console=plain
$apk="build/Cadence-Offline.apk"
$unsigned="android/build/outputs/apk/release/android-release-unsigned.apk"
if(!(Test-Path $unsigned)){$unsigned=(Get-ChildItem android/build/outputs/apk/release/*unsigned.apk | Select-Object -First 1).FullName}
$keys=Join-Path $env:USERPROFILE ".android\cadence-offline"
try {
 $pw=Get-Content "$keys\password.dpapi" | ConvertTo-SecureString
 $env:CADENCE_LOCAL_PASS=[Net.NetworkCredential]::new("",$pw).Password
 & $java -jar "$bt\lib\apksigner.jar" sign --ks "$keys\cadence.p12" --ks-pass env:CADENCE_LOCAL_PASS --v4-signing-enabled false --out $apk $unsigned
} finally {Remove-Item Env:CADENCE_LOCAL_PASS -ErrorAction SilentlyContinue}
& $java -jar "$bt\lib\apksigner.jar" verify --verbose $apk
& "$bt\zipalign.exe" -c 4 $apk
$permissions=& "$bt\aapt.exe" dump permissions $apk
$permissions
if($permissions -match "android.permission.INTERNET"){throw "Unexpected INTERNET permission"}
Get-FileHash $apk


