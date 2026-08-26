/// 앱이 들고 다니는 레벨 묶음.
///
/// **레벨은 여기 텍스트로 산다.** 번들 리소스로 빼지 않은 건 `swift test`와 앱이 같은 걸 읽게
/// 하려는 것이다 — `Bundle.module`을 타면 Foundation이 딸려 오고, Xcode의 로컬 패키지 참조에서
/// 리소스가 복사되는지를 플랫폼마다 따로 믿어야 한다. 여기 있는 한 그 문제가 아예 없다.
///
/// 격자 문법은 `Level.parse(_:)`에 적혀 있다. **새 판을 만들 땐 `source`에 이어 쓰고
/// `swift test`를 돌려라** — 풀리는지는 테스트가 반드시 따진다. 순서·번호·등급은 만든 사람이
/// 정하는 값이라 테스트가 강제로 고치지 않는다(솔버가 잰 최단 수·등급은 참고로만 찍힌다).
public enum LevelCatalog {

    /// 순서·등급 둘 다 만든 사람이 직접 정한다 — 솔버가 잰 최단 수로 자동 정렬하거나
    /// 등급을 고치지 않는다. 판을 잠그지는 않으니(앱 쪽 `LevelStore`) 이 순서가
    /// "처음 하는 사람이 자연히 밟게 되는 길"이다. 최단 수 하나로는 체감 난이도를
    /// 다 담지 못한다는 판단이다.
    public static let all: [Level] = {
        // 텍스트는 컴파일 타임에 고정돼 있고 테스트가 유효성을 지킨다.
        try! Level.parse(source)
    }()

    public static func level(named name: String) -> Level? {
        all.first { $0.name == name }
    }

    /// 손으로 쓴 판들. 만든 순서 그대로 이어 붙인다.
    ///
    /// `#`로 시작하는 줄이 이름, 그다음이 등급, 그리고 6줄짜리 격자다.
    /// 같은 글자가 이어지면 차 한 대이고 `X`가 목표차, `.`이 빈 칸이다.
    /// **출구 줄은 안 적는다** — `X`가 놓인 줄이 곧 출구라 몇 판은 아래쪽으로 뚫려 있다.
    ///
    /// 이름을 안 짓기로 했다 — 번호만 매긴다(`make-level` 스킬, `.claude/skills/make-level/`).
    public static let source = """
        # 1
        난이도: 입문

        ..A...
        ..ABBB
        ..XXD.
        ....D.
        ....E.
        ....E.

        # 2
        난이도: 입문

        ....B.
        ....B.
        ..XXB.
        ......
        ..CDDD
        ..C...

        # 3
        난이도: 입문

        .....E
        .....E
        XX...E
        BCCDDD
        B.....
        B.....

        # 4
        난이도: 입문

        AAA..B
        ..C..B
        XXC..E
        ..F..E
        ..F..E
        ..F.GG

        # 5
        난이도: 입문

        ...A.C
        ...A.C
        ...XXC
        ...D..
        ...DEE
        ......

        # 6
        난이도: 입문

        .....A
        .....A
        ...XXC
        ...D.C
        ...DEE
        ...D..

        # 7
        난이도: 입문

        ..B...
        ..B...
        XXB..D
        CCC..D
        EEE..D
        ....FF

        # 8
        난이도: 입문

        ..A...
        ..A...
        XXC...
        ..C..E
        ..DDDE
        .....E

        # 9
        난이도: 입문

        ......
        ......
        ...XXB
        CCC.DB
        ..E.DB
        ..EFFF

        # 10
        난이도: 입문

        ..AABC
        D...BC
        DXXFBC
        ...F..
        ..GFHH
        ..GIII

        # 11
        난이도: 보통

        .AAABB
        ....CC
        XXE..F
        ..E..F
        GGG..H
        .....H

        # 12
        난이도: 보통

        ..A.B.
        ..A.BD
        ..AXXD
        ...E.D
        ...EFF
        ...E..

        # 13
        난이도: 보통

        ..A...
        ..A...
        XXA...
        .....D
        CCC..D
        .....D

        # 14
        난이도: 보통

        .ABBD.
        .ACCDH
        XXF.DH
        ..FGG.
        ..F...
        ......

        # 15
        난이도: 보통

        ...A..
        ...A..
        XX.C..
        ...CD.
        .EFFD.
        .E..D.

        # 16
        난이도: 보통

        .ABBC.
        .A..C.
        .AXXC.
        ......
        ..EFFF
        ..E...

        # 17
        난이도: 보통

        .....A
        .....A
        BXXDEA
        B..DE.
        F.GDHH
        F.GIII

        # 18
        난이도: 보통

        AAAB..
        ...B..
        XX.B..
        .D...F
        .DEE.F
        .....F

        # 19
        난이도: 보통

        ..A..B
        ..A..B
        ..AXXB
        ......
        ...EFF
        DDDE..

        # 20
        난이도: 보통

        AAAB.C
        ...B.C
        XXE...
        F.E...
        FGGGHH
        F.....

        # 21
        난이도: 어려움

        ...A..
        ...A..
        .XXAC.
        ....C.
        DEFFC.
        DEGGG.

        # 22
        난이도: 어려움

        .A....
        .A....
        .AXXD.
        BBB.D.
        ..F.D.
        EEFGG.

        # 23
        난이도: 어려움

        ..A.B.
        ..A.B.
        ..XXB.
        ..DEE.
        ..DGHH
        FFFG..

        # 24
        난이도: 어려움

        AAA.BC
        ....BC
        XXE...
        F.E...
        FGGHHH
        ......

        # 25
        난이도: 어려움

        AAAB.C
        ..DB.C
        XXD..F
        ..DGGF
        HHH.I.
        .JJ.I.

        # 26
        난이도: 어려움

        ABBCD.
        A.ECDG
        XXE.HG
        KKK.HG
        .IJJH.
        .I....

        # 27
        난이도: 어려움

        A.BCDD
        A.BC..
        XXFG.H
        ..FG.H
        ..FG.K
        .IIJJK

        # 28
        난이도: 어려움

        ..A.B.
        ..A.BD
        ..AXXD
        .EEF.D
        GH.FII
        GH.F..

        # 29
        난이도: 어려움

        AABC..
        ..BC..
        .XXC..
        ....EF
        GHJJEF
        GHIIIF

        # 30
        난이도: 어려움

        ......
        ......
        ..XXB.
        DDC.B.
        E.C.B.
        E.C.FF

        # 31
        난이도: 전문가

        ABBD..
        ACCD..
        XXFD..
        ..FGGM
        IIK.LM
        JJK.LM

        # 32
        난이도: 전문가

        AAABBC
        ..D..C
        XXDF..
        ..DFG.
        HJJFGL
        HIIKKL

        # 33
        난이도: 전문가

        ..A.BB
        ..A.C.
        .DXXC.
        .D..FF
        GGG.HI
        ....HI

        # 34
        난이도: 전문가

        A..BBB
        ACCC.D
        XXFG.D
        ..FG.D
        ...HII
        ...H..

        # 35
        난이도: 전문가

        A.BBBC
        A.DE.C
        XXDE.G
        .HHI.G
        ...IJJ
        ......

        # 36
        난이도: 전문가

        AABC..
        D.BC..
        DXXC..
        D..FFF
        GGG.HI
        JJ..HI

        # 37
        난이도: 전문가

        AAABBC
        ..DEEC
        XXD.GH
        I..KGH
        IJJKGH
        ..LLL.

        # 38
        난이도: 전문가

        A..BCC
        A..B..
        AXXE..
        FFFE.I
        ..GHHI
        ..G..I

        # 39
        난이도: 전문가

        AA.BCD
        E..BCD
        E.XXCG
        ...HHG
        IIJ.LL
        ..JKK.

        # 40
        난이도: 전문가

        AA..BC
        DE..BC
        DE.XXC
        G..I..
        GHHIJJ
        GKKLLL
        """
}
