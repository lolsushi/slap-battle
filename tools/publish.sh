#!/usr/bin/env bash
# 지금 build.json에 적힌 번호로 새 버전을 낸다. 게임은 켜질 때 latest.json을 보고 이 버전을 받는다.
# 필요한 것: godot 4.8과 윈도우 내보내기 템플릿, gh 로그인
set -euo pipefail
cd "$(dirname "$0")/.."
REPO=lolsushi/slap-battle
TAG=play
OUT=build/publish
BUILD=$(python3 -c 'import json; print(json.load(open("build.json"))["build"])')

[ -z "$(git status --porcelain)" ] || { echo "커밋하지 않은 변경이 있습니다."; exit 1; }
git fetch -q origin "$(git branch --show-current)"
[ "$(git rev-parse HEAD)" = "$(git rev-parse FETCH_HEAD)" ] || { echo "먼저 커밋을 올려주세요."; exit 1; }

rm -rf "$OUT" && mkdir -p "$OUT"
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . -s tests/sim.gd -- 100
godot --headless --path . --export-pack Windows "$OUT/game-$BUILD.pck" >/dev/null 2>&1
godot --headless --path . --export-release Windows "$OUT/LeaveOnTime.exe" >/dev/null 2>&1
SHA=$(sha256sum "$OUT/game-$BUILD.pck" | cut -d' ' -f1)
echo "{\"build\": $BUILD, \"sha256\": \"$SHA\"}" > "$OUT/latest.json"
if [ "${1:-}" = "--dry-run" ]; then ls -la "$OUT"; exit 0; fi

ID=$(gh api "repos/$REPO/releases/tags/$TAG" --jq .id 2>/dev/null) || \
ID=$(gh api "repos/$REPO/releases" -f tag_name=$TAG -f target_commitish="$(git rev-parse HEAD)" \
  -f name="퇴근 사수 시험판" -f body="게임이 켜질 때 여기서 새 버전을 받습니다. 처음 하는 사람은 LeaveOnTime.exe를 받으면 됩니다." \
  -F prerelease=true --jq .id)
OLD=$(gh api "repos/$REPO/releases/$ID/assets?per_page=100" --jq '.[] | "\(.id) \(.name)"')
if echo "$OLD" | grep -q " game-$BUILD.pck$"; then echo "$BUILD번은 이미 냈습니다. build.json 숫자를 올려주세요."; exit 1; fi

upload() {  # 같은 이름이 있으면 지우고 올린다
  local old; old=$(echo "$OLD" | awk -v n="$1" '$2 == n {print $1}')
  [ -z "$old" ] || gh api -X DELETE "repos/$REPO/releases/assets/$old"
  gh api -X POST "https://uploads.github.com/repos/$REPO/releases/$ID/assets?name=$1" \
    -H "Content-Type: application/octet-stream" --input "$OUT/$1" --jq '"올림: " + .name'
}
upload "game-$BUILD.pck"   # 안내 파일보다 먼저 올려야 중간에 켠 사람도 문제가 없다
upload "LeaveOnTime.exe"
upload "latest.json"
