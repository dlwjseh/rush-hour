/// 앱이 들고 다니는 레벨 묶음.
///
/// **레벨은 여기 텍스트로 산다.** 번들 리소스로 빼지 않은 건 `swift test`와 앱이 같은 걸 읽게
/// 하려는 것이다 — `Bundle.module`을 타면 Foundation이 딸려 오고, Xcode의 로컬 패키지 참조에서
/// 리소스가 복사되는지를 플랫폼마다 따로 믿어야 한다. 여기 있는 한 그 문제가 아예 없다.
///
/// 격자 문법은 `Level.parse(_:)`에 적혀 있다. **새 판을 만들 땐 `source`에 이어 쓰고
/// `swift test`를 돌려라** — 풀리는지도, 적어 둔 등급이 맞는지도, 순서가 쉬운 것부터인지도
/// 테스트가 따진다. 등급을 모르겠으면 아무거나 적고 돌려 봐라. 틀리면 맞는 값을 알려 준다.
public enum LevelCatalog {

    /// 순서가 곧 난이도 순서다. 판을 잠그지는 않으니(앱 쪽 `LevelStore`) 이 순서는
    /// "처음 하는 사람이 자연히 밟게 되는 길"이고, 테스트가 그 오름차순을 지킨다.
    public static let all: [Level] = {
        // 텍스트는 컴파일 타임에 고정돼 있고 테스트가 유효성을 지킨다.
        try! Level.parse(source)
    }()

    public static func level(named name: String) -> Level? {
        all.first { $0.name == name }
    }

    /// 손으로 쓴 판들. 쉬운 것부터.
    ///
    /// `#`로 시작하는 줄이 이름, 그다음이 등급, 그리고 6줄짜리 격자다.
    /// 같은 글자가 이어지면 차 한 대이고 `X`가 목표차, `.`이 빈 칸이다.
    /// **출구 줄은 안 적는다** — `X`가 놓인 줄이 곧 출구라 몇 판은 아래쪽으로 뚫려 있다.
    public static let source = """
        # 첫 걸음
        난이도: 입문

        ......
        ......
        XX.A..
        ...A..
        ......
        ......

        # 두 겹
        난이도: 입문

        A....E
        A.B..E
        XXB..E
        ...C..
        ...C..
        DDD...

        # 옆으로 비켜
        난이도: 입문

        AA..BB
        ..C.D.
        XXC.D.
        ..C.D.
        ..FF..
        ...GG.

        # 아래층 정리
        난이도: 입문

        AAB.CC
        D.B.E.
        DXX.EF
        DG.HEF
        .G.HJJ
        ..KKLL

        # 정식 카드 1번
        난이도: 입문

        AA...O
        P..Q.O
        PXXQ.O
        P..Q..
        B...CC
        B.RRR.

        # 도미노
        난이도: 입문
        특수차: A=경찰차, D=소방차, E=구급차

        ..AAD.
        ..B.D.
        XXBCDE
        FF.C.E
        .G.H.E
        .G.HII

        # 앞차부터
        난이도: 보통
        특수차: A=소방차, E=구급차, G=경찰차

        VAAAE.
        V..CE.
        XX.CEF
        GGO..F
        ..OH.F
        .MMHII

        # 아래로 돌아
        난이도: 보통

        ..NHII
        ..NH.F
        GGG..F
        XX.CEF
        V..CE.
        V.AAE.

        # 자리 바꾸기
        난이도: 보통

        V.AAE.
        VOOCE.
        XX.CEF
        GGG..F
        ..NH.F
        ..NHII

        # 반대편
        난이도: 보통

        ..NHII
        ..NH.F
        GGG..F
        XX.CEF
        V..CE.
        VAAAE.

        # 퇴근길
        난이도: 어려움
        특수차: A=소방차, E=구급차, V=경찰차

        VAAAE.
        V..CE.
        XX.CEF
        GGG..F
        M.NH.F
        M.NHII

        # 꽉 막힌 사거리
        난이도: 어려움

        ..NHII
        ..NH.F
        GGG..F
        XX.CEF
        VOOCE.
        VAAAE.
        """
}
