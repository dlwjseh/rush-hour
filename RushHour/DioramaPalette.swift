import SwiftUI
import RealityKit

#if canImport(UIKit)
import UIKit
typealias PlatformColor = UIColor
#else
import AppKit
typealias PlatformColor = NSColor
#endif

/// 아트 디렉션 "흰 미니어처 극장"의 색.
///
/// SwiftUI와 RealityKit이 서로 다른 색 타입을 쓰기 때문에 한 곳에서 둘 다 만들어 준다.
/// 여기 있는 색만 쓰고, 화면 어디서도 리터럴 색을 직접 적지 않는다.
struct DioramaColor {
    let red: Double
    let green: Double
    let blue: Double

    init(_ hex: UInt32) {
        red   = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue  = Double(hex & 0xFF) / 255
    }

    private init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// 흰색 쪽으로 섞은 색. 등급 알약 바탕처럼 차 색을 옅게 깔 때 쓴다.
    /// 새 색을 팔레트에 늘리지 않고 관계를 유지하려는 것이다.
    ///
    /// **무채색 계조(paper·canvas·frame)에는 쓰지 마라.** 이미 흰색에 붙어 있어서 거의 안 변하고,
    /// 화면에서 필요한 명도 단계는 계조 이름으로 이미 나와 있다.
    func lightened(_ amount: Double) -> DioramaColor {
        DioramaColor(
            red:   red   + (1 - red)   * amount,
            green: green + (1 - green) * amount,
            blue:  blue  + (1 - blue)  * amount
        )
    }

    /// 검정 쪽으로 섞은 색. 그림자와 홈에 쓴다.
    func darkened(_ amount: Double) -> DioramaColor {
        DioramaColor(red: red * (1 - amount), green: green * (1 - amount), blue: blue * (1 - amount))
    }

    var swiftUI: Color {
        Color(red: red, green: green, blue: blue)
    }

    var platform: PlatformColor {
        PlatformColor(red: red, green: green, blue: blue, alpha: 1)
    }

    /// 무광 사출 플라스틱. 디오라마의 기본 재질이다.
    var mattePlastic: PhysicallyBasedMaterial {
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: platform)
        material.roughness = 0.62
        material.metallic = 0.0
        return material
    }

    /// 반들거리는 재질. 유리창과 헤드라이트에만 쓴다 —
    /// 무광 일색인 씬에서 여기만 빛을 튕겨야 "유리"로 읽힌다.
    var glossyPlastic: PhysicallyBasedMaterial {
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: platform)
        material.roughness = 0.18
        material.metallic = 0.0
        return material
    }
}

enum Diorama {
    /// 무대와 배경은 **무채색 계조 넷**이다. 밝은 데서 어두운 데로 paper → canvas → frame → ink.
    ///
    /// 색을 차에만 남기려고 이렇게 짰다 — 화면에서 색이 있는 것은 곧 "움직이는 것"이다.
    /// 그래서 이 넷은 서로 명도로만 갈린다. 여기에 색기를 섞으면 차 색과 경쟁하기 시작한다.
    ///
    /// **계조 사이 간격을 좁히지 마라.** 흰 위의 흰이라 명도 차가 유일한 단서다.
    /// 특히 `frame`이 흐려지면 받침 윤곽이 사라지고, 윤곽이 사라지면 출구로 파낸 자리도 같이 사라진다.

    /// 떠 있는 면 — 카드, 알약, 주차 칸 바닥.
    static let paper   = DioramaColor(0xFFFFFF)
    /// 배경. 받침과 카드가 여기서 떠 보여야 하므로 순백이 아니다.
    static let canvas  = DioramaColor(0xEDEEF1)
    /// 화면의 윤곽선. 흰 카드·흰 알약이 흰 배경 위에 놓이므로 이 머리카락 테두리가 그것들의 몸이다.
    /// (판 받침은 이제 나무색이다 — 아래 `walnut`.)
    static let frame   = DioramaColor(0xD1D5DC)
    /// 그림자. 색기를 뺀 어두운 회색이라야 흰 바닥에서 얼룩이 아니라 그늘로 읽힌다.
    static let shadow  = DioramaColor(0x5A616D)
    /// 글자와 타이어. 순검정은 흰 배경에서 너무 날카롭다.
    static let ink     = DioramaColor(0x2A2E35)

    /// **판은 이 계조 밖에 있다.** 무대(배경·카드·알약)는 위의 무채색 넷으로 남고,
    /// 판만 검은 타일에 나무 받침이다 — 흰 배경에 흰 판을 올렸더니 판이 배경에서
    /// 떨어져 나오지 못하고 타일이 하얗게 쨍하기만 했다. 판이 어두워지면 흰 화면에서
    /// 판만 뚝 떨어져 나오고, 차 색도 흰 바닥에 씻기지 않는다.
    ///
    /// 나무는 **차 색보다 반드시 탁해야 한다.** 받침은 화면에서 판 다음으로 큰 면이라
    /// 쨍한 나무를 쓰면 그 자체가 색으로 읽혀서 차와 경쟁한다 — `clay`(방해 차)와
    /// 색상이 겹치므로 채도로 갈라 놨다.
    ///
    /// 조명이 어두운 색을 크게 들어 올린다(`frame` 0xD1D5DC가 화면에서는 거의 흰색이다).
    /// **여기 적힌 값보다 밝게 렌더된다** — 눈으로 정하지 말고 렌더해서 맞춰라.
    static let asphalt = DioramaColor(0x1A1C20)
    static let walnut  = DioramaColor(0x6E5238)

    /// 무대 조명. 흰 무대는 빛에 물들기 쉬워서 둘 다 색기를 거의 뺐다 —
    /// 그래도 키를 아주 살짝 따뜻하게, 필을 아주 살짝 차게 둬야 흰 덩어리에 면이 생긴다.
    static let keyLight  = DioramaColor(0xFFFAF2)
    static let fillLight = DioramaColor(0xD6E2F0)

    /// 차 색. tomato는 목표차의 기본색이다(`LevelPalette.targetColors`로 레벨마다 바꿀 수 있다) —
    /// 그 레벨에서 목표차가 다른 색을 쓰기로 했을 때만 방해차 색으로 써도 된다.
    static let tomato  = DioramaColor(0xE8604C)
    static let mustard = DioramaColor(0xF2B134)
    static let teal    = DioramaColor(0x5AA9A4)
    static let lilac   = DioramaColor(0x8E7CC3)
    static let pink    = DioramaColor(0xE79CB0)
    static let leaf    = DioramaColor(0x7FB069)
    /// 연두. `leaf`보다 노란 쪽으로 밀어서 한 판에 초록(`leaf`)과 나란히 놓여도 갈린다.
    static let lime    = DioramaColor(0xA8C24A)
    static let blue    = DioramaColor(0x4A6FA5)
    static let clay    = DioramaColor(0xD98555)
    /// 자주색. `pink`보다 짙고 `lilac`보다 붉게 눌러서 셋이 한 판에 같이 나와도 갈린다.
    static let magenta = DioramaColor(0xA13673)
    /// 남색. `blue`와 같은 계열이라 명도로 갈랐다 — `blue`보다 뚜렷이 어둡고 탁하게 눌러서
    /// 옆에 놓여도 같은 파랑으로 뭉치지 않게 했다.
    static let navy    = DioramaColor(0x2C3E70)
    /// 하얀 차. 판 자체가 검은 타일(`asphalt`)이라 그 위에서는 또렷하지만, 무대 배경(`paper`·`canvas`)과는
    /// 헷갈리지 않게 살짝 눌러 둔다 — 순백(0xFFFFFF)을 그대로 쓰면 카드 배경과 차 색이 같은 값이 된다.
    static let ivory   = DioramaColor(0xE4E0D8)

    /// 유리창. 타이어(ink)보다 살짝 밝게 둬야 뚫린 구멍이 아니라 유리로 보인다.
    static let glass = ink.lightened(0.16)

    /// **등급 전용 색 둘.** 정식 카드의 초록·주황·파랑·빨강을 따라가는데,
    /// 초록과 파랑은 차 색(`leaf`·`blue`)에 이미 있고 주황과 빨강은 없어서 여기서 만든다.
    ///
    /// 차 색으로 쓰지 마라. `tangerine`은 `clay`(방해 차)와 겹친다.
    /// 등급 색은 띠 하나에만 얹히므로 서로 멀리 떨어져 있기만 하면 된다.
    ///
    /// `cherry`에는 예외가 하나 있다 — **소방차**(`VehicleKind.fire`). 원래는 목표차의 기본색
    /// `tomato`와 붙어 있다는 이유로 막아 뒀는데, 소방차는 색이 아니라 **화물칸 위에 누운 흰
    /// 사다리**로 갈린다. 조명이 `cherry`를 크게 들어 올려서 화면에서는 `tomato`와 밝기가 거의
    /// 같으니 **명도로 가르려 들지 마라 — 무늬가 전부다.**
    /// 사다리 없는 빨간 방해차는 여전히 안 된다.
    static let tangerine = DioramaColor(0xE8792B)
    static let cherry    = DioramaColor(0xCE3A33)

    static let bodyColors = [mustard, teal, lilac, pink, leaf, blue, clay]

    /// id로 색을 고정 배정한다. 같은 차는 언제 봐도 같은 색이어야 한다.
    static func bodyColor(forVehicleID id: Int) -> DioramaColor {
        bodyColors[abs(id) % bodyColors.count]
    }

    // MARK: - 긴급차

    /// 경찰차의 보닛·트렁크.
    ///
    /// **검정(`ink`)으로 칠하면 안 된다.** 흑백 순찰차로 짰다가 렌더해 보고 물렀다 —
    /// 판이 검은 타일이라 검은 판을 얹으면 차 앞뒤가 바닥에 그대로 묻히고, 남은 흰 몸통이
    /// 두 토막으로 끊겨 보인다. 차가 아니라 흰 조각 두 개가 놓인 것처럼 된다.
    /// **검은 판 위에서 어두운 색은 형태를 지운다.**
    ///
    /// `navy`도 같은 이유로 위험하다 — 검은 바닥과 너무 가깝다. 검증한 건 `blue` 쪽이다.
    /// 한국 순찰차가 흰 바탕에 파랑인 것도 마침 여기에 맞는다. `blue`가 방해 차 색이기도
    /// 하지만 **여기서는 큰 면이 흰색이라** 파란 차로는 안 읽힌다.
    static let patrol = blue

    /// 흰 몸통(경찰차) 위에 박히는 부품 색.
    ///
    /// **헤드라이트와 휠캡은 원래 `paper`다.** 흰 차에 흰 부품을 박으면 통째로 사라지므로
    /// 이 둘만 어둡게 바꿔 끼운다 — 부품을 지우는 게 아니라 바탕이 바뀐 것에 맞추는 것이다.
    static let trimOnWhite = glass
}
