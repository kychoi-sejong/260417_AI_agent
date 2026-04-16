# 1. 기존 실행 중인 cloudflared 종료
Stop-Process -Name "cloudflared" -ErrorAction SilentlyContinue

# 2. Cloudflare Tunnel 실행 및 로그 저장
Write-Host "Cloudflare Tunnel 시작 중..." -ForegroundColor Cyan
Start-Process cloudflared -ArgumentList "tunnel --url http://localhost:5678" -RedirectStandardError "tunnel.log" -NoNewWindow

# 3. URL이 생성될 때까지 대기 (최대 10초)
Start-Sleep -Seconds 7

# 4. 로그 파일에서 임시 URL 추출
$tunnelLog = Get-Content "tunnel.log" -Raw
$tunnelUrl = [regex]::match($tunnelLog, 'https://[-0-9a-z]*\.trycloudflare.com').Value

if (-not $tunnelUrl) {
    Write-Host "URL 추출 실패. tunnel.log를 확인하세요." -ForegroundColor Red
    exit
}

Write-Host "새로운 Webhook URL: $tunnelUrl" -ForegroundColor Green

# 5. 시스템 환경 변수(WEBHOOK_URL) 영구 업데이트
[Environment]::SetEnvironmentVariable("WEBHOOK_URL", $tunnelUrl, "User")

# 6. 현재 세션에도 즉시 적용
$env:WEBHOOK_URL = $tunnelUrl

Write-Host "환경 변수 설정 완료! n8n을 시작합니다..." -ForegroundColor Yellow

# 7. n8n 실행
n8n start