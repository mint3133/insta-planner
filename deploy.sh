#!/usr/bin/env bash
# 밤밤즈 인스타 플래너 → GitHub Pages(PWA) 배포 스크립트
#
# - 원본: mini-apps/insta-planner/index.html (+ 시나모롤 이미지들)
# - 이 폴더(documents/gh-pages-insta-planner)가 저장소 mint3133/insta-planner 의 체크아웃입니다.
# - index.html 은 원본에서 매번 새로 만들어 냅니다(멱등):
#     · PWA 메타(manifest / 아이콘 / theme-color / 서비스 워커 등록)
#     · 단독 앱 시드 데이터(피클 앱 플래너의 현재 상태와 같게)
#     · prompt: 링크 → 단독 앱에서는 안내 토스트로 대체
#   즉 원본 index.html 을 고치고 이 스크립트를 다시 돌리면 배포본도 따라옵니다.
# - Pages 소스는 `gh-pages` 브랜치입니다(푸시하면 Pages가 자동 활성화/재빌드).
#
# 사용법: bash documents/gh-pages-insta-planner/deploy.sh
set -euo pipefail

REPO="${REPO:-mint3133/insta-planner}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$HERE/../../mini-apps/insta-planner"
SRC="$SRC_DIR/index.html"

cd "$HERE"

# 0) 원본 확인
[ -f "$SRC" ] || { echo "원본 index.html 없음: $SRC"; exit 1; }
for f in cinnamoroll-banner.jpg cinnamoroll-face.png cinnamoroll-friend.jpg avatar.jpg; do
  [ -f "$SRC_DIR/$f" ] || { echo "이미지 누락: $f"; exit 1; }
done

# 1) 이미지 복사
for f in cinnamoroll-banner.jpg cinnamoroll-face.png cinnamoroll-friend.jpg avatar.jpg; do
  cp -f "$SRC_DIR/$f" "$HERE/$f"
done

# 2) 아이콘 생성 (없을 때만)
python3 - "$HERE" <<'PY'
import os, sys
from PIL import Image, ImageFilter

out = sys.argv[1]
face = os.path.join(out, 'cinnamoroll-face.png')
img = Image.open(face).convert('RGB')

for size in (192, 512):
    dst = os.path.join(out, f'icon-{size}.png')
    if os.path.exists(dst):
        print('icon 있음:', dst)
        continue
    icon = img.resize((size, size), Image.LANCZOS).filter(
        ImageFilter.UnsharpMask(radius=1.2, percent=70, threshold=2))
    icon.save(dst, 'PNG', optimize=True)
    print('icon 생성:', dst, icon.size)
PY

# 3) index.html 재생성 (원본 + PWA 패치)
python3 - "$SRC" "$HERE/index.html" <<'PY'
import json, sys

src, dst = sys.argv[1], sys.argv[2]
html = open(src, encoding='utf-8').read()

# ---- (3-1) 단독 앱 첫 실행 시드: 피클 앱 플래너의 2026-12-16 현재 상태 ----
SEED = {
    "plan:20261218-dearlabs-shoot": {
        "id": "20261218-dearlabs-shoot", "date": "2026-12-18", "type": "광고", "format": "single",
        "title": "디어랩스 할인광 촬영 & 초안 준비",
        "memo": "울애기쌩쌩 에어셀 크런치 치킨 · 30~40초 세로 릴스 · 12/19(토) 초안 제출",
        "author": "jelly", "done": False, "order": 10,
    },
    "plan:20261217-ragdoll": {
        "id": "20261217-ragdoll", "date": "2026-12-17", "type": "프롬프트", "format": "single",
        "title": "선물 상자·버건디 리본 랙돌풍 프롬프트",
        "memo": "뚜누 쿠션에도 쓸 화보 그림",
        "author": "jelly", "done": False, "order": 20,
    },
    "plan:20261219-xmas-prompts": {
        "id": "20261219-xmas-prompts", "date": "2026-12-19", "type": "프롬프트", "format": "single",
        "title": "밀린 크리스마스·오너먼트 프롬프트 풀기",
        "memo": "12/23 유료 릴스 전에 미리 털어 두기",
        "author": "jelly", "done": False, "order": 30,
    },
    "plan:20261220-winter-reels": {
        "id": "20261220-winter-reels", "date": "2026-12-20", "type": "릴스", "format": "reels",
        "title": "다묘가정 겨울 냥이 일상 릴스",
        "memo": "일요일 고정 데이",
        "author": "jelly", "done": False, "order": 60,
    },
    "plan:20261221-dearlabs-cut": {
        "id": "20261221-dearlabs-cut", "date": "2026-12-21", "type": "광고", "format": "single",
        "title": "디어랩스 광희 스틸컷 전달·수정 반영",
        "memo": "최종본 12/22(화) 제출",
        "author": "jelly", "done": False, "order": 40,
    },
    "plan:20261223-dearlabs-live": {
        "id": "20261223-dearlabs-live", "date": "2026-12-23", "type": "광고", "format": "reels",
        "title": "디어랩스 할인광 본편 릴스 업로드 (18:30)",
        "memo": "150,000원 · @dearlabs_official 태그 · 파트너십 레이블 · 12/24(목)은 피드 쉬고 스토리만",
        "author": "jelly", "done": False, "order": 50,
    },
    "plan:20261225-xmas-main": {
        "id": "20261225-xmas-main", "date": "2026-12-25", "type": "프롬프트", "format": "single",
        "title": "Merry Christmas 메인 피드",
        "memo": "크리스마스 당일 메인",
        "author": "jelly", "done": False, "order": 70,
    },
    "plan:20261227-tiger": {
        "id": "20261227-tiger", "date": "2026-12-27", "type": "협찬", "format": "single",
        "title": "소심한 호랑이 2차 피드 1·스토리 2",
        "memo": "공식 마감 12/28(월) · 사진 5장+ · 15~20분 컷 · 필수 태그 8종",
        "author": "jelly", "done": False, "order": 80,
    },
    "plan:20270108-oasy": {
        "id": "20270108-oasy", "date": "2027-01-08", "type": "협찬", "format": "single",
        "title": "오아지 습식캔 후기 + 구글폼",
        "memo": "공식 마감 2027-01-09(토) · @oasykorea @oasykorea_friends 태그",
        "author": "jelly", "done": False, "order": 90,
    },
    "plan:tbd-tounou": {
        "id": "tbd-tounou", "date": "", "type": "협찬", "format": "single",
        "title": "뚜누(tounou) 펫 커스텀 쿠션 피드 1건",
        "memo": "정사각 50×50 쿠션솜 · 비귀속 확인 완료 · 장바구니+구글폼 접수 진행(수령 후 7일)",
        "author": "jelly", "done": False, "order": 100,
    },
    "plan:idea-thread": {
        "id": "idea-thread", "date": "", "type": "아이디어", "format": "single",
        "title": "스레드: 크리스마스 전에 미리 꺼내 보는 밤밤즈 겨울 프롬프트 모음 🎄✨",
        "memo": "가벼운 스레드용 한 줄",
        "author": "jelly", "done": False, "order": 110,
    },
    "plan:20261216-everclean": {
        "id": "20261216-everclean", "date": "2026-12-16", "type": "협찬", "format": "single",
        "title": "에버크린 12월(멀티캣) 1탄 — 도착·개봉",
        "memo": "#제품제공 @evercleankr #에버크린서포터즈 #고양이모래추천",
        "author": "jelly", "done": True, "order": 120,
    },
}
seed_js = json.dumps({k: json.dumps(v, ensure_ascii=False) for k, v in SEED.items()}, ensure_ascii=False, indent=2)

seed_block = """<script>
/* 단독 PWA 시드 — 저장된 계획이 하나도 없을 때만, 피클 앱 플래너의 현재 상태로 채운다.
   (한 번 칸이 생기면 다시는 덮어쓰지 않는다) */
(function () {
  try {
    var k, has = false;
    for (var i = 0; i < localStorage.length; i++) {
      k = localStorage.key(i);
      if (k && k.indexOf("plan:") === 0) { has = true; break; }
    }
    if (has) return;
    var SEED = __SEED__;
    for (var key in SEED) {
      if (Object.prototype.hasOwnProperty.call(SEED, key)) localStorage.setItem(key, SEED[key]);
    }
  } catch (e) { /* 저장 공간을 못 쓰면 그냥 빈 플래너로 시작 */ }
})();
</script>
""".replace("__SEED__", seed_js)

marker = '<script>\n(function () {'
assert marker in html, 'index.html: 본문 스크립트 시작 지점을 찾지 못했습니다'
html = html.replace(marker, seed_block + marker, 1)

# ---- (3-2) head: PWA 메타 ----
anchor = '<meta name="theme-color" content="#EAF7FF" media="(prefers-color-scheme: light)" />'
head_add = '''<meta name="theme-color" content="#ccecff" />
<link rel="manifest" href="manifest.webmanifest" />
<link rel="icon" type="image/png" href="icon-192.png" />
<link rel="apple-touch-icon" href="icon-192.png" />
<meta name="mobile-web-app-capable" content="yes" />
<meta name="apple-mobile-web-app-capable" content="yes" />
<meta name="apple-mobile-web-app-status-bar-style" content="default" />
<meta name="apple-mobile-web-app-title" content="인스타 플래너" />
<meta name="application-name" content="밤밤즈 인스타 플래너" />
<meta name="description" content="밤밤즈 인스타 플래너 · 시나모롤과 함께 쓰는 피드 계획" />
<meta name="robots" content="noindex, nofollow" />
'''
assert anchor in html, 'index.html: theme-color 메타를 찾지 못했습니다'
# 라이트 모드 상태바도 manifest theme_color(#ccecff)와 맞춘다
html = html.replace(anchor, anchor.replace('#EAF7FF', '#ccecff') + '\n' + head_add, 1)

# ---- (3-3) '젤리한테 확인 부탁하기'에 id 부여 (스크립트가 찾을 수 있게) ----
old_ask = '<a class="ask" href="prompt:밤밤즈 인스타 플래너에서 내가 고친 내용 확인하고 일정 맞춰 줘!">'
assert old_ask in html, 'index.html: prompt: 링크를 찾지 못했습니다'
html = html.replace(old_ask, '<a class="ask" id="askJelly" href="prompt:밤밤즈 인스타 플래너에서 내가 고친 내용 확인하고 일정 맞춰 줘!">', 1)

# ---- (3-4) body 끝: 서비스 워커 등록 + 단독 앱에서 prompt: 안내 ----
tail = '''<style>
/* 단독 앱 안내 문구는 길어서 토스트가 두 줄로 접히게 (앱 기본 토스트는 짧아 그대로) */
#toast { white-space: normal; border-radius: 16px; line-height: 1.35; width: max-content; }
</style>
<script>
/* PWA: 서비스 워커 등록 — 안드로이드 Chrome '앱 설치' 조건 + 오프라인 폴백 */
if ('serviceWorker' in navigator) {
  window.addEventListener('load', function () {
    navigator.serviceWorker.register('sw.js').catch(function () {});
  });
}

/* prompt: 링크는 피클 앱 안에서만 동작한다. 단독 앱(설치본)이나 그냥 웹으로 열었을 때는
   눌러도 아무 일이 없으니, 왜 안 되는지 알려 주는 안내로 바꾼다. */
(function () {
  var standalone =
    (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) ||
    window.navigator.standalone === true;
  var onWeb = /(^|\\.)github\\.io$/.test(location.hostname) || location.protocol === 'file:';
  if (!standalone && !onWeb) return;

  var ask = document.getElementById('askJelly');
  if (!ask) return;
  ask.removeAttribute('href');
  ask.setAttribute('role', 'button');
  ask.setAttribute('tabindex', '0');

  function say() {
    var t = document.getElementById('toast');
    if (!t) return;
    t.textContent = '단독 앱에서는 젤리한테 바로 못 보내 — 피클 앱의 인스타 플래너에서 부탁해 줘 ☁️';
    t.classList.add('on');
    setTimeout(function () { t.classList.remove('on'); }, 3200);
  }
  ask.addEventListener('click', function (e) { e.preventDefault(); say(); });
  ask.addEventListener('keydown', function (e) {
    if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); say(); }
  });
})();
</script>
'''
assert '</body>' in html, 'index.html: </body>를 찾지 못했습니다'
html = html.replace('</body>', tail + '</body>', 1)

open(dst, 'w', encoding='utf-8').write(html)
print('index.html 생성:', len(html), 'chars')
PY

# 4) 배포 (.nojekyll 로 Jekyll 처리 생략)
touch "$HERE/.nojekyll"

git init -q 2>/dev/null || true
git checkout -q main 2>/dev/null || git checkout -q -b main
git add -A
git -c user.name="mint3133" -c user.email="mint3133@users.noreply.github.com" \
    commit -q -m "deploy: 밤밤즈 인스타 플래너 단독 PWA $(TZ=Asia/Seoul date '+%Y-%m-%d %H:%M')" || echo "(main: no changes)"
if ! git remote get-url origin >/dev/null 2>&1; then
  git remote add origin "https://github.com/${REPO}.git"
fi
git push -q -u origin main

git checkout -q -B gh-pages main
git push -q -f origin gh-pages   # gh-pages는 배포용 사본이므로 main 내용으로 덮어씀
git checkout -q main

# 5) Pages 상태 확인
if gh api "repos/${REPO}/pages" >/dev/null 2>&1; then
  gh api "repos/${REPO}/pages" --jq '{status, html_url, source}'
else
  echo "Pages가 아직 꺼져 있습니다 → https://github.com/${REPO}/settings/pages 에서"
  echo "Source: Deploy from a branch / Branch: gh-pages / (root) → Save"
fi

echo "https://${REPO%%/*}.github.io/${REPO##*/}/"
