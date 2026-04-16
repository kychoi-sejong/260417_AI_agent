#!/bin/bash

# 1. 기존에 실행 중인 cloudflared가 있다면 종료
killall cloudflared 2>/dev/null

# 2. Cloudflare Tunnel 실행 및 로그 파일 저장 (백그라운드)
echo "Cloudflare Tunnel 시작 중..."
cloudflared tunnel --url http://localhost:5678 > tunnel.log 2>&1 &

# 3. URL이 생성될 때까지 잠시 대기 (최대 10초)
sleep 5

# 4. 로그 파일에서 임시 URL 추출 (https://*.trycloudflare.com 형식)
TUNNEL_URL=$(grep -o 'https://[-0-9a-z]*\.trycloudflare.com' tunnel.log | head -n 1)

if [ -z "$TUNNEL_URL" ]; then
    echo "URL 추출 실패. tunnel.log를 확인하세요."
    exit 1
fi

echo "새로운 Webhook URL: $TUNNEL_URL"

# 5. .zshrc 파일 업데이트 (기존 WEBHOOK_URL이 있으면 수정, 없으면 추가)
if grep -q "export WEBHOOK_URL=" ~/.zshrc; then
    # 기존 라인을 새로운 URL로 교체 (macOS의 sed 특성상 빈 문자열 '' 필요)
    sed -i '' "s|export WEBHOOK_URL=.*|export WEBHOOK_URL=$TUNNEL_URL|" ~/.zshrc
else
    # 파일 끝에 새로 추가
    echo "export WEBHOOK_URL=$TUNNEL_URL" >> ~/.zshrc
fi

# 6. 현재 쉘 세션에 즉시 반영
export WEBHOOK_URL=$TUNNEL_URL

echo ".zshrc 업데이트 완료!"
echo "이제 n8n을 시작합니다..."

# 7. n8n 실행
n8n start