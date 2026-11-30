# 개발용 명령 모음. 사용법: ./run.ps1 test | check | play | shot | apk | web | edit
param(
	[Parameter(Position = 0)][ValidateSet("test", "check", "play", "shot", "apk", "web", "edit")][string]$Cmd = "play",
	[int]$Level = 1,
	[string]$Play = "",
	[string]$Style = "",
	[string]$Theme = "",
	[string]$Out = "shot.png",
	[double]$Wait = 1.0
)

$godot = $env:GODOT
if (-not $godot) {
	$candidates = @(
		"C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe",
		(Get-Command godot -ErrorAction SilentlyContinue).Source,
		(Get-Command godot4 -ErrorAction SilentlyContinue).Source
	) | Where-Object { $_ -and (Test-Path $_) }
	$godot = $candidates | Select-Object -First 1
}
if (-not $godot) { Write-Error "Godot 실행 파일을 찾지 못했습니다. 환경 변수 GODOT에 경로를 넣어 주세요."; exit 1 }

$root = $PSScriptRoot
# 새 그림·글꼴이 들어오면 임포트가 필요하다 (바뀐 게 없으면 금방 끝남)
& $godot --headless --path $root --import | Out-Null

switch ($Cmd) {
	"test" { & $godot --headless --path $root -s res://tests/run_tests.gd; exit $LASTEXITCODE }
	"check" { & $godot --headless --path $root -s res://tools/levels_check.gd; exit $LASTEXITCODE }
	"play" { & $godot --path $root }
	"edit" { & $godot --editor --path $root }
	"shot" {
		$a = @("--path", $root, "--", "--level=$Level", "--shot=$([IO.Path]::GetFullPath($Out))", "--wait=$Wait")
		if ($Play) { $a += "--play=$Play" }
		if ($Style) { $a += "--style=$Style" }
		if ($Theme) { $a += "--theme=$Theme" }
		& $godot @a
	}
	"web" {
		# 웹 빌드 → build/web/index.html (export_presets.cfg 의 "Web" 프리셋, 스레드 없음 = GitHub Pages에서 그대로 동작)
		New-Item -ItemType Directory -Force (Join-Path $root "build/web") | Out-Null
		& $godot --headless --path $root --export-release "Web" (Join-Path $root "build/web/index.html")
		exit $LASTEXITCODE
	}
	"apk" {
		# 디버그 APK → build/subject08-debug.apk (export_presets.cfg 의 "Android" 프리셋)
		# 필요: 편집기 설정의 Android SDK·Java SDK 경로, 디버그 키스토어 (main 쪽 docs/04-TECH.md 5절과 같음)
		New-Item -ItemType Directory -Force (Join-Path $root "build") | Out-Null
		& $godot --headless --path $root --export-debug "Android" (Join-Path $root "build/subject08-debug.apk")
		exit $LASTEXITCODE
	}
}
