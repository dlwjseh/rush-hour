# Rush Hour

iPhone · iPad · Mac에서 도는 3D 러시아워 퍼즐 게임.

- **엔진** RealityKit 4 + SwiftUI (Swift 6, Xcode 26)
- **아트 디렉션** 흰 미니어처 극장 — 흰 무대 위 무광 사출 플라스틱 장난감 차. 판만 **검은 타일에 나무 받침**이고, 나머지 색은 차가 갖는다

## 구조

```
rush-hour/
├── RushHourCore/        게임 규칙만 담은 순수 Swift 패키지 (UI 의존성 0)
│   ├── Sources/         Cell · Vehicle · Board · Move · Game · Solver · Level · LevelCatalog
│   └── Tests/           swift test로 콘솔에서 검증
├── RushHour/            앱 소스 (Xcode synchronized folder — 파일 추가 시 프로젝트 수정 불필요)
│   ├── RushHourApp.swift
│   ├── RootView.swift       타이틀 → 판 고르기 → 한 판, 세 화면을 가른다
│   ├── TitleView.swift      잠깐 떴다 넘어가는 첫 화면 (빨간 차가 빠져나간다)
│   ├── LevelCarouselView.swift 판 고르기 — 한 판씩 카드로, 좌우로 넘긴다
│   ├── LevelJumpView.swift  판 번호를 격자로 펼쳐 바로 뛰는 시트
│   ├── SettingsView.swift   진행 초기화 · 앱 정보
│   ├── BoardThumbnail.swift 판을 위에서 내려다본 2D 미니어처 (카드·타이틀이 쓴다)
│   ├── LevelStore.swift     어디까지 왔나 (깬 판을 이름으로 저장한다 — 잠그는 데는 안 쓴다)
│   ├── ViewportSettings.swift 화면고정 체크와 마지막 시점 각도 (판을 넘나들어도 이어진다)
│   ├── PuzzleView.swift     한 판을 플레이하는 화면
│   ├── PuzzleModel.swift    Game을 SwiftUI에 물려 주는 껍데기 + 판의 국면 (규칙은 없다)
│   ├── BoardScene.swift     3D 보드 + 궤도 카메라 + 차 밀기
│   ├── BoardGeometry.swift  격자 ↔ 3D 좌표의 유일한 출처
│   ├── BoardStage.swift     받침 · 주차 칸 (출구는 받침 테두리를 파낸 자리다)
│   ├── VehicleModel.swift   차 한 대 조립 · 이름 · 색 · 집기 판정 (차종은 모른다)
│   ├── VehicleShapes.swift  차종별 조형 여섯 — 승용차 · 트럭 · 버스 · 소방차 · 경찰차 · 구급차
│   ├── VehicleParts.swift   여러 차종이 나눠 쓰는 부품 (캐빈 · 경광등 · 헤드라이트 · 바퀴)
│   ├── LevelPalette.swift   판마다 손으로 지정한 차 색과 차종
│   ├── MoveHighlight.swift  집은 차가 갈 수 있는 칸 표시
│   ├── ShadowDecal.swift    차 밑 부드러운 그림자 (직접 굽는다)
│   ├── DioramaControls.swift 화면들이 같이 쓰는 배경·버튼·등급 표시
│   └── DioramaPalette.swift 무채색 계조 넷 + 판 색(검정·나무) + 차 색 + 등급 색. 리터럴 색은 어디서도 안 쓴다.
└── RushHour.xcodeproj   iOS · iPadOS · macOS 단일 타겟
```

로직과 렌더링을 갈라둔 이유: 아트 디렉션을 통째로 바꿔도 `RushHourCore`는 손대지 않는다.

## 개발

```bash
# 게임 로직 테스트 (Xcode 없이 콘솔에서)
cd RushHourCore && swift test

# 빌드
xcodebuild build -project RushHour.xcodeproj -scheme RushHour \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
xcodebuild build -project RushHour.xcodeproj -scheme RushHour \
  -destination 'platform=macOS,arch=arm64'

# Xcode에서 열기
open RushHour.xcodeproj
```

배포 타겟은 iOS 18.0 / macOS 15.0 — RealityKit의 `RealityView`가 세 플랫폼에서 통합된 첫 버전이다.

### 판 만들기

`RushHourCore/Sources/RushHourCore/LevelCatalog.swift`의 `source`에 이어 쓴다.

```
# 판 이름
난이도: 입문

..AAD.
..B.D.
XXBCDE
FF.C.E
.G.H.E
.G.HII
```

같은 글자가 이어지면 차 한 대, `X`가 목표차, `.`이 빈 칸이다. 차는 2칸 아니면 3칸.
**출구 줄은 안 적는다** — `X`가 놓인 줄이 곧 출구다.

```bash
cd RushHourCore && swift test --filter "레벨"
```

테스트가 **실패시키는 건 풀림과 이름 중복 둘뿐이다.** 등급과 순서는 만든 사람이 정하는 값이라
강제하지 않고, 적어 둔 등급이 솔버 기준과 다르면 콘솔에 찍어만 준다.
등급을 모르겠으면 아무거나 적고 돌려라 — 솔버가 잰 값을 알려 준다.

## 진행 상황

한 단계씩 결과물을 확인받고 넘어간다. 🎨 표시된 단계는 시작 전에 디자인 결정을 묻는다.

### 기반 — 완료

- [x] **0 · 기술 스택** RealityKit + SwiftUI. 세 기기가 전부 Apple 플랫폼이라 크로스플랫폼 프레임워크의 이점이 없고, 씬을 코드로 다룰 수 있어 단계별 확인이 빠르다.
- [x] **0.5 · 아트 디렉션** 미니어처 극장. 세 방향(사실적 주차장 / 미니어처 / 미니멀)을 렌더 비교해서 선택.
- [x] **1 · 골격과 파이프라인** 패키지·프로젝트·3플랫폼 빌드, RealityKit 렌더 확인. → 실행 스크린샷 3장

### A. 게임이 되기까지 — 6단계까지 하면 플레이 가능

- [x] **2 · 퍼즐 엔진** 이동 규칙, 되돌리기/다시실행/리셋. UI 없음. → 콘솔 테스트 43개
- [x] **3 · 솔버** BFS 최단해, 난이도 측정, 풀림 검증. 7단계 레벨 시스템의 전제 조건이라 따로 뺐다. → 정식 카드 1번을 8수로 품 (알려진 정답과 일치)
- [x] 🎨 **4 · 3D 보드** 보드·차량을 디오라마 스타일로, 시점 회전. 승용차/트럭 실루엣 구분, 직접 구운 그림자. → 세 기기 스크린샷
- [x] 🎨 **5 · 드래그 입력** 손가락/마우스로 차 밀기, 놓을 때 격자 스냅. **차를 집으면 차가, 빈 곳을 끌면 시점이 움직인다** (Mac에 두 손가락 드래그가 없어서 손가락 수로 못 나눈다). 차가 손가락에 붙어 미끄러지고, 막히면 딱 멈춘다. 집은 차는 떠오르고 갈 수 있는 칸이 차 색으로 밝아진다. → 직접 조작
- [x] 🎨 **6 · 게임 루프** 판이 풀리면 목표차가 출구 밖으로 굴러 나가고 "탈출!" 카드가 올라온다. 되돌리기·리셋. **수를 세지 않는다** — 몇 수에 풀었는지도, 최단 수도 화면에 안 나온다. 되돌리기에 비용이 없어야 마음껏 더듬어 볼 수 있다. → 한 판 완주

### B. 제품이 되기까지

- [x] 🎨 **7 · 레벨 시스템** ASCII 격자 텍스트 포맷, 40판, 진행 저장. **판은 잠그지 않는다** — 순서가 곧 난이도 순서라 앞에서부터 하게 되고, 기록은 어디까지 왔나를 보여주는 데까지만 쓴다. **퍼즐은 사람이 만든다** — 생성기 대신 손으로 쓰는 격자를 두고, 풀리는지를 솔버가 테스트에서 검증한다(등급과 순서는 만든 사람이 정하고, 솔버가 잰 값은 참고로 찍힌다). 난이도는 등급만 보여준다(수는 여전히 안 센다). → 앱 껐다 켜기
- [x] 🎨 **8 · 화면 구성** 타이틀 → 판 고르기 → 한 판. 타이틀은 1.6초 만에 스스로 넘어가고(누르면 즉시) 그 사이에 빨간 차가 받침 밖으로 빠져나간다. 판은 미리보기가 들어간 카드를 좌우로 넘겨 고르고, 들어올 때 지금 할 판에 놓인다. 카드는 정식 러시아워 카드처럼 **흰 종이에 등급 색 띠 한 줄**이다(판 번호와 등급이 함께 얹힌 머리 띠) — 넘기다 띠 색이 바뀌는 지점이 곧 난이도가 오르는 지점이다. 시작 버튼은 카드 밖, 카드 바로 아래에 붙는다. 판이 마흔이라 한 장씩 넘기는 것과 별개로 번호 격자로 바로 뛸 수 있고, 판을 깨면 탈출 카드에서 곧장 다음 판으로 넘어간다. 설정은 진행 초기화와 앱 정보. → 화면 전환
- [ ] 🎨 **9 · 사운드 & 햅틱** 차 미는 소리, 승리음, 진동. → 실기기
- [ ] 🎨 **10 · 플랫폼 마감** iPad 레이아웃, Mac 키보드·창 크기. → 세 기기 실행

### C. 출시

- [ ] **11 · 접근성 & 다듬기** VoiceOver, 색약 대응, 모션 줄이기
- [ ] 🎨 **12 · 출시 준비** 아이콘, 스토어 스크린샷, 번들 ID, 서명 — 출시 여부부터 결정

7단계 이후는 밑그림이다. 앞 단계를 만들면서 바뀔 가능성이 크다.

## 아직 정하지 않은 것

- **번들 ID** 지금은 `com.jd.rushhour` 임시값. App Store에 낼 거면 바꿔야 한다.
- **앱 아이콘** 에셋 카탈로그에 자리만 잡혀 있고 비어 있다.
- **코드 서명** 팀 미지정. macOS는 로컬 실행용 ad-hoc 서명(`-`)으로 빌드된다.
