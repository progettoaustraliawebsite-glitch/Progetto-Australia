#!/bin/bash
# Submit all blog URLs to IndexNow (Bing, Yandex, Seznam, Naver)
# Usage: bash scripts/indexnow-submit.sh

HOST="www.progettoaustralia.com"
KEY="2fa8c5d22f1556d00161b75c1b42d653"
KEY_LOCATION="https://${HOST}/${KEY}.txt"

# Collect all blog URLs from sitemap
echo "📡 Fetching sitemap URLs..."
URLS=$(curl -s "https://${HOST}/sitemap.xml" | grep -oP 'https://[^<]+/blog/[^<]+' | sort -u)
COUNT=$(echo "$URLS" | wc -l | tr -d ' ')
echo "📝 Found ${COUNT} blog URLs"

# Build JSON payload
URL_JSON=$(echo "$URLS" | while read -r url; do echo "    \"${url}\""; done | paste -sd ',' -)

PAYLOAD=$(cat <<EOF
{
  "host": "${HOST}",
  "key": "${KEY}",
  "keyLocation": "${KEY_LOCATION}",
  "urlList": [
${URL_JSON}
  ]
}
EOF
)

# Submit to IndexNow endpoints
ENDPOINTS=(
  "https://api.indexnow.org/indexnow"
  "https://www.bing.com/indexnow"
  "https://yandex.com/indexnow"
)

for endpoint in "${ENDPOINTS[@]}"; do
  engine=$(echo "$endpoint" | grep -oP '(?<=//)[^/]+')
  STATUS=$(curl -s -o /dev/null -w "%{http_code}" \
    -X POST "$endpoint" \
    -H "Content-Type: application/json; charset=utf-8" \
    -d "$PAYLOAD")

  if [ "$STATUS" = "200" ] || [ "$STATUS" = "202" ]; then
    echo "✅ ${engine}: HTTP ${STATUS} — ${COUNT} URLs submitted"
  else
    echo "⚠️  ${engine}: HTTP ${STATUS}"
  fi
done

echo ""
echo "Done! IndexNow notifies: Bing, Yandex, Seznam, Naver."
echo "Note: Google does NOT support IndexNow. For Google, the client must submit sitemap in GSC."
