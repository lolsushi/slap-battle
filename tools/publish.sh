#!/usr/bin/env bash
# 지금 build.json에 적힌 번호로 새 버전을 낸다. 게임은 켜질 때 latest.json을 보고 이 버전을 받는다.
# 필요한 것: godot 4.8과 윈도우 내보내기 템플릿
set -euo pipefail
cd "$(dirname "$0")/.."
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

# play 브랜치에는 배포 파일만 둔다. 옛 파일이 쌓이지 않도록 매번 커밋 하나로 새로 만든다.
REMOTE=$(git remote get-url origin)
if git fetch -q --depth 1 origin play 2>/dev/null; then
  LIVE=$(git show FETCH_HEAD:latest.json | python3 -c 'import json,sys; print(json.load(sys.stdin)["build"])')
  [ "$BUILD" -gt "$LIVE" ] || { echo "$LIVE번까지 이미 냈습니다. build.json 숫자를 올려주세요."; exit 1; }
  # 방금 켠 사람이 옛 안내를 보고 있을 수 있어 직전 버전은 남겨 둔다.
  git show "FETCH_HEAD:game-$LIVE.pck" > "$OUT/game-$LIVE.pck"
fi
NAME=$(git log -1 --format=%an) MAIL=$(git log -1 --format=%ae)
SITE=$(mktemp -d)
cp "$OUT"/*.pck "$OUT/latest.json" "$SITE/"
git -C "$SITE" init -q -b play
git -C "$SITE" add -A
git -C "$SITE" -c user.name="$NAME" -c user.email="$MAIL" commit -qm "Publish build $BUILD"
git -C "$SITE" push -q --force "$REMOTE" play
rm -rf "$SITE"
echo "$BUILD번을 냈습니다. 새 버전이 보이기까지 5분쯤 걸릴 수 있습니다."
