import RushHourCore

/// 레벨별로 손으로 지정한 차 색.
///
/// **목표차 색은 기본값이 `Diorama.tomato`일 뿐, 고정은 아니다** — `targetColors`에 적으면
/// 그 레벨의 목표차는 그 색으로 그려진다. 목표차를 tomato가 아닌 색으로 두면 tomato를
/// 방해차 색으로도 쓸 수 있다(둘 다 빨강이면 헷갈리므로 그럴 땐 피해라).
/// `make-level` 스킬이 새 판을 넣을 때 이 표에 같이 한 줄을 더한다.
///
/// 색은 차 id(1, 2, 3 ...) 순서대로 적는다. id는 `Level.parse`가 격자에서 글자가
/// **처음 등장한 순서**로 매기므로, 판을 쓸 때 자동차 목록을 격자에 처음 나오는 순서
/// 그대로 적으면 이 배열도 같은 순서가 된다.
///
/// 표에 없는 레벨이거나 배열 길이가 차 수보다 모자라면 `Diorama.bodyColor(forVehicleID:)`의
/// 자동 순환으로 조용히 넘어간다 — 색을 안 정해도 판은 뜬다.
///
/// **소방차·경찰차 칸에 적힌 색은 이제 안 쓰인다.** 아래 `fireVehicles`·`policeVehicles`에
/// 오른 차는 종류가 색까지 들고 온다(`VehicleKind.forcedColor`) — 소방차는 `cherry`,
/// 경찰차는 흰 몸통에 파란 보닛이다. `colors`에 남은 `tomato`·`navy`·`teal` 같은 값은
/// 전용 모델이 없던 시절의 임시 표기라 그대로 둬도 무해하지만, 이제 화면에는 안 나온다.
enum LevelPalette {
    static let colors: [String: [DioramaColor]] = [
        // A(초록) B(노란버스) D(보라) E(파랑) — X는 목표차(하양, 아래 targetColors).
        "1": [Diorama.leaf, Diorama.mustard, Diorama.lilac, Diorama.blue],
        // B(노란버스) C(초록) D(빨간소방차) — A는 목표차(하양, 아래 targetColors).
        "2": [Diorama.mustard, Diorama.leaf, Diorama.tomato],
        // E(노란포크레인) B(빨간소방차) C(초록) D(노란버스) — A는 목표차(하양, 아래 targetColors).
        "3": [Diorama.mustard, Diorama.tomato, Diorama.leaf, Diorama.mustard],
        // A(노란트럭) B(초록) C(보라) E(빨간소방차) F(노란버스) G(남색) — D는 목표차(하양, 아래 targetColors).
        "4": [Diorama.mustard, Diorama.leaf, Diorama.lilac, Diorama.tomato, Diorama.mustard, Diorama.navy],
        // A(초록) C(노란버스) D(보라) E(파랑) — B는 목표차(하양, 아래 targetColors).
        "5": [Diorama.leaf, Diorama.mustard, Diorama.lilac, Diorama.blue],
        // A(초록) C(보라) D(노란포크레인) E(파랑) — B는 목표차(하양, 아래 targetColors).
        "6": [Diorama.leaf, Diorama.lilac, Diorama.mustard, Diorama.blue],
        // B(노란버스) D(빨간소방차) C(노란트럭) E(빨간소방차, D와 쌍둥이) F(경찰차, 임시로 blue —
        // 경찰차 전용 모델이 생기면 VehicleKind에 .police 같은 걸 추가하고 여기도 바꿔야 한다) —
        // A는 목표차(하양, 아래 targetColors).
        "7": [Diorama.mustard, Diorama.tomato, Diorama.mustard, Diorama.tomato, Diorama.blue],
        // A(초록) C(보라) E(노란버스) D(빨간소방차) — B는 목표차(하양, 아래 targetColors).
        "8": [Diorama.leaf, Diorama.lilac, Diorama.mustard, Diorama.tomato],
        // B(노란버스) C(빨간소방차) D(파란자동차) E(보라자동차) F(노란트럭) — A는 목표차(하양, 아래 targetColors).
        "9": [Diorama.mustard, Diorama.tomato, Diorama.blue, Diorama.lilac, Diorama.mustard],
        // A(초록) B(노란포크레인) C(빨간소방차) D(보라) F(노란버스) G(파랑) H(경찰차, 임시로 navy —
        // G가 이미 blue를 쓰고 있어 같은 판에서 겹치지 않게 남색으로 뒀다. 경찰차 전용 모델이
        // 생기면 VehicleKind에 .police 같은 걸 추가하고 여기도 바꿔야 한다) I(빨간트럭) —
        // E는 목표차(하양, 아래 targetColors).
        "10": [Diorama.leaf, Diorama.mustard, Diorama.tomato, Diorama.lilac, Diorama.mustard,
               Diorama.blue, Diorama.navy, Diorama.tomato],
        // A(노란버스) B(초록) C(보라) E(파랑) F(경찰차, 임시로 navy — 레벨7의 blue 대신 쓴 이유는
        // 위 레벨10과 같다) G(빨간소방차) H(보라, C와 같은 색) — D는 목표차(하양, 아래 targetColors).
        "11": [Diorama.mustard, Diorama.leaf, Diorama.lilac, Diorama.blue, Diorama.navy,
               Diorama.tomato, Diorama.lilac],
        // A(노란트럭) B(초록) D(빨간소방차) E(노란버스) F(보라) — C는 목표차(하양, 아래 targetColors).
        "12": [Diorama.mustard, Diorama.leaf, Diorama.tomato, Diorama.mustard, Diorama.lilac],
        // A(노란버스) D(빨간소방차) C(노란포크레인) — B는 목표차(하양, 아래 targetColors).
        "13": [Diorama.mustard, Diorama.tomato, Diorama.mustard],
        // A(초록) B(보라) D(노란버스) C(파랑) H(경찰차, 임시로 navy — 레벨10·11과 같은 이유)
        // F(빨간소방차) G(보라, B와 같은 색) — E는 목표차(하양, 아래 targetColors).
        "14": [Diorama.leaf, Diorama.lilac, Diorama.mustard, Diorama.blue, Diorama.navy,
               Diorama.tomato, Diorama.lilac],
        // A(경찰차, 임시로 navy) C(보라) D(노란버스) E(분홍) F(경찰차, 임시로 blue — 같은 판에
        // 경찰차가 둘이라 A와 겹치지 않게 파랑으로 갈랐다) — B는 목표차(하양, 아래 targetColors).
        "15": [Diorama.navy, Diorama.lilac, Diorama.mustard, Diorama.pink, Diorama.blue],
        // A(노란버스) B(초록) C(빨간소방차) E(보라) F(노란트럭) — D는 목표차(하양, 아래 targetColors).
        "16": [Diorama.mustard, Diorama.leaf, Diorama.tomato, Diorama.lilac, Diorama.mustard],
        // A(노란포크레인) B(초록) D(빨간소방차) E(보라) F(파랑) G(경찰차, 임시로 teal — 이 판은
        // 남색자동차(H)가 따로 있어 navy를 못 쓰므로 청록으로 갈랐다) H(남색자동차) I(노란버스) —
        // C는 목표차(하양, 아래 targetColors).
        "17": [Diorama.mustard, Diorama.leaf, Diorama.tomato, Diorama.lilac, Diorama.blue,
               Diorama.teal, Diorama.navy, Diorama.mustard],
        // A(노란버스) B(빨간소방차) D(초록) F(노란트럭) E(보라) — C는 목표차(하양, 아래 targetColors).
        "18": [Diorama.mustard, Diorama.tomato, Diorama.leaf, Diorama.mustard, Diorama.lilac],
        // A(노란버스) B(빨간소방차) E(초록) F(보라) D(노란트럭) — C는 목표차(하양, 아래 targetColors).
        "19": [Diorama.mustard, Diorama.tomato, Diorama.leaf, Diorama.lilac, Diorama.mustard],
        // A(노란버스) B(초록) C(갈색 — clay가 갈색 계열까지 맡는다) E(파랑) F(빨간소방차) G(노란트럭)
        // H(경찰차, 임시로 navy) — D는 목표차(하양, 아래 targetColors).
        "20": [Diorama.mustard, Diorama.leaf, Diorama.clay, Diorama.blue, Diorama.tomato,
               Diorama.mustard, Diorama.navy],
        // A(노란버스) C(빨간소방차) D(초록) E(보라) F(경찰차, 임시로 navy) G(노란포크레인) —
        // B는 목표차(하양, 아래 targetColors).
        "21": [Diorama.mustard, Diorama.tomato, Diorama.leaf, Diorama.lilac, Diorama.navy,
               Diorama.mustard],
        // A(노란버스) D(빨간소방차) B(노란트럭) F(초록) E(보라) G(파랑) — C는 목표차(하양, 아래 targetColors).
        "22": [Diorama.mustard, Diorama.tomato, Diorama.mustard, Diorama.leaf, Diorama.lilac,
               Diorama.blue],
        // A(초록) B(노랑버스) D(보라) E(파랑) G(노랑) H(남색자동차) F(빨간소방차) —
        // C는 목표차(하양, 아래 targetColors).
        "23": [Diorama.leaf, Diorama.mustard, Diorama.lilac, Diorama.blue, Diorama.mustard,
               Diorama.navy, Diorama.tomato],
        // A(노란버스) B(초록) C(보라) E(파랑) F(경찰차, 임시로 teal — G가 이미 navy라 갈랐다)
        // G(남색자동차) H(빨간소방차) — D는 목표차(하양, 아래 targetColors).
        "24": [Diorama.mustard, Diorama.leaf, Diorama.lilac, Diorama.blue, Diorama.teal,
               Diorama.navy, Diorama.tomato],
        // A(노란버스) B(초록) C(갈색 — clay) D(빨간소방차) F(파랑) G(경찰차, 임시로 navy)
        // H(노란포크레인) I(주황 — clay, C와 같은 색) J(초록, B와 같은 색) — E는 목표차(하양, 아래 targetColors).
        "25": [Diorama.mustard, Diorama.leaf, Diorama.clay, Diorama.tomato, Diorama.blue,
               Diorama.navy, Diorama.mustard, Diorama.clay, Diorama.leaf],
        // A(초록) B(분홍) C(파랑) D(경찰차, 임시로 navy) E(보라) G(노란버스) H(빨간소방차)
        // K(노란트럭) I(초록, A와 같은 색) J(경찰차, 임시로 teal — D가 이미 navy라 갈랐다) —
        // F는 목표차(하양, 아래 targetColors).
        "26": [Diorama.leaf, Diorama.pink, Diorama.blue, Diorama.navy, Diorama.lilac,
               Diorama.mustard, Diorama.tomato, Diorama.mustard, Diorama.leaf, Diorama.teal],
        // A(연두 — leaf와 갈리게 새로 만든 lime) B(보라) C(노랑) D(경찰차, 임시로 blue —
        // H가 이미 남색이라 갈랐다) F(노란버스) G(빨간소방차) H(남색자동차) K(초록)
        // I(경찰차, 임시로 teal — D와 겹치지 않게 또 갈랐다) J(갈색 — clay) —
        // E는 목표차(하양, 아래 targetColors).
        "27": [Diorama.lime, Diorama.lilac, Diorama.mustard, Diorama.blue, Diorama.mustard,
               Diorama.tomato, Diorama.navy, Diorama.leaf, Diorama.teal, Diorama.clay],
        // A(노란버스) B(연두) D(빨간소방차) E(보라) F(노란트럭) G(파랑) H(경찰차, 임시로 teal —
        // I가 이미 남색이라 갈랐다) I(남색자동차) — C는 목표차(하양, 아래 targetColors).
        "28": [Diorama.mustard, Diorama.lime, Diorama.tomato, Diorama.lilac, Diorama.mustard,
               Diorama.blue, Diorama.teal, Diorama.navy],
        // A(연두) B(자주색) C(노란포크레인) E(파랑) F(빨간소방차) G(경찰차, 임시로 teal — H가 이미
        // 남색이라 갈랐다) H(남색자동차) J(초록) I(노란버스) — D는 목표차(하양, 아래 targetColors).
        "29": [Diorama.lime, Diorama.magenta, Diorama.mustard, Diorama.blue, Diorama.tomato,
               Diorama.teal, Diorama.navy, Diorama.leaf, Diorama.mustard],
        // B(노란버스) D(연두) C(빨간소방차) E(자주색) F(주황) — A는 목표차(하양, 아래 targetColors).
        "30": [Diorama.mustard, Diorama.lime, Diorama.tomato, Diorama.magenta, Diorama.clay],
        // A(연두) B(자주색) D(노랑버스) C(파랑) F(경찰차, 임시로 teal — G가 이미 남색이라 갈랐다)
        // G(남색) M(빨간소방차) I(초록) K(경찰차, 임시로 pink — F·G와 겹치지 않게 갈랐다)
        // L(갈색) J(노랑, D와 같은 색) — E는 목표차(하양, 아래 targetColors).
        "31": [Diorama.lime, Diorama.magenta, Diorama.mustard, Diorama.blue, Diorama.teal,
               Diorama.navy, Diorama.tomato, Diorama.leaf, Diorama.pink, Diorama.clay, Diorama.mustard],
        // A(노란버스) B(분홍) C(자주색) D(빨간소방차) F(노란트럭) G(파랑) H(경찰차, 임시로 teal —
        // J가 이미 남색이라 갈랐다) J(남색) L(초록) I(경찰차, 임시로 lime — H와 겹치지 않게 또
        // 갈랐다) K(갈색) — E는 목표차(하양, 아래 targetColors).
        "32": [Diorama.mustard, Diorama.pink, Diorama.magenta, Diorama.tomato, Diorama.mustard,
               Diorama.blue, Diorama.teal, Diorama.navy, Diorama.leaf, Diorama.lime, Diorama.clay],
        // A(연두) B(자주색) C(파랑) D(경찰차, 임시로 teal — F가 이미 남색이라 갈랐다) F(남색)
        // G(노랑버스) H(초록) I(경찰차, 임시로 pink — D와 겹치지 않게 또 갈랐다) —
        // E는 목표차(하양, 아래 targetColors).
        "33": [Diorama.lime, Diorama.magenta, Diorama.blue, Diorama.teal, Diorama.navy,
               Diorama.mustard, Diorama.leaf, Diorama.pink],
        // A(연두) B(노란포크레인) C(빨간소방차) D(노란버스) F(자주색) G(파랑) H(경찰차, 임시로 navy)
        // I(초록) — E는 목표차(하양, 아래 targetColors).
        "34": [Diorama.lime, Diorama.mustard, Diorama.tomato, Diorama.mustard, Diorama.magenta,
               Diorama.blue, Diorama.navy, Diorama.leaf],
        // A(연두) B(노란트럭) C(자주색) D(파랑) E(경찰차, 임시로 navy) G(보라) H(초록)
        // I(경찰차, 임시로 teal — E와 겹치지 않게 갈랐다) J(갈색) — F는 목표차(하양, 아래 targetColors).
        "35": [Diorama.lime, Diorama.mustard, Diorama.magenta, Diorama.blue, Diorama.navy,
               Diorama.lilac, Diorama.leaf, Diorama.teal, Diorama.clay],
        // A(노랑) B(자주색) C(노란버스) D(빨간소방차) F(노란트럭) G(빨간버스 — 소방차가 아니라
        // 그냥 빨간 버스라 tomato를 그대로 쓴다) H(파랑) I(경찰차, 임시로 navy) J(보라) —
        // E는 목표차(하양, 아래 targetColors).
        "36": [Diorama.mustard, Diorama.magenta, Diorama.mustard, Diorama.tomato, Diorama.mustard,
               Diorama.tomato, Diorama.blue, Diorama.navy, Diorama.lilac],
        // A(노란버스) B(연두) C(자주색) D(파랑) E(경찰차, 임시로 navy) G(빨간소방차) H(노란트럭)
        // I(보라) K(초록) J(경찰차, 임시로 teal — E와 겹치지 않게 갈랐다) L(빨간트럭 — 소방차가
        // 아니라 그냥 빨간 트럭이라 tomato를 그대로 쓴다) — F는 목표차(하양, 아래 targetColors).
        "37": [Diorama.mustard, Diorama.lime, Diorama.magenta, Diorama.blue, Diorama.navy,
               Diorama.tomato, Diorama.mustard, Diorama.lilac, Diorama.leaf, Diorama.teal,
               Diorama.tomato],
        // A(노란포크레인) B(연두) C(갈색) E(파랑) F(빨간소방차) I(노란버스) G(경찰차, 임시로 navy)
        // H(보라) — D는 목표차(하양, 아래 targetColors).
        "38": [Diorama.mustard, Diorama.lime, Diorama.clay, Diorama.blue, Diorama.tomato,
               Diorama.mustard, Diorama.navy, Diorama.lilac],
        // A(연두) B(자주색) C(노란버스) D(파랑) E(분홍) G(보라) H(초록) I(경찰차, 임시로 navy)
        // J(갈색) L(노랑) K(주황 — clay, J와 같은 색) — F는 목표차(하양, 아래 targetColors).
        "39": [Diorama.lime, Diorama.magenta, Diorama.mustard, Diorama.blue, Diorama.pink,
               Diorama.lilac, Diorama.leaf, Diorama.navy, Diorama.clay, Diorama.mustard,
               Diorama.clay],
        // A(연두) B(자주색) C(노란트럭) D(파랑) E(경찰차, 임시로 navy) G(빨간소방차) I(보라)
        // H(초록) J(경찰차, 임시로 teal — E와 겹치지 않게 갈랐다) K(갈색) L(노란버스) —
        // F는 목표차(하양, 아래 targetColors).
        "40": [Diorama.lime, Diorama.magenta, Diorama.mustard, Diorama.blue, Diorama.navy,
               Diorama.tomato, Diorama.lilac, Diorama.leaf, Diorama.teal, Diorama.clay,
               Diorama.mustard],
    ]

    /// 목표차 색을 기본값(tomato) 대신 다른 색으로 두는 레벨만 여기 적는다.
    static let targetColors: [String: DioramaColor] = [
        "1": Diorama.ivory,
        "2": Diorama.ivory,
        "3": Diorama.ivory,
        "4": Diorama.ivory,
        "5": Diorama.ivory,
        "6": Diorama.ivory,
        "7": Diorama.ivory,
        "8": Diorama.ivory,
        "9": Diorama.ivory,
        "10": Diorama.ivory,
        "11": Diorama.ivory,
        "12": Diorama.ivory,
        "13": Diorama.ivory,
        "14": Diorama.ivory,
        "15": Diorama.ivory,
        "16": Diorama.ivory,
        "17": Diorama.ivory,
        "18": Diorama.ivory,
        "19": Diorama.ivory,
        "20": Diorama.ivory,
        "21": Diorama.ivory,
        "22": Diorama.ivory,
        "23": Diorama.ivory,
        "24": Diorama.ivory,
        "25": Diorama.ivory,
        "26": Diorama.ivory,
        "27": Diorama.ivory,
        "28": Diorama.ivory,
        "29": Diorama.ivory,
        "30": Diorama.ivory,
        "31": Diorama.ivory,
        "32": Diorama.ivory,
        "33": Diorama.ivory,
        "34": Diorama.ivory,
        "35": Diorama.ivory,
        "36": Diorama.ivory,
        "37": Diorama.ivory,
        "38": Diorama.ivory,
        "39": Diorama.ivory,
        "40": Diorama.ivory,
    ]

    /// 3칸차 중 트럭이 아니라 **버스**로 그릴 차의 id들.
    ///
    /// 2칸차는 항상 승용차라 여기 올 일이 없다. 표에 없는 3칸차는 지금까지처럼 트럭으로
    /// 그려진다 — `make-level` 스킬이 자동차 목록에서 "버스"라고 부른 차를 여기 추가한다.
    static let busVehicles: [String: Set<Int>] = [
        "1": [2],
        "2": [1],
        "3": [4],
        "4": [5],
        "5": [2],
        "7": [1],
        "8": [3],
        "9": [1],
        "10": [5],
        "11": [1],
        "12": [4],
        "13": [1],
        "14": [3],
        "15": [3],
        "16": [1],
        "17": [8],
        "18": [1],
        "19": [1],
        "20": [1],
        "21": [1],
        "23": [2],
        "24": [1],
        "25": [1],
        "26": [6],
        "27": [5],
        "28": [1],
        "29": [9],
        "30": [1],
        "31": [3],
        "32": [1],
        "33": [6],
        "36": [3, 6],
        "37": [1],
        "38": [6],
        "39": [3],
        "40": [11],
    ]

    /// 3칸차 중 **소방차**로 그릴 차의 id들. 표에 없으면 트럭이나 버스다.
    ///
    /// 값은 `colors` 주석에 이미 적혀 있던 "빨간소방차" 표기를 그대로 옮긴 것이다 —
    /// 전용 모델이 없던 동안 `tomato`로 임시 표시해 두었던 그 차들이다.
    /// 색은 여기서 정하지 않는다: `VehicleKind.fire`가 `cherry`를 들고 온다.
    ///
    /// **한 판에 여럿 두면 사다리가 특징이 아니라 배경이 된다.** 레벨 7은 "쌍둥이"로 일부러
    /// 두 대를 둔 판이라 예외로 남겨 뒀다 — 새 판에서는 한 대를 기본으로 잡아라.
    static let fireVehicles: [String: Set<Int>] = [
        "2": [3],
        "3": [2],
        "4": [4],
        "7": [2, 4],
        "8": [4],
        "9": [2],
        "10": [3],
        "11": [6],
        "12": [3],
        "13": [2],
        "14": [6],
        "16": [3],
        "17": [3],
        "18": [2],
        "19": [2],
        "20": [5],
        "21": [2],
        "22": [2],
        "23": [7],
        "24": [7],
        "25": [4],
        "26": [7],
        "27": [6],
        "28": [3],
        "29": [5],
        "30": [3],
        "31": [7],
        "32": [4],
        "34": [3],
        "36": [4],
        "37": [6],
        "38": [5],
        "40": [6],
    ]

    /// 3칸차 중 **포크레인**으로 그릴 차의 id들. 표에 없으면 트럭이나 버스다.
    ///
    /// 소방차와 같은 규칙이다 — **한 판에 한 대.** 궤도와 앞으로 뻗은 팔이 특징인데
    /// 여럿 두면 그게 특징이 아니라 배경이 된다.
    ///
    /// 여기 오른 차는 전부 원래 그냥 노란 트럭이던 자리다 — 버스도 소방차도 아닌
    /// 3칸차가 판마다 하나씩 있어서, 3칸차 셋이 다 트럭으로만 보이던 판들에 골라 넣었다.
    /// 색은 `colors` 표가 정한다(전부 `mustard`) — 포크레인은 노랑이 관습이라
    /// 그대로 두는 게 무슨 기계인지 빨리 읽힌다.
    static let excavatorVehicles: [String: Set<Int>] = [
        "3": [1],
        "6": [3],
        "10": [2],
        "13": [3],
        "17": [1],
        "21": [6],
        "25": [7],
        "29": [3],
        "34": [2],
        "38": [1],
    ]

    /// 2칸차 중 **경찰차**로 그릴 차의 id들. 표에 없으면 승용차다.
    ///
    /// 경찰차도 색을 스스로 정한다(흰 몸통 + 파란 보닛·트렁크) — `colors` 표에 이 차의
    /// 색을 적어 둬도 무시된다. 판별 색을 쓰고 싶으면 여기서 빼면 된다.
    static let policeVehicles: [String: Set<Int>] = [
        "7": [5],
        "10": [7],
        "11": [5],
        "14": [5],
        "15": [1, 5],
        "17": [6],
        "20": [7],
        "21": [5],
        "24": [5],
        "25": [6],
        "26": [4, 10],
        "27": [4, 9],
        "28": [7],
        "29": [6],
        "31": [5, 9],
        "32": [7, 10],
        "33": [4, 8],
        "34": [7],
        "35": [5, 8],
        "36": [8],
        "37": [5, 10],
        "38": [7],
        "39": [8],
        "40": [5, 9],
    ]

    static func color(of vehicle: Vehicle, in levelName: String) -> DioramaColor {
        if vehicle.isTarget { return targetColors[levelName] ?? Diorama.tomato }
        guard let list = colors[levelName], vehicle.id >= 1, vehicle.id <= list.count else {
            return Diorama.bodyColor(forVehicleID: vehicle.id)
        }
        return list[vehicle.id - 1]
    }

    /// 길이가 먼저 갈래를 정하고, 그 안에서 표가 종류를 고른다 —
    /// 2칸은 승용차 아니면 경찰차, 3칸은 트럭·버스·소방차·포크레인이다.
    /// 조형이 길이를 깔고 있어서 뒤바꿔 쓸 수 없다(2칸 소방차는 사다리를 얹을 화물칸이 없고,
    /// 2칸 포크레인은 궤도 뒤로 상부체를, 그 앞으로 팔을 놓을 자리가 없다).
    ///
    /// **한 차가 두 표에 동시에 오르면 여기 적힌 순서가 이긴다.** 표를 손으로 쓰다 보면
    /// 생기는 일이라, 조용히 둘 다 되는 것보다 순서가 정해져 있는 편이 낫다.
    static func kind(of vehicle: Vehicle, in levelName: String) -> VehicleKind {
        guard vehicle.length >= 3 else {
            return policeVehicles[levelName]?.contains(vehicle.id) == true ? .police : .car
        }
        if fireVehicles[levelName]?.contains(vehicle.id) == true { return .fire }
        if excavatorVehicles[levelName]?.contains(vehicle.id) == true { return .excavator }
        return busVehicles[levelName]?.contains(vehicle.id) == true ? .bus : .truck
    }
}
