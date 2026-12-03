import Foundation

/// The traced shelf: art supplied as sprite sheets, imported through
/// `Scripts/trace.py` rather than authored in `Scripts/mascot.py`.
///
/// All four are `mirrored: false`. The stances are asymmetric on purpose and
/// folding one in half to satisfy the symmetry tests would destroy the pose
/// the art was supplied for.
///
/// **None of them has eye boxes.** Spider-Man's lenses, Doom's mask and
/// Cyclops's visor are drawn, so painting the app's own eyes over them would
/// give a pupil to characters who have none. `Expression.frame` takes the
/// empty-eyes path for all four, and the blink puts the tell out instead —
/// the way Pine's lights go out where everybody else's eyes close.
///
/// **The tell is never the thing you would reach for first.** Spider-Man's
/// chest spider fails because the symbiote's is white, and a white spider that
/// turns green is not his spider; the lenses fail because `drawEye` paints
/// over them. What is left is the spider sense — already how the character is
/// drawn thinking, and now actually drawn: the pair of sheets these two were
/// revamped from come with it in three yellows above the head, which retired
/// an entire pass that had been computing the strokes off a head ellipse and
/// stamping them into the empty cells. Doom's is the
/// gold: the belt, the D on the buckle and the clasps at his collar — a tell
/// that is simply part of the costume.
///
/// Cyclops is the one the rule stops applying to. His optic blast is the
/// thing he is famous for *and* the thing the app needs, already drawn,
/// already leaving his head in a straight line. There was nothing to look
/// for.
///
/// It is also the only one the portrait crop does not try to keep. Spidey's
/// sense is round his head, so cropping to his head keeps all of it; Doom
/// wears most of his at the waist, and a crop that reached down for it would
/// show him to the belt everywhere a portrait appears. The portraits are
/// portraits and the badge — which draws the whole sprite — is where the
/// mood is read.
///
/// **Only Cyclops needs a wider frame now.** Doom used to: folded arms and a
/// sweeping cape made him 0.92 wide against the cell's 0.67, and he was given
/// 128 columns rather than be shrunk. The sheet he was revamped onto hangs
/// the cape instead of sweeping it, and he measures 429 x 641 — an aspect of
/// 0.669 against the cell's 0.667, which is as close to free as this gets. He
/// is back in the standard frame. Cyclops keeps his 144, because a figure
/// plus the beam it is firing is not a shape any frame was going to fit.
///
/// That is what `figureWidth` is for: on Cyclops the sprite is 144 wide and
/// the character inside it is 96, so `SpriteLayout` sizes the mood mark and
/// the counter chips off the second number and his furniture stays the size
/// everybody else's is.
///
/// **Three of the four are traced by an exact colour table.** Their sheets
/// are indexed pixel art — 17, 19 and 14 colours, no anti-aliasing — so there
/// is nothing for a threshold to adjudicate: each colour the artist chose
/// gets a slot, and a sheet that changes raises a `KeyError` rather than
/// quietly looking slightly wrong.
///
/// Doom is the fourth and his sheet is a JPEG, 24,128 colours for a drawing
/// made of about eighteen. His palette is *recovered* rather than read —
/// block means over the figure, clustered — and each cell takes the mode of
/// the nearest recovered colour across everything it covers. That only works
/// because he is being scaled down: 641 source rows into 127 cells means two
/// dozen votes decide each one, and ringing loses every vote. On a sheet
/// being scaled up there are no votes to count, which is why the Doom sheet
/// before this one could never be made clean.
///
extension Mascot {

    /// The per-column row offset that turns Iron Man's travelling band into
    /// flame licks rather than a stripe. See the `.ironman` case in
    /// `Expression.tic`.
    ///
    /// Twelve long against a band of three, so the pattern never lines up
    /// with the band it is perturbing, and values of 0 to 2 so a column can
    /// never jump more than one band.
    public static let lick = [0, 2, 1, 0, 1, 2, 1, 0, 2, 1, 1, 0]

    /// Where a traced character's tell radiates from, in cells.
    ///
    /// `Expression` measures both the idle wave and the sweep from here rather
    /// than from the middle of the art. Spider-Man's strokes leave the skull
    /// and Doom's bolts leave his fist; a front measured off the sprite's
    /// centre would cross either of them sideways — halfway down a chest, or
    /// halfway down a cloak.
    ///
    /// Doom's is his collar, measured off the sprite: the clasps sit in columns
    /// 63 to 78 on rows 28 to 33, and the sweep runs down from there along
    /// the strap to the buckle.
    public static func tellOrigin(_ id: MascotID) -> Point {
        switch id {
        case .spidey, .symbiote: return Point(50, 29)
        case .doom:    return Point(72, 35)
        case .cyclops: return Point(97, 18)
        // His belt, measured off the sprite: the band runs columns 46 to
        // 90 on rows 63 to 73, and a flare leaving its buckle crosses the
        // widest part of him rather than running down a leg.
        case .hulk:    return Point(68, 68)
        // Mjolnir's face, measured off the sprite: columns 11 to 37 on
        // rows 47 to 81. A flare leaving the hammer travels back up the
        // arm, which is the direction the character throws it.
        case .thor:    return Point(24, 64)
        // The arc reactor, measured off the sprite: columns 87 to 92 on rows
        // 22 to 26. His other tell is the pair of jets at the bottom of the
        // frame, and a front measured from down there would travel *up* the
        // figure from outside it. The reactor is where the character's power
        // comes from in the first place, which is the same argument that put
        // Spider-Man's at his skull rather than at his chest.
        case .ironman: return Point(89, 24)
        // The middle of the badge on his chest, measured off the sprite:
        // columns 60 to 71 on rows 36 to 46. His tell is one object in one
        // place, so unlike the three above there is nothing to choose — a
        // wave leaving the four crosses him the way a logo lighting up
        // would.
        case .reed:    return Point(65, 41)
        default:      return Point(48, 36)
        }
    }

    public static let spidey = Mascot(
        id: .spidey, name: "Spidey", tellName: "the spider sense round his head",
        blurb: "Red and blues. Hears it before you do.",
        sprite: Sprite([
            "..................................................M.............................................",
            "..................................................N.............................................",
            "..................................................a.............................................",
            "...................................M..............a...............M.............................",
            "....................................N.............a.............NN..............................",
            ".....................................a............aa...........a................................",
            ".....................................a............aa...........a................................",
            "......................................a..........aaa.........aa.................................",
            "......................................aa.........aaa.........a..................................",
            ".......................................aaaa......aaa........aa..................................",
            "..........................M.............aaa.......aa......aaa...................................",
            "...........................Na............aaa......aa......aaa..............NNM..................",
            ".............................aaa.........aaaaa...aaa.....aaa............aaa.....................",
            "..............................aaaaa........aaaa..aaaa...aaaa..........aaa.......................",
            ".................................aaa........aa...........aa.......aaaaa.........................",
            "...................................aaaa........................aaaaaa...........................",
            "....................................aaaaa....................aaaaaa.............................",
            "....................................aaaaa....................aaaaaa.............................",
            ".....................................aaa.....................aaaaa..............................",
            "......................................a.........BHHHHBB.......a.................................",
            "..............................................BHWXWXXWWBk.................aaaaaNM...............",
            "......................MNaaaa......aaaaa......kHXXWXXXHHkkk.....aaaaaaaaaaaaaa...................",
            "...........................aaaaaaaaaaaa.....kmkHWWWWHkkemk.....aaaaaaaaa........................",
            "...................................aaa.....kmeekHWXHkeewwmk.....aaa.............................",
            "...........................................kmeweBWXSewwwwek.....................................",
            "...........................................kmwwweWXewwwwwek.....................................",
            "...................................aaaa....kmewekXXkewwwwek....aaaaa............................",
            "................................aaaaaaa....kmeekXWXXkeewwmk....aaaaaaaaa........................",
            "................................aaaaaaa....kmeekXWXXkeewwmk....aaaaaaaaa........................",
            "............................aaaaaaa.........kmkBWWWWBkkmmkk...........aaaaaNNM..................",
            ".........................MNa.................kHXWXXWXWWkkk......................................",
            ".............................................DHWWXXWWWWXHS......................................",
            "..............................................DHWWWWXXXHSB......................................",
            "...............................................DWXXXHHHSHB......................................",
            "...............................................SDHHHSDDHWB......................................",
            "............................................SSSSHDSDBHHWXBSSS...................................",
            ".........................................BBBHHHSWHWWBWWXWHXHWBS.................................",
            "..................................SBBBSDSHHWWWHSWHWWHWWWWHXXXXBSBBHHHS..........................",
            "..............................SSBBWHHHHBSSSSBHHSHHHBWHHHHHBBBHXXXXXXXXBS........................",
            "..............................SSBBWHHHHBSSSSBHHSHHHBWHHHHHBBBHXXXXXXXXBS........................",
            "............................SBWWWHHWWWXXWXXXWWBBWBBBHWWXWXXXHXXXXXXXXXXXS.......................",
            "...........................SWWWWHWHHHHXWXXXXXWkHkWXXWXXXXWXWWBXXHHXXXXXWWS......................",
            "..........................SHHHHHWWBWXXWWWXXWHkkkkkXXWWWWWWWXXXBXXXBXXXWXXXS.....................",
            ".........................SWWHWHHWSHWXXWXXWWXWWkkHWWWWXXXXWXXXWHBBBHBXXWXXXWBB...................",
            ".........................BWHWWWWHVuHHXWXXWWWSkkkkXXWXXXXXWXXWHuuUUuuHXXWXXXBB...................",
            "........................SHWHWWHHuVUuuHWXXWWWWkHkWXWXXXXXWWWHuuUUUUVUUHXXWXXBB...................",
            "........................BWHWWHUUUVUUuuHXXWWHHWWWHHWXXXXWHuuuUUUUUUUuuuBXXWXHHS..................",
            ".......................SBWHHBuuuUVUUUVDSBHHXXWXXXWHHBBBSVUUUUUUUUUVuuuUBBBBHHWS.................",
            ".......................SHBBUUuuuUVUUUuBWXWWXXWXXXWXXXHHuuuuuuuUUUUVUuuuuHWXXXXWS................",
            "......................SHBBUuuuuuUVUUuuBWXWWXXWXXWXXXWHHuuuuuuuuUUUUVuuuuuuHWWXXB................",
            "......................SHBBUuuuuuUVUUuuBWXWWXXWXXWXXXWHHuuuuuuuuUUUUVuuuuuuHWWXXB................",
            ".....................SHBuUuuuuuuUVUUuuuHXHHHWWWHHHXWHuuuuuuuuuuUUUUVuuuuuuuuuHXH................",
            ".....................SBuuuuuuuuuUVUUuuuBHWWXWXXWXXHHuuuuuuuuUuuUUUUVUuuuuuuuuuHXB...............",
            ".....................UuuuuuuuuUUV.VVuuUHXWWXWXXWXXHuuuuuuuuuUuUUVVV.UuuuuuuuuuuHB...............",
            "...................VVuuuuuuuuUVV....UUBXWXXXWXXWXHuuuuuuuuuUUUUV.....UuuuuuuuuuUB...............",
            "..................VuuuuuuuuuUV.......UHWWWWWWWWWWHuuuuuuuUUVVV........UuuuuuuuuuU...............",
            ".................VuuuuuuuuuUV........UWXWXXWXXWXWuuuuuuUUV.............UuuuuuuuuuU..............",
            "................UUUUUUUuuUV.........UBXWXWWXXWXXHuuuUUU.................UuuuuuuuuuU.............",
            "...............UuuuuuUUUUV..........SHXWXWWXXWXWHHBBS....................UUUUUuuuuuU............",
            "..............UuuuuuuuuuuV.........BHWWWWWWWWWWXWXHWS.....................UuuuuuuuuuU...........",
            "..............UuuuuuuuuuuV.........SHXWXWXXXWXXXWXHBSUU....................UUuUuuHHHHB..........",
            "..............UuuuuuuuuuuV.........SHXWXWXXXWXXXWXHBSUU....................UUuUuuHHHHB..........",
            ".............SBBHHBBBSUuUV........UUSXWXWXXXWXXXWWHuuuuU...................UUuuUHWXXWXBB........",
            ".............SWWWWWWWSBBUV........UUuSWXWXXXWXXWHuuuuuuuU..................UUuBBXXXXWXHH........",
            ".............SWWWWWBBWWWBS........UUuuBXWXXXWWHuuuuuuuuuU..................UUBWBXXXXWXWW........",
            ".............SHHHHHHHWWWWS........UUuuuHWXXWHuuuuuuuuuuuuU.................SSWWBWXXWWWHH........",
            ".............SWWWWHWWHHWS........UUUuUuuHHHuuuuuuuuuuuuuuU...................SWWBHWXWXHH........",
            ".............SWWWHWWWWHS.........UuUuUuuuuuuuuuuuuuuuuuuuuU..................SHHHWXXWXHH........",
            "..............BWWHWWWSS.........UUuUuUuuuuuuuuuuuUuuuuuuuuuU..................SWWHXXWXHH........",
            "..............SHHHHBB...........UuuUuUUuuuuuuuuuuUuuuuuuuuuuU..................BWWHHWWHH........",
            "..............SWWHWSS...........UuuUuuUuuuuuuuUuuUuuuuuuuuuuu...................SHHXWXBB........",
            "..............SWWHB...........UUuuuUuuUUuuuuuUuuuUuuuuuuuuuuuU...................BHXWXBB........",
            "..............SWWHB...........UUuuuUuuUUuuuuuUuuuUuuuuuuuuuuuU...................BHXWXBB........",
            "..............SWWHS...........UUuuuUuuuUUuuuuUuuuuUuuuuuuuuuuu...................SHXXWBB........",
            "..............BWWHD..........UuuuuuuuuuUVVVUUUuuuuUuuuuuuuuuuuU...................BXXWBB........",
            "..............HWHBD..........UuuuuuuuuuUUUUkkVuuuuuuuuuuuuuuuuuU..................SWXHBB........",
            ".............SWWWWWSS.......UUuuuuuuuuuuUUUUUVuuuuuuuuuuuuuuuuuu...............SSSBWWH..........",
            ".............SWWWWWWWS......UuuuuuuuuuuuUUUUUVuuuuuuuuuuuuuuuuuuUU............SWXXXXXB..........",
            ".............BWWWWWWWWS....UUuuuuuuuuuuuuUUUUUkuuuuuuuuuuuuuuuuuuu...........SWXXXXXXB..........",
            ".............BWWWWHWWWB....UuuuuuuuuuuuuuUUUUUkUuuuuuuuuuuuuuuuuuuU........SSWWXXXXXXB..........",
            ".............HWWWHHHHWWS...UuuuuuuuuuUuuuUUUUUkVuuuuuuuuuuuuuuuuuuu.......SWWWSSWXXXXB..........",
            "............SHWWHDDDDHWB...UuuuuuuuuuUuuuUUUUUkVuuuuuuuuuuuuuuuuuuuU.....SHXXD..SWXXWB..........",
            "............SWWHD....DBWS.UUuuuuuuuuuUuuuUUUUV..Uuuuuuuuuuuuuuuuuuuu.....SWDD...DHXXHB..........",
            "............SWWHD....DBWS.UUuuuuuuuuuUuuuUUUUV..Uuuuuuuuuuuuuuuuuuuu.....SWDD...DHXXHB..........",
            "............SWHD......SHS.UUuuuuuuuuuUuuuUUUUV..VuuuuuuuuuuuuuuuuuuuU....SD......DWXXS..........",
            "............SWDD.......DS.UUuuuuuuuuuUuuuUUUUV..VUuuuuuuuuuuuuuuuuuuU.............DWXS..........",
            "............SWDD..........UUuuuuuuuuuUuuuUUUUV...Vuuuuuuuuuuuuuuuuuuu.............DSXS..........",
            "............SWDBD........UuUuuuuuuuuuUuuuUUUV.....UuuuuuuuuuuuuuuuuuuU...........DHDXS..........",
            "............SWDBD........UuUUuuuuuuuuuUuUUUUV.....VUuuuuuuuuuuuuuuuuuU..........DHDWWS..........",
            ".............DHDBD.......UuuUuuuuuuuuuUuUUUV.......VUuuuuuuuuuuuuuuuuU..........DDDHS...........",
            "..............DDDD.......UuuUuuuuuuuuuUuUUUV........UuuuuuuuuuuuuuuuuU...........DBSS...........",
            ".........................VUuuuuuuuuuuuUUUVV.........VUUuuuuuuuuuuuuuUV...........DD.............",
            "..........................UuuuuuuuuuuuUUUVV..........UUuuuuuuuuuuuuuU...........................",
            "..........................VUuuuuuuuuuuUUV............UUuuuuuuuuuuuuUV...........................",
            "..........................VUuuuuuuuuuuUUV............UUuuuuuuuuuuuuUV...........................",
            "...........................UUUuuuuuuuUUUV............VVuuuuuuuuuuuuU............................",
            "...........................VUUUUuuuuuUVU...............UuuuuuuuuuuuU............................",
            "............................UUUUUuuuUUVV...............VuuuuuuuuuuuUU...........................",
            "............................UuUUUUUUUVUV................VuuuuuuuuuuuU...........................",
            "............................UuuuUUUUVUV..................VuuuUuuuuuuU...........................",
            "............................VuuuuUUVUUV...................VUUUuuuuuuuU..........................",
            "............................VuuuuUUUUV.....................VUUuuuuuuuU..........................",
            "............................VUuuuUUUUV......................VUUuuuuuuU..........................",
            "............................VUUUUUUUUU.......................VUuuuuuuUuU........................",
            ".............................UUUUUuuUUV.......................VUuuuuuUuU........................",
            ".............................UUUUUuuUUV.......................VUuuuuuUuU........................",
            "............................VUUUUuuuUUU.......................VUUUuuuuuuU.......................",
            "............................UUUUUuuuuUUV.......................UuuUuuuuuuU......................",
            "...........................VUUUUUuuuuuUU.......................UUUuuuuuuuuU.....................",
            "...........................UUUUUUuuuuuUUV......................VUUuuuuuuuuuUU...................",
            "..........................VUUUUUUuuuuUUUV......................VUUUuuuuuuuuuuU..................",
            "..........................VUUUUUUuuuUUUUV......................VuuUuuuuuuuuuuuU.................",
            "..........................DUUUUUUUUUUUUUU......................VuuUuuuuuuuuuuuU.................",
            "..........................DBBUUUUUUUUUUUD......................VuuuuuuuuuuuuuuHB................",
            "..........................DHHBBBDBBBBBBSD......................VUUuuuuuuuuuHHHWB................",
            "..........................DHHHHHDHHBHHSD........................UUuuuuuuuHHWWWWB................",
            "..........................DHHHHHDHHBHHSD........................UUuuuuuuuHHWWWWB................",
            "..........................DBHHHHDHHBHSD.........................DDBHHHHHHWWWWWWS................",
            "..........................DSBHHHSHBHDD............................DHWWWWHWWWWWHS................",
            "...........................SBBBBSBBD...............................DHWWWWHWWWHHS................",
            "...........................DBHSSHHD.................................DSBHHHHHHWB.................",
            "...........................SBSHHBD...................................SWWWHWWWHS.................",
            "..........................DBBSBBD.....................................SWWWHWWB..................",
            "..........................DSSBSS.......................................SHHHHHB..................",
            "..........................SBSBDD........................................SWHWWS..................",
            ".........................DBSSS..........................................DWWHHS..................",
            ".........................SBSBD...........................................BWHHB..................",
            ".........................SBSBD...........................................BWHHB..................",
            "........................DSBSBD...........................................SHHHH..................",
            ".......................DBBSSSD...........................................DWHHWB.................",
            "......................DBHBBSBS...........................................DWHHWH.................",
            ".....................DHHHSHSHBDD.........................................DBHHHWB................",
            "..................DSSBBHHDHDHHBBD........................................SWWWHWH................",
            ".................DBHHHHBBDHDHBBBS.......................................DWBWWHXWB...............",
            "..............DDSHHHHHHHHSDSBHHHBD......................................DHSWWXWXH...............",
            "..........DDSSBHHHHHHHHHBBSBHHHHHD......................................DSHWWXWXWB..............",
            "........DDBHHHHHHHHHHBBBSSSBBHHHHD.......................................DHBBHHWXWB.............",
            "........DDDDSSSSSSDDDkkkkDDSSSSSD........................................DSWWXXWXXH.............",
            "........DDDDSSSSSSDDDkkkkDDSSSSSD........................................DSWWXXWXXH.............",
            "..........................................................................DWWXXXWXXB............",
            "..........................................................................DWWXXXWXXWB...........",
            "..........................................................................DHHWXXWXXWS...........",
            "...........................................................................DDDWXHXWS............",
            "..............................................................................DDDDS.............",
        ]),
        // No eye boxes: the lenses are drawn. See the note above.
        eyes: [], eyeSize: 2, eyeInk: .light,
        sweep: .radiate,
        // Red takes the ramp: six red tones against the ramp's six rungs,
        // which is exact on both sides. The blue is where the loss is — five
        // tones onto the palette's three distinct cool slots. See
        // `SPIDEY_RED_SLOTS`.
        ramp: ChassisRamp(deep: RGB(0.459, 0.000, 0.000),
                          shade: RGB(0.655, 0.000, 0.000),
                          mid: RGB(0.792, 0.000, 0.000),
                          base: RGB(0.933, 0.165, 0.000),
                          light: RGB(0.933, 0.333, 0.000),
                          spec: RGB(0.933, 0.459, 0.000)),
        // Head and the whole sense, which sits in rows 0 to 30 above a skull
        // that starts on row 19. 60 takes both and the shoulders under them.
        headRows: 60,
        // Startled burns hotter rather than going white. See `Mascot.flare`.
        flare: .accent, cohort: .marvel, bobScale: 1,
        mirrored: false,
        // Bracketed to what is drawn in those 60 rows: the outermost sense
        // strokes reach columns 14 and 84, wider than the shoulders do.
        headBox: Mascot.HeadBox(x: 14, width: 71))

    public static let symbiote = Mascot(
        id: .symbiote, name: "Symbiote", tellName: "the spider sense round his head",
        blurb: "The black suit. Same sense, worse mood.",
        sprite: Sprite([
            "..................................................M.............................................",
            "..................................................N.............................................",
            "..................................................a.............................................",
            "...................................M..............a...............M.............................",
            "....................................N.............a.............NN..............................",
            ".....................................a............aa...........a................................",
            ".....................................a............aa...........a................................",
            "......................................a..........aaa.........aa.................................",
            "......................................aa.........aaa.........a..................................",
            ".......................................aaaa......aaa........aa..................................",
            "..........................M.............aaa.......aa......aaa...................................",
            "...........................Na............aaa......aa......aaa..............NNM..................",
            ".............................aaa.........aaaaa...aaa.....aaa............aaa.....................",
            "..............................aaaaa........aaaa..aaaa...aaaa..........aaa.......................",
            ".................................aaa........aa...........aa.......aaaaa.........................",
            "...................................aaaa........................aaaaaa...........................",
            "....................................aaaaa....................aaaaaa.............................",
            "....................................aaaaa....................aaaaaa.............................",
            ".....................................aaa.....................aaaaa..............................",
            "......................................a.........DSSSSDD.......a.................................",
            "..............................................DSBHHHHBBDW.................aaaaaNM...............",
            "......................MNaaaa......aaaaa......WSHHHHHHHHWWW.....aaaaaaaaaaaaaa...................",
            "...........................aaaaaaaaaaaa.....WXWHBHHBHWWeXW.....aaaaaaaaa........................",
            "...................................aaa.....WXeeWSHHSWeewwXW.....aaa.............................",
            "...........................................WXeweWBBWewwwweW.....................................",
            "...........................................WXwwweSSewwwwweW.....................................",
            "...................................aaaa....WXeweWBBWewwwweW....aaaaa............................",
            "................................aaaaaaa....WXeeWHHHHWeewwXW....aaaaaaaaa........................",
            "................................aaaaaaa....WXeeWHHHHWeewwXW....aaaaaaaaa........................",
            "............................aaaaaaa.........WXWHHHHHHWWXXWk...........aaaaaNNM..................",
            ".........................MNa.................WBHHHHHHHHWWk......................................",
            ".............................................kSBHHHHHHHBSk......................................",
            "..............................................kSHHHHHBBSkD......................................",
            "...............................................kBHHBSSSkSD......................................",
            "...............................................kkSSSkkkSBD......................................",
            "............................................kkkkSkkkDSSBHDkkk...................................",
            ".........................................DDDSSSkBSBBDBBHBSBBBDk.................................",
            "..................................kDDDkkkSSBBBSkBSBBSBBBBSHHHBDkDDSSSk..........................",
            "..............................kkDDSBBBSDkkkkDSSkBSBSBSSSSSDDDSBSBBBHHBDk........................",
            "..............................kkDDSBBBSDkkkkDSSkBSBSBSSSSSDDDSBSBBBHHBDk........................",
            "............................kDSSBBBBBBHHHHHHBDkDDDDDSBBHHHHHSBBSBBHHHHHBk.......................",
            "...........................kSBBBBBBSBHHHHHHHHSDSBHHHHHHHHHHHBDBBSSBHHHHHBk......................",
            "..........................kSBBBBBBDBwwwHHHHHwBSBwHHHHHHwwwHHHHDBBBSBHHHHHBk.....................",
            ".........................kSBBBBBBkSwHHwHHHHHwwXwwHHHHwwHHHwHHHSDBBBSBHHHHHBBB...................",
            ".........................DBBBBBBSkeHwwHwHHHHHeXeHHHHwHHwwwHwHHHBDDBBSBHHHHHDD...................",
            "........................kSBBBBSSBkWBwHwHwHHHBXWXBHHwHwwHHHwHwBDDDDkDSSBHHHHDD...................",
            "........................DBBBBSDDDkSWBwHwHeeSSeeeSSeHwHHwwwHeDWSSSSDBHBDBHHBSSk..................",
            ".......................kDBBSDBBBSkXSWDWDWSSewwwwweSXDWWDDWDWSXSSSSkBHHSDDDDBBBk.................",
            ".......................kSDDSSBBBSkDXSeBeHwwHwwwwwHwHwHHwwHwBeBXSSSkSHHHBSBBHHHBk................",
            "......................kSDDSBBBBBSkWSeBeBwHHwwwwwwwHwHwwwwHwBeBeSSSSkHHHHBHHBBHHD................",
            "......................kSDDSBBBBBSkWSeBeBwHHwwwwwwwHwHwwwwHwBeBeSSSSkHHHHBHHBBHHD................",
            ".....................kSDSBBBBBBBDkDXBBBeHXXXeeeXXSwHwHHHHwHeBeBXSSSkBHHHHBHHHBHS................",
            ".....................kDSBBBBBBBBDkWDBBBDXBBwewwewwSXBHHHHHeBXBeSXXDkSHHHHHBHHHSBD...............",
            ".....................DSBBBBBBBSSk.kkBBSSHeewewwewHeHBBBHHBeBXBXSttk.DBHHHHHBBHHSD...............",
            "...................kkSBBBBBBBSkk....DSDHewwwewweweHHHBBBBBBXSXDt.....DBHHHHBBHHSD...............",
            "..................kSSBBBBBBBSk.......DSeXeeXXeXXBHHHBBBBBSDktk........DBHHHHHBHBS...............",
            ".................kSBBBBBBBBDk........DBwewwewweHHHHBBBBSDk.............DBHHHHBHHBD..............",
            "................DSSSSDSBBSk.........DSHeweewweHHHHHBSDD.................DBHHHBHBBBD.............",
            "...............DSBBBBSDDDk..........kSweweewweHBHHBSk....................DSSSSBHHHBD............",
            "..............DSBBBBBBSBSk.........DSBXeXXXeXSBHHBHHS.....................DBBBSHHHHBS...........",
            "..............DBBBBBBBSBBk.........kSHewewwweHHHBHHHHSS....................DDBSHHHHHBD..........",
            "..............DBBBBBBBSBBk.........kSHewewwweHHHBHHHHSS....................DDBSHHHHHBD..........",
            ".............kSBBBBBBSBBBk........DSBHewewwweHHHBHHHHBBS...................DDBBSHHHHHBDD........",
            ".............kBBBBBBBSBBBk........DSBHewewwweHHBHHHHHHHBS..................DDBBBSHHHHHSS........",
            ".............kBBBBBSSBBBBk........DDBBXHBHHHeHHBHHHHHHHHS..................DDBBBSHHHHHBB........",
            ".............kBBBBBSSBBBSk........DDBBXHBHHBwHHHHHHHHHHHBS.................kkBBBBSHHHHSS........",
            ".............kBBBBBBBBBSk........DSDBSBeHHHwHHHHHHHHHHHHBS...................kBBBSHHHHSS........",
            ".............kSBBBBBBBSk.........DBDBSBeHHHwHHHHHHHHHHHHHHS..................kBBBBHHHHSS........",
            "..............DBBBBSSkk.........DSBSBSBBHHHHHHHBBSHHHHHHHHHS..................kBBBHHHHSS........",
            "..............kBBBBDD...........DBBSBSSBHHHHHHBBBSHHHHHHHHHHS..................DBBBHHHSS........",
            "..............kBBBSkk...........SBBSBBSBBHHHHHSBHSHHHHHHHHHHB...................kBBHHHDD........",
            "..............kBBBD...........DDBBBSBBDSBBBHHSBBHSHHHHHHHHHHHS...................DBHHHDD........",
            "..............kBBBD...........DDBBBSBBDSBBBHHSBBHSHHHHHHHHHHHS...................DBHHHDD........",
            "..............kBBBk...........SSBBBSBBBDSBBBBDBBHHSHHHHHHHHHHB...................kSHHBDD........",
            "..............DBBSk..........DBBBBBBBBBSkkkSSDBBHHSHHHHHHHHHHBD...................DHHBDD........",
            "..............SBSDk..........DBBBBBBBBBSSDDkkkBBHHBHHHHHHHHHHHBS..................kHHSDD........",
            ".............kBBBBBkk.......DSBBBBBBBBBBSSSDDkBHHHHHHHHHHHHHHHBB...............kkkBHHS..........",
            ".............kBBBBBBBk......DBBBBBBBBBBBSSSSDkBHHHHHHHHHHHHHHHBHSS............kBHHHHHD..........",
            ".............WBBBBBBBBk....DSBBBBBBBBBBBBSSSDDkHHHHHHHHHHHHHHHHBBB...........kBHHHHHHW..........",
            ".............WBBBBSBBBD....DBBBBBBBBBBBBBSSSSDkDHHHHHHHHHHHHHHHBHHS........kkBBHHHHHHW..........",
            ".............XBBBSSSSBBk...DBBBBBBBBBSBBBSSSSDkkHHHHHHHHHHHHHHHBHHB.......kBBBkkBHHHHW..........",
            "............kSBBSkkkkSBD...DBBBBBBBBBSBBBSSSSDkkBBHHHHHHHHHHHHHHHHHS.....kSHHk..kBHHBD..........",
            "............kBBSk....kDBk.DSBBBBBBBBBSBBBSSSSk..DBHHBHHHHHHHHHHBHHHB.....kBkk...kSHHSD..........",
            "............kBBSk....kDBk.DSBBBBBBBBBSBBBSSSSk..DBHHBHHHHHHHHHHBHHHB.....kBkk...kSHHSD..........",
            "............kBSk......kSk.DSBBBBBBBBBSBBBSSSSk..kBBHBHHHHHHHHHHBHHHHS....kk......kBHHk..........",
            "............kBkk.......kk.DSBBBBBBBBBSBBBSSSDk..kSBHBHHHHHHHHHHBHHHHS.............kBHk..........",
            "............kBkk..........DSBBBBBBBBBSBBBSSSDk...kBBBHHHHHHHHHBBHHHHB.............kkHk..........",
            "............kBkDk........DBSBBBBBBBBBSBBBSSSk.....DBBHHHHHHHHHBBHHHHHS...........kSkHk..........",
            "............kBkDk........DBSSBBBBBBBBBSBSSSDk.....kSBHHHHHHHBBBBHHHHHS..........kSkBBk..........",
            ".............kSkDk.......DBBSBBBBBBBBBSBSSSk.......kSBBHHHHHHBBHHHHHBS..........kkkSk...........",
            "..............kkkk.......DBBSBBBBBBBBBDBSDDk........DBBHHHHHHBBHHHHHBD...........kDkk...........",
            ".........................kSBBBBBBBBBBBDSSkk.........kSSHHHHHHHBHHHHHSk...........kk.............",
            "..........................DBBBBBBBBBBBDSDkk..........DDBHHHHHHBBHHHBD...........................",
            "..........................kSBBBBBBBBBBDSk............DDHHHHHHHHBHHBSk...........................",
            "..........................kSBBBBBBBBBBDSk............DDHHHHHHHHBHHBSk...........................",
            "...........................DSSBBBBBBBSDSk............kkBHHHHHHBBBBBD............................",
            "...........................kSSSSBBBBBSkD...............DBHHHHBBHBBBD............................",
            "............................DSSSSBBBSSkk...............kBBHHBBBHHHBSD...........................",
            "............................DBDDSSSSSkDk................kBBBBBHHHHHBD...........................",
            "............................DBBBDSSSkDk..................kBBBSHHHHHBS...........................",
            "............................kBBBBDDkSDk...................kSSSHHHHHBBD..........................",
            "............................kBBBBDDSSk.....................kDSBHHHHHBS..........................",
            "............................kSBBBDSSSk......................kDSHHHHHBS..........................",
            "............................kSSSSDSSDD.......................kDBHHHBBSBD........................",
            ".............................DSSSSBBDSk.......................kDBBBBBSBD........................",
            ".............................DSSSSBBDSk.......................kDBBBBBSBD........................",
            "............................kDSSSBBBSSD.......................kSDDBBBBBSD.......................",
            "............................DSSSDBBBBSSk.......................DSSSBBHBSBS......................",
            "...........................kSSSSDBBBBBSD.......................DSSBHHHBSHHS.....................",
            "...........................DSSSSDBBBBBSSk......................kDDBHHHBSBHHtt...................",
            "..........................kSSSSSDBBBBBSSk......................kBBSBHHHBSHHBBB..................",
            "..........................kSSSSSDBBBBBSSk......................kBBSBHHHBSBHHHBD.................",
            "..........................kSSSSSDBBBBBSSD......................kBBBSBHHHBSHHHHD.................",
            "..........................kSSSSSDBBBBSSSk......................kBBBSBBHHBSBHHHBB................",
            "..........................kSSSSSDBBBBSSDk......................kSSBBSBHHBBSHHHBD................",
            "..........................kSSSSSDBBBSSDk........................DDBBSBBHBBSHHHBD................",
            "..........................kSSSSSDBBBSSDk........................DDBBSBBHBBSHHHBD................",
            "..........................kSSSSSDBBSSDk.........................kkDBBSBBBBSBBHBk................",
            "..........................kDSSSSDBSDkk............................kSBSBBBBBSSHBk................",
            "...........................kSSSSDSDk...............................kSBSBBBBSSBBk................",
            "...........................kSSSSDDk.................................kSBSBBBSSBD.................",
            "...........................kSSSSDk...................................kSDBBBBBSk.................",
            "..........................kDSSDDk.....................................kSDBBBBD..................",
            "..........................kSSSkk.......................................kDBBBBB..................",
            "..........................kSSDkk........................................kBBBBk..................",
            ".........................kDSSk..........................................kSBBBk..................",
            ".........................kSSSk...........................................DBBBB..................",
            ".........................kSSSk...........................................DBBBB..................",
            "........................kDSSSk...........................................kBBBB..................",
            ".......................kDSSSSk...........................................kBBBBD.................",
            "......................kDSSSSSk...........................................kBBBBB.................",
            ".....................kDSSDSDSDkk.........................................kBBBBBB................",
            "..................kkkDSSSDSDSSDDk........................................kBBBBBB................",
            ".................kDSSSSSSkSkSSSSk.......................................ktDBBBHBD...............",
            "..............kkkDSSSSSSSDkDSSSSDk......................................kSkBBHHHS...............",
            "..........kkkkDSSSSSSSSSSSSSSSSSSk......................................kkSBBHHHBD..............",
            "........kkDSSSSSSSSSSSSSDDDSSSSSSk.......................................kSDDSBBBSD.............",
            "........kkkkkkkkkkkkkkkkkkkkkkkkk........................................kkBBHHHHHS.............",
            "........kkkkkkkkkkkkkkkkkkkkkkkkk........................................kkBBHHHHHS.............",
            "..........................................................................kBBHHHHHHD............",
            "..........................................................................kBBHHHHHHBD...........",
            "..........................................................................kSSBHHHHHBk...........",
            "...........................................................................kkkBHHHBk............",
            "..............................................................................kkkkk.............",
        ]),
        // No eye boxes: the lenses are drawn. See the note above.
        eyes: [], eyeSize: 2, eyeInk: .light,
        sweep: .radiate,
        // One hue top to bottom, so his four near-blacks and the two greys
        // above them are six rungs with nothing to collapse. His spider
        // stays white: a white spider that turns green is not his spider.
        // See `SPIDEY_BLACK_SLOTS`.
        ramp: ChassisRamp(deep: RGB(0.059, 0.000, 0.102),
                          shade: RGB(0.094, 0.000, 0.200),
                          mid: RGB(0.090, 0.110, 0.220),
                          base: RGB(0.129, 0.157, 0.337),
                          light: RGB(0.290, 0.298, 0.357),
                          spec: RGB(0.514, 0.525, 0.635)),
        // Head and the whole sense, which sits in rows 0 to 30 above a skull
        // that starts on row 19. 60 takes both and the shoulders under them.
        headRows: 60,
        // Startled burns hotter rather than going white. See `Mascot.flare`.
        flare: .accent, cohort: .marvel, bobScale: 1,
        mirrored: false,
        // Bracketed to what is drawn in those 60 rows: the outermost sense
        // strokes reach columns 14 and 84, wider than the shoulders do.
        headBox: Mascot.HeadBox(x: 14, width: 71))

    public static let doom = Mascot(
        id: .doom, name: "Doom", tellName: "the gold at his belt and collar",
        blurb: "Latveria's finest. Arms folded, waiting.",
        sprite: Sprite([
            "................................................................................................",
            "................................................................................................",
            "................................................................DDDDDDDDDDDDD...................",
            ".............................................................DDDDDDDDDDDDDDDDDD.................",
            ".............................................................DDBBHHHHHHHHHHHDD..................",
            ".............................................................DDBSHHHHHHHHDDDDD..................",
            "............................................................DDDDHHHHHHBSDDDDSD..................",
            "............................................................DDHHHHHHHHHDDDvPSDD.................",
            "...........................................................DBHHBHHHHHHDcPmeeDBD.................",
            "..........................................................DBHHBHHHHHDDmmccemDBD.................",
            ".........................................................DBHHBHHBHHDDPccmccmDDBD................",
            "........................................................DDBBSBHHBHHDcDcDmPyDDDBD................",
            "........................................................DDBBSBHSHHHDccccmPPDDDBD................",
            "........................................................DDBSDBHSHHDDccccmPPmDDBD................",
            "........................................................DDBSDBHSHDDDmmPcDcPPDDBD................",
            "........................................................DDDSDSHDHDDmDPccmDmmDDBD................",
            ".....................................................DDDDDDDSDBDSDDmDccccmmDDDSD................",
            "....................................................DSSBBHHHDDSDSBBDmcDPDmmDDDD.................",
            "..................................................DDDDDDDDSBHBDSDSSDDcmccPPDDDDD................",
            ".................................................DSBBBBBBBDDDSBDSDDSDDmPPPPDDSSSD...............",
            "................................................DDDDDDDBBHBBSSDBSSDSDDDDDDDDDSSSBD..............",
            "...............................................SDDDDDDSSHHBBSDDDDSSSDSSSDDDDBBBBSD..............",
            "..............................................DDSSHBHHHSSHBBHHBBDSDSSSDDDDDDBBBDSDD.............",
            "..............................................DDSSSBHHHHHHHHHHHBBDSDSSDDDDDDDDDDDDDD............",
            "..............................................DSBBHHHHHHHHHHHBBBBaacNDSDDDDSaacBBBBBBD..........",
            ".............................................DDBBHHHBSDDDDDDDDSSaaaccaNaaaaNaaccDDDDDD..........",
            "............................................DDSHHHHSDDPpccymDDDDaaaaccDDDDDDaaccNBSSSDD.........",
            "............................................DDBHHHBDDmPvDDDDDDDDNaaaccNBSSDDNaccaBDDDDDD........",
            "............................................DDBHHHSDmmDtcccPPmDDDaaaaaNaaaaNDaaaaDmmPcPD........",
            "............................................DDBHHBSDPmmyyDDDDDDDDDaaaNMaaSSSDDNaNDmmPccm........",
            "............................................DDHHBDDDmDvyvDDDDDDmDDDNDDDDHSSBSDNMNDDmPccmDD......",
            "...........................................DDSHHDDDDmDDDDmcccPPPmDDDDDDDDSDBDDDDDDDDmPcPDD......",
            "...........................................DDHHSDDDDDDDDDDccccPPmDDDcccPDDDDDDDDDDDDDmDDDDD.....",
            "...........................................DSHSDDDDDDDmDDDDPccPDDmmmDmcccPPccccccDDDDDDccccD....",
            "..........................................DDHHDDDDDDDDPDDDDDPPDmcccPmDDcccccccPPmDDDDDPPPccccD..",
            "..........................................DSHSDDDDDDDDmmmDDDDmDmPccccmDDccPPPmDDDDDDDDmPcccccPD.",
            ".........................................DDHSDDDDDDDDDDPmmmDDDDDmPPPmDDDPccPDDDmDDDDDmPcccPPPcD.",
            ".........................................DHHDDDDDDDDDDDDPPymmDmPvDDDDDDDDPPDDmPvDDDDcccccPDDPtD.",
            "........................................DHHDDDDDDDDDDDDDDPmPmDmmPDDDmmDDDDDDmPPDDDcccccPPPDDDDD.",
            "........................................BHDDDDDDDDDDDDSSDDDPDDmmmccDmmDDDDDmmDDDDccccccPPDDDDDD.",
            "......................................DBHDDDDDDDDDDDDDSSSSDDDDmmmPcDmmDDDmmmDDDDDDPPPDDDDDmmDDD.",
            "......................................HBBDDDDDDDDDDDDDSSSSSSSDmPPPPDmPDDmPPPDDDDDDDDDDDDmmmmmm..",
            "....................................DHSDDDDDDDDDDDDDDDSSSSSSSSDmmmPmPDDDPPPmDDmmmmPPPPPmmmPmmD..",
            "...................................DBSDDDDDDDDDDDDDDDDDSSSSSSSSDDDDDDDDmPmmDSSSDDDDDmmmPPPmmm...",
            ".................................DDHSDDDDDDDDDDDDDDDDDDSSSSSSSSSSSSSSDmmDDDDSSSSSDDDDDDDmmmDD...",
            "................................DBBDDDDDDDDDDDDDDDDDDDDSSSSBBSSSSSSSSSDDDSSSSSSSSSDD...DDDD.....",
            "..............................DDBSDDDDDDDDDSSDDDDDDDDDDDSSSBBBSSSSBBSSSDDDDDDDDSSSDD............",
            ".............................SBSDDDDDDDDDDSSSSDDDDDDDDDDDSSSBBSSSBBBBBBDaaaaaMDSSDDD............",
            ".......................DD.DSSDDDDDDDDDDDDDSSSSDDDDDDDDDDDDDDMMNNNMMDNBNDDDDDaaDMMDDD............",
            "......................DDDDDDSDDDDDDDDDDDDSSSSSDDDDDDDDDDDDDDMMNNNMMMNNNMDMDDaaDMMDDD............",
            "................DDDDDDDDDDDDDDDDDDDDDDDDDSSSSSDDDDDDDDDDDDDDMMNNNDDNNNNNNNNNaaDMMDDDD...........",
            ".........DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDSSSSSSSDDDDDDDDNNNNNNNDNNNNMNNNNNNNNNDMDMMDDDD...........",
            "......DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDSSSSSSSSDDDDDDNNNNNNNDDDNNNMMDNNNDDDDDDaDMMDDDD...........",
            "....DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDSSSSSSSSSDDDDDDNNNNNNNDDDDDDDDDDDDDaaaaaaDDDDDDDD..........",
            "...DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDSSSSSSSSSSDDDDDDNNNNNNMDNDSSSSBSSSBDDDDDDDSSBDDDDD..........",
            "..DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDSSSSSSSSSSSDDDDDDNNNNNMMMDSBBSBBSSSBBBBBBBSSSBDDDDD..........",
            ".DDDDDDDDDDDDDDDDDDDDDDDDDDDDDSDDDDSSSSSSSSSSSDDDDDDMMDDDMMMDSBBSBBBSSSBBBBBHSSSBSDDDD..........",
            ".DDDDDDDDDDDDDDDDDDDDDDDDDDDDSSSDDDSSSSSSSSSSDDDDDDDDDDDDNNMDSBHBBBBHSSSBHHHHBSBHSDDDDD.........",
            "..DDDDDDDDDDDDDDDDDDDDDDDDDDSSSSDDSSSSSSSSSSSDDDDDDDDDNNNNNMDSBHBSSBHHSSBHHHHBBHHSDDDDD.........",
            "......DDDDDDDDDDDDDDDDDDDDSSSSSSDSSSSSSSSSSSSDDDDDDDDDNNNNNMDSBHHHSBHHHSBBBHHHHHHSDDDDD.........",
            "........DDDDDDDDDDDDDDDDSSSSSSDDSSSSSSSSSSSSSDDDDDDDDDNNNNMMDBBBHHBSBHHBSSSBHHHHHBDDDDDD........",
            ".........DDDDDDDDDDDDDSSSSSSSSDDSSSSSSSSSSSSSDDDDDDDDDNNNNMMDBBBHHHSSSHHHBBSBHHHHHDDDDDD........",
            "...........DDDDDDDSSSSSSSSSSSDSSSSSSSSSSSSSSSDDDDDDDDDNNNNMDSHBBBHHHBSBHHHHHHHHHHHDDDDDD........",
            "...........DDDDDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDDDDDDDDDNNNNMDBHHBBHHHHHSBHHHHHHHHHHBDDDDD........",
            "...........DDDDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDDDDDDDDDNNNNMDBHHHBBHHHHHBBHHHHHHHHHBBDDDDD.......",
            "............DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDDDDDDDDDDNNNMDSBHHHBBBHHHHHSBBHHHHHHHBBDDDDD.......",
            "...........DDDSSSSSSSSSSSSSDSSSSSSSSSSSSSSSSDDDDDSSDDDMNNMDBHHHHHBBBHHHHHBBBHHHHHHHHDDDDD.......",
            "............DDSSSSSSSSSSSSSDSSSSSSSSSSSSSSSSDDDDSSSDDDMNMDSBHHHHHHBBHHHHHHBBBHHHHHHHDDDDD.......",
            ".............DSSSSSSSSSSSSDDSSSSSSSSSSSSSSSSDDDSSSSSDDDDDDSBHHHHHHHBHHHHHHHHBBHHHHHHDDDDDD......",
            ".............DSSSSSSSSSSSDDSSSSSSSSSSSSSSSSSDDDSSSSSDDSBBBBHHHHHHHHHHHHHHHHHHHHHHHHHDDDDDD......",
            ".............DSSSSSSSSSDDDDSSSSSSSSSSSSSSSSSDDSSSSSSDDSBBBBHHHHHHHHHHHHHHHHHHHHHHHHHDDDDDD......",
            ".............DSSSSSSSSDDDDSSSSSSSSSSSSSSSSSSDDSSSSSSDDSBBBBHHHHHHHHHHHHHHHHHHHHHHHHHDDDDDDD.....",
            ".............DSSSSSDDDDDDDSSSSSSSSSSSSSSSSSDDDSSSSSSDDSBBBBBHHHHHHHHHHHHHHHHHHHHHHHHDDDDDDD.....",
            ".............DDSSDDDDDDDDSSSSSSSSSSSSSSSSSSDDSSSSSSSDDSSSSSBHHHHHHHHHHHHHHHHHHHHBBBDDDDDDDD.....",
            ".............DDDDDDDDDDDSSSSSSSSSSSSSSSSSSSDDSSSSSSSDDDDDSSBBBBHHHHHHHHHHHHHBBBBDDDDDDDDDDDD....",
            ".............DDDDDDDDDDDSSSSSSSSSSSSSSSSSSSDDSSSSSSSDDDDDDSBBBBBHHHHHHHHHHHBBBBBDDDDDDDDDDDDD...",
            "..............DDDDDDDDDDSSSSSSSSSSSSSSSSSSSDSSSSSSSSDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD...",
            "..............DDDDDDDDDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDDmmmDDDDDDDDDDDDDDDDDDmccPDDDDDDDDDDDDD...",
            "...............DDDDDDDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDDmDDDDDmcccPPmmDDDDDmmPccPmDDDDDDDDDDDDD..",
            "................DDDDDDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDDPDDDDmPcccPPmmDDDDDmmcccPmDDDDDDDDDDDDD..",
            "....................DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDDPDDDDmccccPPmmDDDDDmmcccPmDDDDDDDDDDDDD..",
            "....................DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDmPDDDmPccccPPmPDDDDDmmcccPmDDDDDDDDDDDDD..",
            "...................DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDPmDDDmPcccPPmPmDDDDDmmcccPmDDDDDDDDDDDDD..",
            "...................DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDPDDDDmccccPmmPDDDmDDmmcccPmDDDDD.D.DDDDD..",
            "...................DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDPDDDmmccccPmmPDDDmDDDmcccPmDDDDD....DDDD..",
            "....................DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDPDDDmPccccPmmPDmDmDDDPccPmDDDDD.....DDDD..",
            ".....................DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDPDDDmPccccPmmPDPmmDDvPccPmDDDDD......DDD..",
            ".....................DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDPDDDmccccPmPPmDmPmDmmcccPmDDDDDD.....DDD..",
            ".....................DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDmDDDmccccPmPPDDDPmDmmcccPmDDDDDD.....DDD..",
            "......................DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDDDDDmcccPmymmDDDPmDmmPcPmDDDDDDD.....DD...",
            ".......................DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSDDDDDDDDDmmPPDDDDDDDDDDDDDDDDDDDD.....DD...",
            ".......................DDSSSSSSSSSSSSSSSSSSSSSSSSSSSSDPDDPPPPmDDDDDDDDmDmPPPPmmDDDDDDD..........",
            "........................DSSSSSSSSSSSSSSSSSSSSSSSSSSSSDPDDccePPPDDDDDDDDtvmPcccPDDDDDD...........",
            "........................DSSSSSSSSSSSSSSSSSSSSSSSSSSSSDPDDcccPPPDDDDDDDDmmmmcccPvDDDDD...........",
            ".........................DSSSSSSSSSSSSSSSSSSSSSSSSSSDmPDDPcccccDDDDDDDDtmDDmPccmDDDD............",
            "..........................DSSSSSSSSSSSSSSSSSSSSSSSSSDmmtDDDDDmPDDDDDDDDDPDDDPPmDDDD.............",
            "..........................DDDSSSSSSSSSSSSSSSSSSSSSSSDmDmmmmDDDDDDDDDDDDDPDDDDDDDD...............",
            "............................DDDDDSSSSSSSSSSSSSSSSSSSDmDmmmmmmmDD....DDDDmDDmymDDD...............",
            "..............................DDDDDDDDSSSSSSSSSSSSSDDmDPPPPmmmDD....DDDDDDmmmPmD................",
            ".......................................DDDDSSSSSSSSDDDDDDDmPPPD.....DDDDDmmmmmDD................",
            "...........................................DDSSSSSDmmDmmDDDDDDD....DDDDDDPPmmDD.................",
            "...........................................DDSSSSSDmmDmmmDDDDD.....DDDDDDDPPmD..................",
            "..............................................DDSDDmDDDmPPPDmD.....DDmDDDDDDDD..................",
            "...............................................DDDmmDDmPPPPDmD....DDmmmDDDDmmD..................",
            "................................................DDPDDDmPccPDmD...DDmPPmDDDDPmD..................",
            "................................................DDPDDmPcccPDmD..DmmPPPmDDmmcmD..................",
            "...............................................DPPmDDmPcccPDmD..DmmPPPmDDPPcmD..................",
            "...............................................DPPDDDmccPPmDmD..DDPPPPDDDPPcmD..................",
            "...............................................DPPDDDPccPPDmD..DmPPPPmDDDPPcmD..................",
            "...............................................DPPDDmPccPPDmD..DmPPPmDDDDPPcmD..................",
            "...............................................DPPDDmPcccmDmD..DmPPmDDDDmPccDD..................",
            "...............................................DDPDDmPccmmDmD..DmPPDDDDDmcccD...................",
            "...............................................DmmDDmccPDDmDD..DDPPDDDDDPccPD...................",
            "...............................................DmmDDPccPDDmD....DPPDDDDDPcPPD...................",
            "...............................................DmmDDPccmmDDD....DDPmDDDDPccPD...................",
            "...............................................DmmDDPccDmmD.....DmmPDDDDPccmD...................",
            "...............................................DmmmDPccDDDD......DDPmDDDPccD....................",
            "...............................................DmmmDPccDDD........DyPDDDPccD....................",
            ".................................................tmDcceDDD........DDPmDDPccD....................",
            "................................................DDmDccPDDD........DDPmDDPccD....................",
            "................................................DDmDccPDDD.........DPmDDPccD....................",
            "................................................DDmDccPDD..........DPmDDPccD....................",
            "................................................DDmDccPD...........DPmmDPccD....................",
            "................................................DDmDccPD...........DPmmDPccD....................",
            "................................................DDmDPcPD...........DPmmDPccP....................",
            "................................................DDmDmcPD...........DmmmDmPPDD...................",
            "................................................DDDDDcmD...........DmDDDmDDcc...................",
            "................................................DDDDDDDD...........DDDDDDmvcDD..................",
            ".................................................DPDDDDD...........DPPPDDDDDDDD.................",
            "...............................................DDmPDPDDD...........DPPcmDDDDDccc................",
            "...............................................DDmmDDDDD...........DDDPmDDDDDPccD...............",
            "...............................................DDDmDDcDD...........DDDmDDmmmDDPccD..............",
            "................................................DDmDmcPDDD........DDmDDDmPmmmDDDDDDDDD..........",
            "................................................DDDPmPcmDD........DPPmDDDmmPmmDDPccccDDD........",
            "................................................DDmPPmcmmD........DPPmDDDDDDyDDmDDDDPccPDD......",
            "................................................DDmPPDDDDDD.......DPPmDDDDDDDDPPmmPPDPPPPD......",
            "................................................DDmPDDDyDcD........DDDDDDDDDDDDDDmDDDDDDD.......",
            "................................................DDmyDDmyycpDv.......D..DD.DDDDD.D.DD..D.........",
            ".................................................DmDPPPymyPcmD..................................",
            "..................................................DDmPPPPmmPmD..................................",
            "..................................................DDDmmmmmmmmD..................................",
            "....................................................DDDDDDDDD...................................",
            "................................................................................................",
            "................................................................................................",
        ]),
        // No eye boxes: the face is drawn, not painted on. See the note above.
        eyes: [], eyeSize: 2, eyeInk: .light,
        sweep: .radiate,
        // The teal is his, the armour is the palette's. Eight lavender tones
        // onto seven greyscale slots, because the ramp is the only thing that
        // can hold a teal and the cloak is the shape anybody names him by.
        // See `DOOM_SLOTS`.
        ramp: ChassisRamp(deep: RGB(0.129, 0.125, 0.188),
                          shade: RGB(0.000, 0.278, 0.341),
                          mid: RGB(0.004, 0.404, 0.404),
                          base: RGB(0.000, 0.565, 0.498),
                          light: RGB(0.133, 0.698, 0.620),
                          spec: RGB(0.329, 0.816, 0.741)),
        // 60, which is the shelf's number rather than his own.
        //
        // A shorter crop was tried, to make him look larger in the drawer
        // header — that surface scales a character by its `headRows`, so
        // fewer rows is a bigger picture. It worked there and broke the
        // mascot room, which scales every character by *one* number: a
        // 44-row crop is simply a shorter picture in that grid, and the name
        // under it rides up with it. Four characters, four heights, four
        // baselines. `testOneShelfDrawsToOneHeight` pins it now.
        //
        // What makes him read large is the figure being 140 rows inside the
        // sprite, which is where the fix belonged in the first place.
        //
        // The crop takes the hood, the mask and the collar clasps — 206 of
        // his 244 tell cells. The belt carries the rest and the badge, which
        // draws the whole sprite, is where a mood is read.
        headRows: 60,
        // Startled burns hotter rather than going white. See `Mascot.flare`.
        flare: .accent, cohort: .marvel, bobScale: 1,
        mirrored: false,
        // Bracketed to what is drawn in those 60 rows, which by the elbows
        // is the full width of him.
        headBox: Mascot.HeadBox(x: 1, width: 94))

    public static let cyclops = Mascot(
        id: .cyclops, name: "Cyclops", tellName: "the optic blast",
        blurb: "Field leader. Already has eyes on it.",
        sprite: Sprite([
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "..........................................................................................kkkkkkk...............................................",
            "..........................................................................................kkkkkkk...............................................",
            "....................................................................................kkkkkktttttttkkkk...........................................",
            "....................................................................................kkkkkktttttttkkkk...........................................",
            "..................................................................................kkkkkkkkkktttkkkkNNNNNNNNNNNNNN...............................",
            "..................................................................................kkkkkkkkkktttkkkkNNNNNNNNNNNNNN...............................",
            "..............................................................nnnnnnxxSSSS........kkttttkkzzccczzNNNNNNaaaaaaNNNNNNNNNN.........................",
            "..............................................................nnnnnnxxSSSS........kkttttkkzzccczzNNNNNNaaaaaaNNNNNNNNNN.........................",
            "......................................................DDDDDDDDBBSSxxoonnHHSSSSSSSSkkkkkkkkxxnnnooNNaaaaaaaaaaaaaaaaaaaaNNNNNNNNNNNNNNNNNNNNN....",
            "......................................................DDDDDDDDBBSSxxoonnHHSSSSSSSSkkkkkkkkxxnnnooNNaaaaaaaaaaaaaaaaaaaaNNNNNNNNNNNNNNNNNNNNN....",
            ".................................................DDDDDSSBBBBBBSSBBSSxxoonnHHWWHHHHDDxxookkxxkkkMMNNaaaaaaaaaaaaaaaaNNNNNNNNNNNNNN...............",
            ".................................................DDDDDSSBBBBBBSSBBSSxxoonnHHWWHHHHDDxxookkxxkkkMMNNaaaaaaaaaaaaaaaaNNNNNNNNNNNNNN...............",
            "...............................................DDSSSBBHHWWWWHHBBSSBBSSttxxxxHHWWWWHHkknnkkkknnnnnNNNNaaaaaaaaNNNNNNNNNN.........................",
            "...............................................DDSSSBBHHWWWWHHBBSSBBSSttxxxxHHWWWWHHkknnkkkknnnnnNNNNaaaaaaaaNNNNNNNNNN.........................",
            ".............................................DDSSBBBHHWWWWWWWWHHBBHHBBSSxxoonnHHHHBBHHDDBBHHccccczzNNNNNNNNNNNN.................................",
            ".............................................DDSSBBBHHWWWWWWWWHHBBHHBBSSxxoonnHHHHBBHHDDBBHHccccczzNNNNNNNNNNNN.................................",
            ".........................................DDDDDDBBBBBHHWWWWWWWWHHBBBBHHBBSSxxooHHBBHHWWDDWWHHccczz...............................................",
            ".........................................DDDDDDBBBBBHHWWWWWWWWHHBBBBHHBBSSxxooHHBBHHWWDDWWHHccczz...............................................",
            ".......................................DDSSBBDDBBBBBHHWWWWWWWWHHBBSSSSBBSSSSoonnBBWWWWDDBBBBccccc...............................................",
            ".......................................DDSSBBDDBBBBBHHWWWWWWWWHHBBSSSSBBSSSSoonnBBWWWWDDBBBBccccc...............................................",
            ".....................................DDSSHHSSSSDDSSSBBWWHHWWHHHHDDBBHHHHBBSSxxooBBHHHHooDDDDkkkzz...............................................",
            ".....................................DDSSHHSSSSDDSSSBBWWHHWWHHHHDDBBHHHHBBSSxxooBBHHHHooDDDDkkkzz...............................................",
            ".....................................DDSSHHSSSSDDSSSBBWWHHWWHHHHDDBBHHHHBBSSxxooBBHHHHooDDDDkkkzz...............................................",
            "...................................DDSSHHSSBBHHHHDDDSSBBHHHHHHDDSSBBHHWWWWHHSSxxttxxooxx........................................................",
            "...................................DDSSHHSSBBHHHHDDDSSBBHHHHHHDDSSBBHHWWWWHHSSxxttxxooxx........................................................",
            "...................................DDHHDDBBHHWWWWHHHDDSSBBSSDDDDSSBBHHWWWWHHSSttoottxxSS........................................................",
            "...................................DDHHDDBBHHWWWWHHHDDSSBBSSDDDDSSBBHHWWWWHHSSttoottxxSS........................................................",
            "...................................BBHHDDBBHHWWWWWWWDDDDDDDDBBDDSSBBHHWWWWHHSSooxxMMHHSS........................................................",
            "...................................BBHHDDBBHHWWWWWWWDDDDDDDDBBDDSSBBHHWWWWHHSSooxxMMHHSS........................................................",
            ".................................DDBBBBSSDDSSHHHHWWWHHDDSSBBHHBBDDSSBBBBHHHHBBSSnnMMkkSS........................................................",
            ".................................DDBBBBSSDDSSHHHHWWWHHDDSSBBHHBBDDSSBBBBHHHHBBSSnnMMkkSS........................................................",
            "...............................DDSSBBHHWWHHDDBBBBSSSDDBBSSBBHHDDSSDDSSBBBBSSDDDDnnkkkk..........................................................",
            "...............................DDSSBBHHWWHHDDBBBBSSSDDBBSSBBHHDDSSDDSSBBBBSSDDDDnnkkkk..........................................................",
            "...............................DDSSHHHHWWWWBBDDDDDDDBBBBHHSSBBDDSSBBDDDDDDDDHHttxxtt............................................................",
            "...............................DDSSHHHHWWWWBBDDDDDDDBBBBHHSSBBDDSSBBDDDDDDDDHHttxxtt............................................................",
            "...............................DDSSHHHHWWWWBBDDSSBBBBBBBHHHHDDDDSSBBHHWWWWHHxxoott..............................................................",
            "...............................DDSSHHHHWWWWBBDDSSBBBBBBBHHHHDDDDSSBBHHWWWWHHxxoott..............................................................",
            "...............................DDSSHHHHWWHHDDDDSSBBBBBHHHHDDSSBBDDSSBBHHHHBBoo..................................................................",
            "...............................DDSSHHHHWWHHDDDDSSBBBBBHHHHDDSSBBDDSSBBHHHHBBoo..................................................................",
            "...............................DDSSBBHHWWBBDDxxttSSSBBHHDDSSBBHHBBDDDDDDooooBBSS................................................................",
            "...............................DDSSBBHHWWBBDDxxttSSSBBHHDDSSBBHHBBDDDDDDooooBBSS................................................................",
            "...............................ttSSBBHHHHDDttttnnoooSSDDSSBBHHWWHHBBxxnnBBBBHHSS................................................................",
            "...............................ttSSBBHHHHDDttttnnoooSSDDSSBBHHWWHHBBxxnnBBBBHHSS................................................................",
            "...............................ttnnooooBBDDxxttootttxxooBBBBHHBBttttnnBBBBHHHHSS................................................................",
            "...............................ttnnooooBBDDxxttootttxxooBBBBHHBBttttnnBBBBHHHHSS................................................................",
            "...............................ttttttttoottxxxxttxxxookkkkMMMMkknnttDDSSBBHHkkxxkk..............................................................",
            "...............................ttttttttoottxxxxttxxxookkkkMMMMkknnttDDSSBBHHkkxxkk..............................................................",
            "...............................ttnnoooottttxxxxnntttkkMMMMkkkktttt....DDSSkknnnntttt............................................................",
            "...............................ttnnoooottttxxxxnntttkkMMMMkkkktttt....DDSSkknnnntttt............................................................",
            "...............................ttttttttnnttxxnnnnnnnnnkkkkkkttxxttSS....kkxxnnttnntttttttt......................................................",
            "...............................ttttttttnnttxxnnnnnnnnnkkkkkkttxxttSS....kkxxnnttnntttttttt......................................................",
            "...............................ttnnoooottttSSSSxxnnnoooooooooottBBBBSSSS..kkttnnkkxxnnnnxxtt....................................................",
            "...............................ttnnoooottttSSSSxxnnnoooooooooottBBBBSSSS..kkttnnkkxxnnnnxxtt....................................................",
            ".............................ttxxooxxoooottBBBBSSnnnooooooooxxHHBBBBHHBBSSkknnkkxxkkttnntttt....................................................",
            ".............................ttxxooxxoooottBBBBSSnnnooooooooxxHHBBBBHHBBSSkknnkkxxkkttnntttt....................................................",
            ".............................ttnnoooottnnxxBBHHBBSSSnnooooxxBBHHHHHHBBHHBBSSkkttxxkknnkkxxnnttt.................................................",
            ".............................ttnnoooottnnxxBBHHBBSSSnnooooxxBBHHHHHHBBHHBBSSkkttxxkknnkkxxnnttt.................................................",
            ".............................ttnnttnnoottttBBHHWWBBBSSoonnSSSSBBHHHHHHBBttttSSttxxkkkkxxkknnttt.................................................",
            ".............................ttnnttnnoottttBBHHWWBBBSSoonnSSSSBBHHHHHHBBttttSSttxxkkkkxxkknnttt.................................................",
            ".............................ttoonnttttttnnttHHWWWWWSSnnxxSSBBSSBBHHBBxxnnnnnnttkkxxkknnxxkk....................................................",
            ".............................ttoonnttttttnnttHHWWWWWSSnnxxSSBBSSBBHHBBxxnnnnnnttkkxxkknnxxkk....................................................",
            "...............................ttnnttoonnttookkttHHHWWSSxxSSBBHHBBSSBBxxnnnnttttttttkkxxkktt....................................................",
            "...............................ttnnttoonnttookkttHHHWWSSxxSSBBHHBBSSBBxxnnnnttttttttkkxxkktt....................................................",
            "...............................ttxxttnnttookkxxootttHHSSDDSSBBHHHHBBxxnnnnttxxnnnnxxtttttt......................................................",
            "...............................ttxxttnnttookkxxootttHHSSDDSSBBHHHHBBxxnnnnttxxnnnnxxtttttt......................................................",
            "...............................ttxxttnnttookkxxootttHHSSDDSSBBHHHHBBxxnnnnttxxnnnnxxtttttt......................................................",
            ".................................ttkkkkkkkkttttnnooottSSDDDDSSBBHHBBnnnnttxxnnnnBBHHBBSS........................................................",
            ".................................ttkkkkkkkkttttnnooottSSDDDDSSBBHHBBnnnnttxxnnnnBBHHBBSS........................................................",
            "...................................kkttxxnnoonnttooonntt....DDSSBBxxnnttxxnnnnBBHHHHBBBBSS......................................................",
            "...................................kkttxxnnoonnttooonntt....DDSSBBxxnnttxxnnnnBBHHHHBBBBSS......................................................",
            "...................................kkDDBBBBxxooootttnntt......DDSSttxxttnnnnDDSSBBSSBBHHSS......................................................",
            "...................................kkDDBBBBxxooootttnntt......DDSSttxxttnnnnDDSSBBSSBBHHSS......................................................",
            "...................................DDSSBBBBBBBBoonnntt..........DDkkttttxxSSSSDDSSSSBBHHSS......................................................",
            "...................................DDSSBBBBBBBBoonnntt..........DDkkttttxxSSSSDDSSSSBBHHSS......................................................",
            "...............................DDDDSSSSBBHHHHBBBBxxxtt..............kkkkxxBBBBSSDDDDDDBBSS......................................................",
            "...............................DDDDSSSSBBHHHHBBBBxxxtt..............kkkkxxBBBBSSDDDDDDBBSS......................................................",
            ".............................ttSSHHHHSSBBHHWWHHBBSSS....................kkDDSSBBSSSSDDSSDD......................................................",
            ".............................ttSSHHHHSSBBHHWWHHBBSSS....................kkDDSSBBSSSSDDSSDD......................................................",
            "...........................kknnSSHHWWSSBBHHWWHHSS.........................DDDDSSBBSSBBDDDD......................................................",
            "...........................kknnSSHHWWSSBBHHWWHHSS.........................DDDDSSBBSSBBDDDD......................................................",
            ".........................kkxxnnSSHHHHBBSSBBHHBBSS.........................DDSSBBHHSSHHBBDD......................................................",
            ".........................kkxxnnSSHHHHBBSSBBHHBBSS.........................DDSSBBHHSSHHBBDD......................................................",
            ".........................kkxxnnooSSBBHHHHSSSSSS.........................kkttDDBBHHSSHHHHDD......................................................",
            ".........................kkxxnnooSSBBHHHHSSSSSS.........................kkttDDBBHHSSHHHHDD......................................................",
            ".......................kkttnnxxooooSSHHWWHHSS.........................kkkkttxxnnnnnnnnnnxx......................................................",
            ".......................kkttnnxxooooSSHHWWHHSS.........................kkkkttxxnnnnnnnnnnxx......................................................",
            ".......................kkxxnnnnxxooooSSSSSS...........................kkttkkxxnnnnnnnnxxtt......................................................",
            ".......................kkxxnnnnxxooooSSSSSS...........................kkttkkxxnnnnnnnnxxtt......................................................",
            ".......................kkxxxxoonnxxoooonntt...........................kktttttttttttttttttt......................................................",
            ".......................kkxxxxoonnxxoooonntt...........................kktttttttttttttttttt......................................................",
            ".....................kkttnnxxnnoonnxxxxtt.............................kkttttxxnnnnnnnntt........................................................",
            ".....................kkttnnxxnnoonnxxxxtt.............................kkttttxxnnnnnnnntt........................................................",
            ".....................kkxxnnnnxxnnoonntt.................................kkkkxxnnnnnnxxtt........................................................",
            ".....................kkxxnnnnxxnnoonntt.................................kkkkxxnnnnnnxxtt........................................................",
            "...................kknnnnooooxxxxtt.....................................kkttkktttttttttt........................................................",
            "...................kknnnnooooxxxxtt.....................................kkttkktttttttttt........................................................",
            ".................kkttnnoooooonntt.........................................kkxxxxnnnnxxtt........................................................",
            ".................kkttnnoooooonntt.........................................kkxxxxnnnnxxtt........................................................",
            ".................kkxxoooooonntt...........................................kkttxxnnnntt..........................................................",
            ".................kkxxoooooonntt...........................................kkttxxnnnntt..........................................................",
            "...............kkttnnoooonntt...............................................kkxxnnnntt..........................................................",
            "...............kkttnnoooonntt...............................................kkxxnnnntt..........................................................",
            "...............kkxxnnoonntt.................................................kkxxnnnntt..........................................................",
            "...............kkxxnnoonntt.................................................kkxxnnnntt..........................................................",
            ".............kkttnnnnnntt...................................................kkxxnnnntt..........................................................",
            ".............kkttnnnnnntt...................................................kkxxnnnntt..........................................................",
            ".............kkttnnnnnntt...................................................kkxxnnnntt..........................................................",
            "...........kkttxxnnnnxxtt.................................................kkttxxnnnnxxtt........................................................",
            "...........kkttxxnnnnxxtt.................................................kkttxxnnnnxxtt........................................................",
            "...........kkxxoooonntt...................................................kkxxnnnnnnnnxxtt......................................................",
            "...........kkxxoooonntt...................................................kkxxnnnnnnnnxxtt......................................................",
            "........kkkttnnoooonntt.................................................kkttxxnnnnnnnnnnxxttttt.................................................",
            "........kkkttnnoooonntt.................................................kkttxxnnnnnnnnnnxxttttt.................................................",
            "........kkkxxooooooxxtt.................................................kkxxxxnnnnnnnnnnnnnnxxxtttt.............................................",
            "........kkkxxooooooxxtt.................................................kkxxxxnnnnnnnnnnnnnnxxxtttt.............................................",
            "......kktttnnoooooott...................................................kkttxxxxnnnnnnnnnnnnnnnnnxxtt...........................................",
            "......kktttnnoooooott...................................................kkttxxxxnnnnnnnnnnnnnnnnnxxtt...........................................",
            "......kkxxxoooooooott.....................................................kkkkkkkkkkkkttxxxxxxxxxttkk...........................................",
            "......kkxxxoooooooott.....................................................kkkkkkkkkkkkttxxxxxxxxxttkk...........................................",
            "....kkxxnnnoooooooott.................................................................kkkkkkkkkkkkk.............................................",
            "....kkxxnnnoooooooott.................................................................kkkkkkkkkkkkk.............................................",
            "....kknnnnnoooooonntt...........................................................................................................................",
            "....kknnnnnoooooonntt...........................................................................................................................",
            "....kkxxnnnnnoonnxxtt...........................................................................................................................",
            "....kkxxnnnnnoonnxxtt...........................................................................................................................",
            "......kkkkkkkkkkkkk.............................................................................................................................",
            "......kkkkkkkkkkkkk.............................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
        ]),
        // No eye boxes: the visor is drawn, and it is the one feature he has
        // instead of eyes. See the note above.
        eyes: [], eyeSize: 2, eyeInk: .light,
        sweep: .radiate,
        ramp: ChassisRamp(deep: RGB(0.063, 0.125, 0.251),
                          shade: RGB(0.000, 0.157, 0.408),
                          mid: RGB(0.000, 0.220, 0.565),
                          base: RGB(0.000, 0.282, 0.816),
                          light: RGB(0.251, 0.439, 0.784),
                          spec: RGB(0.420, 0.600, 0.898)),
        // 60, the shelf's number. He was 72 and then 96 while the drawer
        // header was the surface being tuned — that one scales per character,
        // so a taller crop is a smaller picture and 96 brought him down to
        // the size of the other three. The mascot room scales everybody by
        // one number instead, where a 96-row crop is just the tallest thing
        // in the grid with its name pushed down below everyone else's.
        //
        // His chin is rows 14 to 30 and the beam runs 12 to 23, so a 60-row
        // crop holds the head and the whole blast with room to spare.
        headRows: 60,
        // Startled burns hotter rather than going white. See `Mascot.flare`.
        flare: .accent, cohort: .marvel, bobScale: 1,
        mirrored: false,
        // Bracketed to what is drawn in those 60 rows: his braced back starts
        // at column 31 and the blast ends on 139.
        headBox: Mascot.HeadBox(x: 31, width: 109),
        // 96, not the 144 his frame is. At 127 rows his figure measures 96
        // cells across on the nose; the other 48 columns are blast.
        figureWidth: 96)

    public static let hulk = Mascot(
        id: .hulk, name: "Hulk", tellName: "the belt and his bared teeth",
        blurb: "Angriest one on the shelf. Smashes the stale ones.",
        sprite: Sprite([
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "...............................................................................DDDDDDD..........................................................",
            "............................................................................SSSDDDDDDDDDDDD.....................................................",
            "...........................................................................SSDDDBBDDDDDDDDDDDD..................................................",
            "..........................................................................SSDDDDDDHHDDDDDDHDSDDD................................................",
            "..........................................................................DDDDSDDDDBHBSDDDBDSDDDD...............................................",
            ".........................................................................DDBBSSDDDDDDDDDDDDDDDDDD...............................................",
            "........................................................................DDBBSSSDDDDDDDSSDDDDDDDSDD..............................................",
            ".......................................................................SDDDDDDDDDDDSSDDDSSDSDDDSDD..............................................",
            "......................................................................SDDDDDDDDDDDDDDDSSSDBDDDDDDD..............................................",
            "......................................................................DDDDDDHBBDDDDDDDDDDBBDHDDDD...............................................",
            "......................................................................DDDDDHBWWHDDDDDDWSDWDDHHDDD...............................................",
            "...........................................................SSSSSSSSSSSDDDDDHBWBWDDDDWWHNaDDWBSDDD...............................................",
            "........................................................SSSBBBBHHHHBHHDDDHHHBWWWDDDWWWWHBBHSBDDD................................................",
            "......................................................SSBHHHHHHHHHHHBHBDDHHHHBWWDDHWWWWWWWHBWDD.................................................",
            "..............................SSBBBBBBBSSSSSB.....SSSSHHHHWWWWWWWWWWHBHHHHBHHHBWWWWBHWWWBSWWWD..................................................",
            "...........................SBHHWWWWWWHHBBSSBBSSSSBBHHHWWWWWWWWWWWWWWHHBHBHHBHHHWWWWHWWWBWWSSWD..................................................",
            ".........................SBHWWWWWWHHHWWWWWWWHBBSHHHHWWWWWWWWWWWWWWWWWHHHBHHBHHWWWWHWWWHHHHWWD...................................................",
            ".......................SBWWWWWWHHHWWWWWWWWWWWWWBBHWWWWWWWWWWWWWWWWWWWHHBBHHHBHWWWWHWWHNaaNHHS...................................................",
            ".......................HWWWWWHHWWWWWWWWWWWWWWWWWWBBWWWWWWWWWWWWWWWWWWWHBHBHHBHWWWWWWHMNNNaaNS...................................................",
            "......................DWWWWWHWWWWWWWWWWWWWWWWWHHHHHBBHHHHHHHWWWWWWWHHHHBHBHHBBBWWWWWHNaaaNNNB...................................................",
            "......................SHWWWHWWWWWWWWWWWWWWWHHHWWWWWHHBBBHHHHHHWWWHHHHHBHHBHHBHSWWWWWHSSSSSNMS...................................................",
            "....................SSBHHHBWWWWWWWWWWWWHHWWWWWWHWWHWWWWWWWHBBHHHHBBBBBBHHHHHBHSBBWHWWWWHHHBBSSDDD...............................................",
            "..................SBHHWBHBHHWWWWWWWWWHHWWWWWWWWWHWWHWWWWWWWHHHHHHHHHHBBBBBBHHBHSBSWHHHWWWWWBDSSSSDD.............................................",
            "................SBHHHWWHSBHHHHWWWWWWHWWWWWWWWWWWWHHWHWWBBHHHHHHHHHHHHHHHHSSBBSSHSSSSWWWWWWWHDSSSSSSSDDD.........................................",
            "...............SHHHWWWWHSBHHHHHHWWWHHWWWWWWWWWWWWWWHWHHBWWWBHHHHHHHHHHHHHHHHHHBBBHHHDDDDDDDDHDBBBBBBSSSD........................................",
            "..............SHHHWWWWWWWSBHHHHHHHHHWWWWWWWWWWWWWWWHWWWWHHBHHHHHHHHHHHHHHHHHHHHBBSSHHHHHHHHHHSDBBBBBBBBSDD......................................",
            ".............SHHHWWWWWHWWWBBBHHHHHBHHWWWWWWWWWWWWHHWWWHBWWBHHHHHHHHHHHWWWHHHHHHHHHHSHHHHHHHHHHSDBHHHHBBBSSS.....................................",
            "............SHHHWWWWWHWWWWWWBBHHHBHHHHHHHWWWWWWWWWWHHBWWWHHHHWWWWWWWWWWWWWWWWWHWWWWHHWWWWWWWWHHSDBHWWWHHBBSD....................................",
            "............BHHWWWWWHWWWWWWWWWBHBBHHHHHHHHHHWWWWWHHWWWWWHHHHHWWWWWWWWWWWWWWWWWWWWHBHHHHHHWWWWWHHSDBHWWWWWWBBD...................................",
            "...........DHHWWWWHHBWWWWWWWWWWBSBHHHHHHHHHHHHHWWWWWWWWHHHHHWWHHHWWWWWWWWWWWHHHHHHWHHHWWWWWWWWWHBSDBHWWWHHHBSD..................................",
            "...........DHHWWWHHHBWWWWWWWWWWHBSSBBBBBBHHHHHHHWWWWWWBBHHHHHHWWWWWWWWWWWWWWWWWWWWHHHHHWWWWWWWWWHBSDBHHHBHHHSD..................................",
            "...........SHWWWHHHBHHWWWWWWWHHWWWWWWWWHBBBBHHHWWWWWBBHHHHHWWWWWWWWWWWWWWWWWWWWWWWWWWWHWWWWWWWWWWHBSDBBHHBHHHBD.................................",
            "...........SHHHHHHBSHHWWWWWHHWWWWWWWWWWWWWWHBBHHHWWBHHHHHHHHWWWWWWWWWWWWWWWWWWWHHHHHHWWHWWHHHWWHHHHBSDBBHHBHHBS.................................",
            "..........DBHHHHHHBSHWWHWWHWWWWWWWWWWWWWWWWHWWBBBBBHSHHHHHHHWWWWWWWWWWWWWWWWWWWWWWWWWHHHHHWWWWWWWWHHBDSSWBBBHBS.................................",
            ".........DBSHHHHHBSSHWWHHBWWWWWWWWWWWWWWWWHWWBBHBBHHHSHHHHHHWWWWWWWWWWWWWWWWWWWWWWWWWWWWHWWWWWWWWWHHBSSBHHBBHBS.................................",
            "........DBHHHBHWHHSHHHHBHHHWWWWWWWWWWWWHHWWBHHBSBBBSSBBBSBHHHHWWWWWWWWWWWWWWWWWWWWWWWWWWWHWWWWWWWHHHBBDBHHHBBBD.................................",
            ".......DDBHBBBHHHSHHHHHBHHHWWWWWHHBBBHHHWWBHHBSBBBBBBBBBBSSHHHWWWWWWWWWWWWWWWWWWWWWWHHHHHBHHHHHHHHHBBBDDBBHBBDDD................................",
            ".....DDDBHBHHHHHHBBHHHBSHHHWWWWHHHWWWWWWWBHHBSBBBBBBBBBBBBBSSBHHHHWWWWWWHHHHHHHHHHHHHHHHHBHHHHHHHHBBBBDDDDBBHBBBD...............................",
            "....DSSBHHHHHHHHHHSBHBBSBBBBWWWBBBBBHWWHBHHBSBBBBBBBBBBBBBBBBSHHHHHHHHHHHHHHHHHHHHHHHHBBSSHHHHHHBBBBBSDHBBBHBHHBBS..............................",
            "...DSBHHHHWWWWWWWHBSWWWSBHHHWWWHHHBHWHBBHHBSBBBBBBBBBBBBBBBBBBSBHHHHHHHHHHHHHHHBBBBBBBBHHHBSSBBBBBBBSDBBBHHHHBHHBBS.............................",
            "..DSBBBHHWWWWWWWWWHHBWBBSBHHWWHHHBHWHBHHHBSBBBBBBBBBBBBBBBBBBBBSSHHHHHHHBBBBBBBHWWWWHHBHWWWHBSBBBBSDSSHHHHHBWBHHHBBS............................",
            "..BBHBWHHWWWWWWWWWWHHBHWSBHHWWHHBHHBBHHHBSBBBBBBBBBBBBBBBBBBBBHHHBBBBBBBHWWWWWWWWWWWWHHBWWWWHBDDDDSSSBHHHWWBWWBBHHBS............................",
            ".SBWWBHHHWWWWWWWWWWWHHHBBSBHHHHHHHHHHHDDSBBBBBSBBBBBBBBBBBBBBBBHHHHHHWWWWWWWWWWWWWWWHHHBWWWHHBDSSSDSBBHHHWWHBWWWBHHBS...........................",
            ".BWWBHHHWWWWWWWWWWWWHHHHHSHHHHHHHHHHBDSSSBBBBBBSBBBBBBBBBSBBBBBBHHBHHWWWWWWWWWHHHHHHHHHBHHHHHBDSSSSSBBHHHWWHHBWBWBBBD...........................",
            ".BWHBHHHWWWWWWWWWWWWHHSHSHBSBBSSSSSSDSSSBBBBBBBSBBBBBBBSBBBHHHHHBHBHHHWWWHHHHHHHHHHHHHBHHHHHBDDSBSSDBBHHHWWHHBWBBWWBD...........................",
            ".HWBHHHWWWWWWWWWWWWWHHSHHHHBS........SSBBBBBBBBSBBBBBBBSBBBHHHHHHBBBHHHHHHBBBBBBBBBBBSSSBBBBBDSDBBSDSBHHHWWHBWBHHBBBD...........................",
            ".SWSHHWWWWWWWWWWWWWWHHBHWHHWS........DSBBBBBBBBBSBBBBBBBSSBBHHHHHHHHBBBBBBHHHHWWWWWHHBHHHHSSSSDSBBSDSBBHHHWHBWBHHHBBD...........................",
            ".SHSHHWWWWWWWWWWWWWWHHHHWWHHB.........DSSBBBBBBBSBBBBBBBBBSSSBHHHHHHHHWWWWWWWWWWWWWWHHBWWWHBDSSDSSSDSBBHHHWHBHBHHHHBD...........................",
            ".SHSBHHWWWWWWWWWWWWHHHBHWWHHH..........DSSSBBBBBSBBBBBBSSSBBBBBHHBHHHWWWWWWWWWWWWWWHHHBWWHHBDSBSDDSDSBBBHHHHBHBHHWBB............................",
            ".SBBBBHHHHBWWWWWHHHHBWBWWWWHHS............DDSSSBBSBSSBBBBHHHHHHHHHBBHHHHHHHHBBBBBBHHHBHHHBBS.SBBBBBSSSBBBBHHHHHHBBBD............................",
            "..SHBBBSSHHHHHHHHBBBWHHWWWWHHS..............DDSSSBSBBBBBHHHHHHHHHHHBBBBBBBBBHHHHHHBBSSBBSSBD.SBBBBBBSSSBBBBBHHHBBBDDDSD.........................",
            "..SHHSHBWBBBBBWHBBBBHHHWWWWHHS.................DSSBSBBBHHHHHHHHHHHHBBHHHHHHHHHWWWHHHHHHHHBSD.SSBBBBBBSSDDSBBBBBBBSSSBSHD........................",
            "...SWSWWHHHHHHHHBWWHHHHSWWWHBk...................DSSBBHHHHHHHHHHHHBHHHHHHHHWWWWWWWWWHHSHHHBSDDSBBBBSSSSSSDDSBBBBSSSSBBBBS.......................",
            "...SHBSHHHSSBBBBBBBBBSHBWWHHS.....................DBBBBBHHHHHHHHHBHHHHHHHWWWWWWWWWWWWHSHHHHBD.SBBBBDSSSBBBSSSSSDSSSHBBBBB.......................",
            "...BHHSBHBWWWWWWWHWWWWSHBWHBk.....................DBBBBBBBBHHHHHHBHHHHHHWWWWWWWWWWWWHHHHHHHHD.DSSSSDSSBBBBSDSSSSSSHBBBHHBD......................",
            "....BHBBSWWWWWWWWWWWWWWHHHHS.....................MaDBBBBBBBBBBHHHHHHHHHHWWWWWWWWWWWWHHHBHHHHD..DSSSDSSBBBSSBBBBBSSBBHHHHBB....DDDS..............",
            "....BWBSBWWWWWHWWWWWWWWSHHBk.....................NaDBBBBBBBBBBBBBMBHHHHHWWWWWWWWWWHWHHHSHHWHD...DSSSDBBBBSBBBBBBBSSHHHHHHBS..DSBBBS.............",
            "....BWSWBWWWWBWWWWWWWWHHSHS.....................NaaNaaaaaaNaaaqqqqqqaaaaHHWWWWWWWWHHHHHSBHDH.....DSSDBBBSBBBHHHHHBBBHHHHHBD.DBBBHBBSS...........",
            "....BBSWHWWWWSWWWWWWWHWWWSS....................NaMMaaaaaaaaaNkkkkVjqqqqqqqNNaaaaaaaaaaaaaNMkk....DSSBBBSSBBHHHHHHHBBHHHHHBBDBBHHHHBHDDDD........",
            "...BWWBWWWWWWHSWWWWWWHWWBWS...................MMM..aaaaaMNaakkkkkkkkkVjqqVjqqqqjMNNNNNNNNMMkk.....DSDBBSBBBHHHHHHHHBBBBBHBBDBBBHHHHDBBBBBD......",
            "...BBBHWWWWWWWHSBWWWWHWBWWD........................aaaNMkkaakkkkkkkkkkjqqkkkkkkkMNkkkkkkkkMkk......SDBBSBHHHHHHHHHHBHHHHHBDHHHHSHHDHHHHHHHS.....",
            "...HWHWWWWWWWHBWHSBWWWBWWDHSD......................aaMjjkkaakkkkkkkkkkjqqkkkkkkkMNkkkkkkkkMkk......DDBBBBHHHHHHHHHHBHHHHHBDSSSSHHHDHHHHHHHHSD...",
            "...HHHWWWWWWHSWWWWHDHWWWDHHHHD.....................NMjjjjjaakkkkkkkkkkjqqkkkkkkkMNkkkkkkkkMkk.......DBSHBBBBHHHHHHHBHHHHHBDDHHHHDDDSHHHHHHHBBD..",
            "...DHWWWWWHSWWWWWWHHWDWWDHWWHDS.................MNNjqqqqjjaNqqqqqjVkkjqqkkkkkkkkMNMMMMMMMNMkkjVV....DSBBSSSSHHHHHHHBHHHHHSBBHHDBBHHBBSSHHHHHBBD.",
            "...DHWWWWHSWWWWWWWWWBDWWWDHWWWDSD.................VjqqqjqaNqqqqqqqqqqjjjkkkkkkkkkMNNNNNNNMkkjjjjjVV..DSBBBBSHSBBBBHHHHHHBDHHHHDBHHHHBBBSHHHHHBD.",
            "...DHHWWWSWWWWWWWWWWWDWWWWDHHHBDBD................VqqjqjqNqqqqqqqqqqqjqqqqjjjjjjjjjjjjjjjVjjjjjjjjjjVVDDSBBSHSBHHHHHHHHBBDBHBDDDHHHHHHHSSBHHHHD.",
            "...DHHWWHBWWWWWWWWWWWDWWHHBDWWWDHD...............VqqqjqqqqqqqqqqqqqqqqjjjjqqqqqqqqqjqqqqjqqVjjjjjjjjjjjVVDBSBHBBHHHHHHHBBHHSBBBBSHHHHHHHHHHSHD..",
            "...DHHWWWHWWWWWWWHBBSWWWWWWDWWWDWD...............VqqqjqqqqqqqqqqqqqqqqqqqqqqqqqqqqjqqqqqjqqjjjjjjjqqqqVVVjDSBBSBBBHHHHBSSHDBBBHHHSHHHHHHHHHHSD..",
            "....DHHWWWWWWWWWWHHSHWWHHBSWWWWDWD...............VqqjqqqqqqqqqqqqqqqqqqqqqqqqqqqqqjqqqqjqqjjjjjjjjqqqqjjjjVDDSSSSBBBHBBDHHDBHHHHHHSSHHHHHHHHBD..",
            ".....HHHWWWWWWWWHHSHWWWWWHDWWWSHHD...............VqjqqqqqqqqqqqqqqqqqqqqqqjqqqqqqqjqqqqjqqVjjjjjjjqqqqqqqjjjV.DDSSSBBBSSHDDDHHHHHHHSSHHHHHHHHD..",
            "......HHHWWWWWWHHSHWWWWWHSHWWWDWHD...............VVqqqqqjqqqqqqqqqqqqqqqqqqjqqqqqqjqqqqjqjjjjjjjjjjqqqqqqqqjjjV.DDDDBBDHDBBDDHHHHHHHHHHHHHHHHD..",
            "......DHWHHWWWHHBHWWWWWHSHWWWSHHD................VqqqqqqjqqqqqqqqqqqqqqqqqqjqqqqqjqqqqjqqVjjjjjjjjjqqqqqqqqqqjjjV...DBDSDBHHDDHHHHHHHHHHHHHHBD..",
            ".......HHHHHHHHBHWWWWWHSHWWWSHHD................VqqqqqqjqqqqqqqqqqqqqqqjqqqqjqqqqjqqqqjqjVjjjjjjjjqqqqqqqqqqqqqjjjV..DDSDHHHHDDHHHHHHHHBHHHHD...",
            ".........DDSBHWHHWWWWWHHWWWBHHD................VqqqqqqqjqqqqqqqqqqqqqqqjqqqqjqqqqjqqqqjqVjjjjjjjjjqqqqqqqqqqqqqqqjjj..DSDBHHHHHDDHHHHHHSSBBD....",
            "............DDBWHHWWHHHWWWHWHD.................jqqqqqqqjqqqqqqqqqqqqqqjqqqqqjqqqqjqqqqjjVjjjjjjjjjqqqqqqqqqqqqqqqqqVj.DDSBBHHHHHHHHHHHHHDDD.....",
            "..............DHHHHHHHHHHBHHH.................VqqqqqqqjqqqqqqqqqqqqqqjqqqqqqqjqqqjqqqqjVjjjjjjjjjjjqqqqqqqqqqqqqqqqqVj.DSDBBHHHHHHBHHHHBD.......",
            "...............DDDDDDDHHHDDD.................VVqqqqqqqjqqqqqqqqqqqqqjqqqqqqqqjqqqjqqqqVjjjjjjjjjjjjjqqqqqqqqqqqqqqqqqVj.DSDSHHHHHHHBBHHD........",
            "......................DD....................VjjqqqqqqqjqqqqqqqqqqqqqjqqqqqqqqjqqqjqqqqVjjjjjjjjjVjjjjqqqqqqqqqqqqqqqqjVj.DDDDSHHHHHHSDD.........",
            "............................................VjqqqqqqqqqjqqqqqqqqqqqjqqqqqqqqqjqqqjqqqjjjjjjjjjjjjVjjjjjqqqqqqqqqqqqqqqVjjjV.DDHHSHHSD...........",
            "............................................VjqqqqqqqqqjqqqqqqqqqqjqqqqqqqqqqjqqVqqqjVjjjjjjjjjjjVjjjjjjjqqqqqqqqqqqqqVjjqjV..DDDDDD............",
            "............................................VjqqqqqqqqqjqqqqqqqqqqjqqqqqqqqqqjjjjjjjVjjjjjjjjjjjjjVjjjjjjjjqqqqqqqqqqjVjqqqV....................",
            "............................................VVjqqqqqqqqjqqqqqqqqqqqjqqqqqqqqjjjVVVVjjjjjjjjjjjjjjjjVjjjjjjjjjjqqqqqjjjVjqjjV....................",
            "............................................VVVjqqqqqjjjjqqqqqqqqqqjqqqqqqqqjjjjjjjjjjjjjjjjjjjjjjjjVVjjjjjjjjjjjjjjjjVjjjjV....................",
            "..........................................VjjjjVjqqqjjjqqqqqqqqqqqqqjqqqqqqjjjVjjjjjjjjjjjjjjjjjjjjjjjVVjjjjjjjjjjjjjVjjjjjV....................",
            "..........................................VjjjjjVjjjjjqqqqqqqqqqqqqqjqqqqqqjjjVVVjjjjjjjjjjjjjjjjjjjjjjjVVjjjjjjjjVVVjjjjjjj....................",
            ".......................................VjVjjjjjjqqjqqjqqqqqqqqqqqqqqqjjjqqjjjV...VVVjjjjjjjjjjjjjjjjjjjjjjVVVVVVVVjjjjjjVjjjV...................",
            ".......................................jjqqjjjVjjqqqjqqqqqqqqqqqqqqqqjjjjjjjV.......VVVVVjjjjjjjjjjVVVVVVjjjjjjjjjjjjVjjjjjjV...................",
            ".......................................VqqqqqqjqqqqqjqqqqqqqqqqqqqqqqjjjjjjV.............VVVVVVVVVVjjjjjjVVjjjjjjjjjjVjjjVjjj...................",
            ".......................................VjqqqqqqqqqqqjqqqqqqqqqqqqqqqjjjjjjV..................SSSSSjjjjjjjjjVVjjjjjjVjVSVj.VjjV..................",
            ".......................................DjqqqqqqqqjjqqjjqqqqqqqqqqqqqjjjjVV..................DBBBSjjjjjjjjjjjjVjjjjjVVjVSV..Vjj..................",
            "......................................DBBjqqqqqjjjjqqqjqqqqqqqqqqqqqjjjjjV..................DBBBSjjjjjjjjjjjjjjjjjjVSVjBSV..Vj..................",
            ".....................................qqBBBjqqjjBjjqqqqqjjqqqqqqqqqqVjjjjjV..................DBBSjjjjjjjjjjjjjjjjjjjjVSSVB....V..................",
            "....................................jqqqqqHHHBBqqjqqqqqqqqqqqqqqjqjVjjjjV..................VSjjjjjjjjjjjjjjjjVjjjjjjjVBBD.......................",
            "...................................VqqqqqqqHHHqqqqqqqqqqqqqqqqqqqqjjjjjjV..................VjjjjjjjVjjjjjjjjjBSjjjjjjVBBD.......................",
            "...................................jqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqjjVjjjjV.................VjjjjjjVSjVjjjVjjjSBSjjjjjjVDVV......................",
            "..................................VqqqqqqqqqqqqqBqqqqqqqqqjjjjjjqjjjVjjjVVV.................jjjjjjVSSjVjjVjjjjBjjjjjjjjjkVV.....................",
            ".................................jqqqBHHHHHHHqqqBqqqqqqqqHBBBjjjqjjjjVVV....................jjjjjVSSBSSjjSjjjjBjjjjjjjjjjVVV....................",
            ".................................jqqqBBHHHHHqqqBHqqHHqqHHHBBBBjjjjjj.........................jjjVSBBBBSBjSVjjjVVjjjjjjjjjjjV....................",
            "..................................qqDBBBHHBBqSBHHqqjHqqHHBBBBjjjqjj..........................jjjSBBBBBBSBjSjjjjSVjjVjjjjjjjj....................",
            ".................................qqq.BBBBBBSqBHHHqqjjjqHHBBHqqqqjV...........................jjVSBBBBBBBBBSjjjjBSVjjVjjjjjjjj...................",
            ".................................qq..BBBSSSBBHHHHqHHHjqHjjqqqqqjj............................jjDBBBBBBBBBBSVjjjBBSVjjD.jjjVjjjj.................",
            ".....................................BBBBBBBBHHHHHHHHHjqjHqqqqqjV.............................jDBBBBBBBBBBBSVjjBBBSSjD...jj.....................",
            ".....................................BBBBBBBHHHHHHHHHHBSqqqqqqjj..............................VDBBBSBBBBBBBBSSVjBBBBSj....jjj...................",
            ".....................................BBBBBBHHHHHHHHHHBSBBqqqqjj...............................DSBBBBSBBBBBBBBBSBVBBBD...........................",
            "....................................BBBBHBBHHHHHHHHHBSSBBqqqqj...............................DSHBBBBSBBBBBBBBBBBBHHHH...........................",
            "...................................SBBBHHBHHHHHHHHHBSSDDD.qqqj...............................HHHHBBBBSBBBBBBBBBHHHHHHHBS........................",
            ".................................SBBBHHHBHHHHHHHHHBBD......qj..............................DHHHHHHBBSBHHHHHBBHHHHHHHHHHHHBSS....................",
            "................................DBBBHHHHBHHHHHHHHBBS.......q..............................DHHHHHHHBBSBBHHHBSBHHHHHHHHHHHHHHBSS..................",
            "...............................BBBBHHHHHHHHHHHHHBHHDj.....................................DHHHHHHHHBSBBBBBBDHHHHHHHHHHHHHHHHBBBSD...............",
            "..............................SBBBHHHHHHHHHHHHHHHHHBD....................................DBHHHHHHHHBSSBBBBBDHHHHHHHHHHHHHHHHHBSBBSD.............",
            ".............................SBBBHHHHHHHHHHHHHHHHBHHD....................................DHHHHHHHHHHBSBBBBSHHHHHHHHHHHHHHHHHHHHSSBBSDDD.........",
            "............................DBBHHHHHHHHHHHHHHHHHHBHHD....................................DHHHHHHHHHHHBSDDDDHHHHHHHHHHHHHHHHHHHHHBDDBBBBBSDD.....",
            "...........................DBBBHHHHHHHHHHHHHHHHHHBBDD....................................DHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHSDDSBBBBBD....",
            "..........................DBBBHHHHHHHHHHHHHHHHHHBBBSSD...................................DHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHBHHDBBD....",
            "..........................SBBBHHHHHHHHHHHHHHHHHHBBBHSD...................................DBHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHBDDHDBD....",
            ".........................DBBBHHHHHHHHHHHHHHHHHHBBBDBHD...................................DSHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHDSD....",
            ".........................DBBHHHHHHBBBBBBBBHHHHBBBBBBHD....................................DBHHHHHHHHBSDDDDDDDSBBHHHHHHHHHHHHHHHHHHHHHHHHSDD.....",
            ".......................DDBBHHHHHBBBBBBBBBBBBHHBBBBBBBD.....................................DSHHHHHBSDD........DDDDDDDSBBHHHHHHBSDDSBHHHDD.......",
            ".......................SBBHHHBBBBBBBBBBBBBBBBBBBBBBDBD......................................DDDDDDDD.................DDDDDDDDDDD..DDDDDD........",
            ".......................SHBBBBBHHHBHHHHBSBBBBBBBBBHHBD...........................................................................................",
            "......................DHHHHBHHHHBHHHHBHHHHBSBBHBBBBBSSD.........................................................................................",
            ".....................DSHHHSBBHHSBBBHHBHHHHHDSBBBBSSSBHSD........................................................................................",
            "....................DBBBHSBBBBSBBBBBBBBBBHHDSBSHHHHHHSBD........................................................................................",
            "....................DHHHSHHHHSBHHHHBSBBBBBBDSSBSSBBBBHHD........................................................................................",
            ".....................DDDSHHHHSBHHHHHSHHHHBBDDSBBBHHHHHDD........................................................................................",
            "........................DDDDDDSSBBBSDHHHBBD..DSSSBBBDDDD........................................................................................",
            "................................DDDDDDDDDDD...DDDDDDDD..........................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
        ]),
        // No eye boxes. The sheet draws him in profile with one eye showing,
        // and the app's pair would land on his cheek and on empty air.
        eyes: [], eyeSize: 2, eyeInk: .light,
        sweep: .radiate,
        // Five greens as drawn, and a sixth carried on past the brightest —
        // see `HULK_RAMP` in `Scripts/trace.py`. The drawn five step by
        // exactly 32/255 in green and nothing else, which is as close to a
        // ramp somebody authored on purpose as this shelf has had.
        ramp: ChassisRamp(deep: RGB(0.000, 0.314, 0.000),
                          shade: RGB(0.000, 0.439, 0.000),
                          mid: RGB(0.000, 0.565, 0.000),
                          base: RGB(0.000, 0.690, 0.000),
                          light: RGB(0.000, 0.816, 0.000),
                          spec: RGB(0.188, 0.941, 0.188)),
        // 60, the shelf's number, and not a free choice: every character in a
        // cohort has to crop to the same height or the room's row comes out
        // ragged, and `testOneShelfDrawsToOneHeight` pins it.
        //
        // It is the reason his teeth are part of the tell. The belt traces to
        // rows 63-73 and a 60-row crop cannot reach it, which would have left
        // his portrait with no mood on it anywhere — the fault Doom's note
        // describes and gets away with, because his collar clasps are gold
        // too. Hulk's teeth are the same four greys in the same costume, they
        // land on rows 19-28, and they put 22 tell cells inside the crop. The
        // badge draws the whole sprite and reads the mood off the belt; the
        // portrait reads it off his snarl.
        headRows: 60,
        // Startled burns hotter rather than going white. See `Mascot.flare`.
        flare: .accent, cohort: .marvel, bobScale: 1,
        mirrored: false,
        // Bracketed to end just past his head rather than at his far fist,
        // which is the one place this differs from the rest of the shelf.
        //
        // What is drawn in those 60 rows runs columns 1 to 119 — he is all
        // shoulder — and taking the lot would have been the obvious call. It
        // is wrong here because of which way he faces. The room frames a
        // portrait leading-aligned, so anything that does not fit comes off
        // the *right*, and he is drawn in profile looking right with his head
        // at columns 70 to 98. Cyclops gets away with 109 for the opposite
        // reason: his head is at the left of his box and what overruns is the
        // tip of his beam. On Hulk the same number would have trimmed his
        // face. Ending at 103 keeps the head with five columns to spare and
        // spends the loss on the fist at the far side, which is shoulder
        // either way.
        headBox: Mascot.HeadBox(x: 8, width: 96),
        // 96, the shelf's number, and the first time this field is not the
        // character's own width. His body really is 142 columns across — he
        // is the one figure here that is wider than it is tall — but this
        // number is what the mood mark and the counter chips are sized from,
        // and `SpriteLayout.furniture` only has rungs at 3 and 6. His own 142
        // would put a unit of 8 off the end of that ladder and bring the mark
        // back unenlarged, which is the exact fault the field was added for.
        // 96 keeps his furniture the size the rest of the shelf's is.
        figureWidth: 96,
        // The joke, and the only character who gets it. See `tileCeiling`.
        tileCeiling: 2)

    public static let thor = Mascot(
        id: .thor, name: "Thor", tellName: "Mjolnir",
        blurb: "Odinson. Settles arguments.",
        sprite: Sprite([
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            ".......................................................................................................HD.......................................................................",
            "......................................................................................................SWH.......................................................................",
            "......................................................................................................WXWS......................................................................",
            ".....................................................................................................HWHXH...........H..........................................................",
            ".....................................................................................................WXWXHS.........WH..........................................................",
            "....................................................................................................BWXXWXH........XXH..........................................................",
            "....................................................................................................HXXXWXW.......WXHH..........................................................",
            "....................................................................................................WXXXWWWH...DBBBBBBD.........................................................",
            "....................................................................................................WXXXWWWWHSSHHHWHWBBDDD......................................................",
            "....................................................................................................HXXXXXHXHHWWWXXXHHHHHB......................................................",
            "...................................................................................................SXXXXXXHHWHWWWXXXBHWWWWSD....................................................",
            "..................................................................................kkkk.............SWXXXXXXWXWBSBBWHSBHWWWWSD...................................................",
            "..........................................................kkkkkkkkkkk..........kkkrrrqkk............HWXXXXXWWXXHXXXHDSHHWWWHS...................................................",
            ".......................................................kkkqqrqqqqqrrrjkkkkk..kjrqrrrrrrqkk..........DHXXXXXWBHXXHXXBSHWHHHHHD...................................................",
            "...................................................kkkkqqqrrrrrrrrrrrrqqqqqkjqrrrrrrrrrrqq...........BHXXXWHBHWXHBkxDSWWWHBS....................................................",
            "................................................kkqqqqrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrqk.......aaaHHWWWWHWWHzzzzzDDSWWHB....................................................",
            "...............................................jqqrrrrrrrrrrrrrrrrrrrrrrrrrrrqqrrrrrrrrrrrrqk...aaaaaaaBHHHHWWHazzXccXSDxSS....k................................................",
            ".............................................jjrrrrrrrrrrq.....jrrqrrrrrrrrrrrrrrrrrrrrrrrrrqaaacccaaaaaBWHHHBBazzcXccczzx....krrqqk............................................",
            "...........................................jjrrrrrrrqq..kkkkkkkkk..rrrrrrrrrrrrrrrrrrrrrrrrrrcccccaaaaaaBBHHaaaaczcccccccczqqjrrrrrrrjk.........................................",
            ".........................................jrrrrrrrqkkkkkkkkkkkkkkkkkkkqrrrrrrrrrrrrrrrrrrrrrrraacaaaaaccaBHHacccccccccccccczqqqrrrrrrrrq.........................................",
            "......................................kjqrrrrrrqjkkkkkkkkkkkkkkkkkkkkjjqrrrrrrrrrrrrrrrrrrrrrraaaacccccaaHaaccccccccccczzzrqqrrrrrrrrrrjjjjj....................................",
            "....................................kkqrrrrrrqjkkkkkkkkkkkkkkkkkkkkkkk.kqrrrrrrrrrrrrrrrrrrrrrraaNcXXccaaaaacccccccccczzzqqqqrrrrrrrrrrrrrrqkkq.................................",
            "...................................krrrrrrrqqkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkqrrrrrrrrrrrrrrrrrrraaaNcccaaacaacccazccccczzzqqqrrrrrrrrrrrrrrqqqqj.................................",
            "..................................kqrrrrrrqkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk..kqjqrrrrrrrrrrrrrrrraaaNzcaaacaacccaMzccccczqqqrrrrrrrrrrrrrrqjjjjj.................................",
            ".................................krrrrrrrqkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk...qqrrrqqrrrrrrrzrNaaazccaacaacccaqNzcccczqqrrrrrrrrrrrrrqjjjjjjj.................................",
            "...............................kqrrrrrrrqkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkDtttjjjqqqqtHBBBHSaaaNccaacaacccaazNzzzzqqrrrrrrrqrrrrqjjjjjjjjj.................................",
            "..............................kqrrrrrqjkkkkkkkkkkkkkkkkkkkkkkkkkkkjjjjjjjkkkkDDSSSSSStqxSBWXXXXXHNaaazczaaaaaccaazxxxxxqrrrrrqqrrrrrxttjjjjjjjk.................................",
            ".............................krrrrrrrkkkkkkkkkkkkkkkkkkkkjjjjjjjjjjjjjjkkkkkDSSSSSSSSStDSBWXXXXWWBaaaNzzzaaaaccaaNxxHBBBBxqrrrrrqjjjSSSStjjjjj..................................",
            "............................krrrrrrrkkkkkkkkkkkkkkkkjjjjjjjjjjjjjjjjjkkkkkkDBWXWHSSSSSSDDSBWWWWWBtxaaaNzzMaaaccaNxxHXXXXXHBBqqjqSSSSSSSSSStjjj..................................",
            "............................rrrrrrrkkkkkkkkkkkkkkkjjjjjjjjjjjjjjjjjjkkkkkkDBWXXXXWHBSSSDMNStSSSSSStaaaaaxtNaaacaaDBWXXXXXWHSSSSSSSSSBBBBBBBSk...................................",
            "..........................krrrrrrrkkkkkkkkkkkkkjjjjjjjjjjjjjjjjjjjjkkkkkkDSHHXXXXXWWHBDMNtSSSSSSSStxaaaMtStaaacaaDBWXXXXWWSSSSSSBBBBHHHHHHHBD...................................",
            ".........................kqrrrrrrqkkkkkkkkkkkjjjjjjjjjjjjjjjjjjjjjkkkkkkkDDWWXXXXXWWWBxMtSSSSSSSSSStaaaaxtSaaacaxSSHWXXWHBSSSSBBHHHHHHHHHHHBS...................................",
            "........................krrrrrrrkkkkkkkkkkkjjjjjjjjjjjjjjjjjjjjjkkkkkkkkjDDWXXXXXWHWWBkNSSSSSSSSSSStxaaaaMttaaaatSSSBHBBDDSBHHHHHHHHHBBBBBBBSD..................................",
            ".......................jrrrrrrrkkkkkkkkkkkjjjjjjjjjjjjjjjjjjjjjkkkkkkkkjjjDWWXXXWWWWHDxtSSSSSSSSSSSStNaaaaMtaaatSSSSSSDSDDSBHHHHBBBBHHHHHHHBBS..................................",
            "......................krrrrrrrqkkkkkkkkkkjjjjjjjjjjjjjjjjjjjjjkkkkkkjjjjjjDWWWWWWWWWBDDxxSSSSSSSSSSSSSNaaaNMNaatSSSDDDDMxDDSBHBHHBBHHHHHHHHHBS..................................",
            ".....................krrrrrrrqkkkkkkkkkkjjjjjjjjjjjjjjjjjjjjjkkkkkjjjjjjjjDHWWWWWWHWDDDMxDDSSSSSSSSSSSDxaaazzatSDDDDDxxxDDDSSBBHHHHHHHHHHHHBBDD.................................",
            "....................krrrrrrrrjkkkkkkkkkjjjjjjjjjjjjjjjjjjjjjkkkjjjjjjjjjjjSSBHWHBBHHDDDDxxDDDDDSDSSSSSDDMNzHzBSDDDDDxxxDDD.DDDBHHBHBBHHHHHHBBSD.................................",
            "...................jrrrrrzrrq.kkkkkkkkjjjjjjjjjjjjjjjjjjjjjkkkjjjjjjjjjjjtBHHHWWWWWWSDDDDxDDDDDDDDSSSSSD.BHzazBSDDDxxDD..DDDDDDSSBBBBHHHHHBBSSSD................................",
            "..................krrrrrzMzzqkkkkkkkkjjjjjjjjjjjjjjjjjjjjjkkjjjjjjjjjjjjDBWXXXWWHHWWBSDDDDxDDDD..DSSSSSSDBHNaaHBMDxx...DDDDDDDSSBHHHHBBBBBBBBBBSD...............................",
            ".................kqrrrrzNaaMMxkkkkkkjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjDSWWXXXWWWWHHSSDDDDkM..SSSSSSSSSSSSBBzzBaNMMkSSSDDDDDDDDDHHHHHHHHWWHBBBBBD...............................",
            "................kqrrrrzNaWaaaaMMkkkjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjDSWXXXWWWWWHHBSD..DtNSSSSSSSSSSSSSSSBHBNaaaMxttSS.DDDDDDDHHHHHHHHHBBBHHBBD...............................",
            "................kqrrrzMaWWWWWaaMMkjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjDDDHWWWWWWWWHHHBSBS.StNBBBSSSSSSSSSSSSSBSxNaaaNMxtt..DDDDDDBHHHBBBBHWWWWHHBBBBS............................",
            "................qrrrrzNaWWWWWWWWaMttjjjjjjjjjjjjjqqqqjjjjjjjjjjjjjjtBHWSWXXWWWWWHHHHSSBD.SSBXXXHSSSSSSSSSSSSSStxMMNNNNMMx.DDDDDDSBBBHHHHHWWWHBBHWWWBS...........................",
            "..............krrrrrzNaWWWWWWWWWWaaMtjjjjjjjjjjqqqqqqqqjjjjjjjjjjHHXXXWHWXXWWWHHHHHHSSBS.DBWXXXXBSDDDDDDD...DDSStBMMNNNNMMMxDDDDDSHHHHHHHHWHHHHWWWWWHS..........................",
            ".............kqrrrrrNaWWWWWWWWWWWWaNMtjjjjjjjqqqqqqqqqqjjjjjjjjtBWWXXXWHHXXWWHHBBHHBBHHBDDBWXXXXWSDDDDDDDDDDD.DSSBBBMMNNNNNMMMx.DSBHHHHHHHBHWWHWWWWWWBD.........................",
            "............kqrrrrrMNWWWWWWWWWWWWWWSMMjjjjjjqqqqqqqqqqqqjjjjjjjHHWWXXXWHHWWWHHHHHHSSBHHH.DHWXXXXHSDDDDDDDDDDDDD.SBWWHNNMNNNNNNMkkDSHHHHHHBHHHHHWWHHHHBS.........................",
            "...........krrrrrrzNaWWWWWWWWWWWWWWSMMjjjjjqqqqqqqqqqqqqjjjjjjBHWWWWXWWHHHHHHHHHBBBBHHHD..SHWWWWSDDDDDDD.DDDDDDDDSHWWWxxxMMNNNMkkkkSHHHHHHHHHBBBBHHHHHBD........................",
            "...........krrrrrzNaWWWWWWWWWWWWWWBBMMjjjqqqqqqqqqqqqqqqjjjjjjBWWXXXWWWBBHHBSBBSSBHBBHSkk.DSHHHB.DDDDDDDDDDDDDDDDDSHHBSDxMxMMMkkkkkkSBHHHHHHHHBHHWWWWWHBS.......................",
            "..........kqrrrrrMaWWWWWWWWWWWWWWWBBMMjqqqqqqqqqqqqqqqqqjjjjjtBWWXXXXWHBBBBBBSSSSBHSBSkkkk.DtBSDDDDDDDDDD..DDDDDDDDBBSxDD..xMjkkkkkkDSBBBHHHHHHHWWWWWWHHB.......................",
            ".........kqrrrrrzNaWWWWWWWWWWWWWWBBBMMqqqqqqqqqqqqqqqqqqqjjjjSWWWXXXXWHHBBBHHBBBSBSDDkkkkkk.xDDDDD.DDDD........DDDDDDDxx..kjjjkkkkkkkDDSBBHHHHWHWWWWWWHHBD......................",
            ".........qrrrrrrMaWWWWWWWWWWWWWWWBBMMMqqqqqqqqqqqqqqqqqqqqjjtBWWXXXXXWWWWBHHHHHBSDDkkkkkkkk.xDDDDDDD..DDDD.DDDDD.DDDDDDxkjjjjjjkkkkkkkDBHHHBBWWBWWHHHBHHHB......................",
            "........kqrrrrrzNaWWWWWWWWWWWWWWHBMMtqqqqqqqqqqqqqqqqqqqqqjjDSHWWXXWXWWWWWWHWHHHSkkkkkkkkkkk.DDDDDD.DDDDDDDDMMNMDDDDDDD.kjjjjjjkkkkkkkDSHHHBHHWHHHBWWWHHBWB.....................",
            ".......kqrrrrrrMaWWWWWWWWWWWWWWHBBMMqqqqqqqqqqqqqqqqqqqqqqjxSHWWHWWWWWWWWWWWWHHSDkkkkkkkkkkkkDDDDDDDDDDDDDDDMaaaaMDDDDD.kjjjjjjkkkkkkkDSHHHBHHWWBHWWWWWBDDD...zzzz..............",
            ".......jrrrrrrzMaWWWWWWWWWWWWWWBBBMMqqqqqqqqqqqqqqqqqqqqqjkSHWWXXWWWWWWWWWWWHHBDjkkkkkkkkkkkMMMMMMMMMMMMMMMMMaaaaaMMDDD.jjjjjjjjkkkkkqqqBHHHHHHHBWWWWWWDDSSSDzcXXczzx...........",
            ".......jrrrrrzMaWWWWWWWWWWWWWWBBMMMjqqqqqqqqqjqqqqqqqqqqqkSSHXXXXWWWWWWXWWWHBBSjkkkkkkkkkkkMaaaaaaaaaaaaaaaaNaaNaaaMMMNMMjjjjjjjkkkkkjqqtBHHHHHHBHWWWBDDDSStzcccXcXczzx.........",
            "......qrrrrrrzMaWWWWWWWWWWWWWWMMMMMjqqqqqqqqjjqqqqqqqqqqkDSSSSBWWWWWWWWXWHHHBDjjkkkkkkkkkkMaaaaaaaaaaaaaaaaaaaaMNaaMNMaMNjjjjjjjkkkkkjqqqBBHHHHBHHHHHSDDDDtzcccccccczczzx.......",
            ".....kqrrrrrzMaWWWWWWWWWWWWWWNMMxMkjqqqqqqqqjjqqqqqqqqqjDSSSSSSHWWWWWHHWBSBSSDjkkkkkkkkkjNNNNNaaaaaaaaaaaaaaNaaxxaaMaMaNajjjjjjjkkkkkqqqqDSBHHHBHHHHHDDDDDtzzcccccXczzzcz.......",
            ".....jrrrrrrzNaWWWWWWWWWWWWWaMMMzzNjqqqqqqqqjqrzzzzzzzktSSSSSSSSBHWWHSSSSSDjjjjkkkkkkkkkMMMMMMMNNNMaaMMaaaaMMaaMxMaMaMaMajjjjjjjkkkkqqqqqqDDDBSSHHHHSDDDDDtzzcczcXcczczzcz......",
            ".....jrrrrrrzaaWWWWWWWWWWWWWMMMMNzzzNqqjqqqjjzccccccXcczDSSSSSSSDBSBBSSDSDjjjjkkkkkkkkkk.xxxxxxxxxMMaMMxxxxxMNaMMMaMMMaMMjjjjjjjkkkkqqqqqqk..DDDSBHBDDDDDDDxzzczcXcccXcczzz.....",
            ".....jrrrrrzMaWWWWWWWWWWWWWWMMMMNNzzNNzxkqqjjzcXXccXXXccxDSSDDDDD.SSSSDDjjjjjkkkkkkkkkkkDDDDDDxxxxNNaNMDDDDDMMMxxMMMMMMMMjjjjjjjkkkkqqqqqqk.....DDBDDDDDDDtzNzzzcXczccccczzx....",
            "....jrrrrrrMaHHWWWWWWWWWWWWHMMtMkMMMMNzzkkkkkzcXXccccccczzDDDDDDD.SSDjDjjjjjkkkkkkkkjMMxaaNxxaaaaaaaaMMDDDDDxMMDDMxxSxMxxDDDDDDDkkkjqqqqqqk.......D..DDDDDzczzNzzzzzzccccczx....",
            "....jrrrrrrtaaHHHWWWWWWWWWWBBMMjqjkkkMMMMMkkxzcccXXczcccczxDDDDDD.DjjjjjjjjkkkkkkkMMaaaaaaaaaaaaaaaaaMXSSBSSSDDDDDDSSDStSSHSSSSDDkkqqqqqqqqk...........DDxzccczzzzzzzzzzzzx.....",
            "...kqrrrrrrtaaWWHHHWWWWWWWHBMMkqqqkkkjMMMMMNzccczzczzcczccczDDDDDkjjjjjjjjkkkkkkMMNaaaaaaaaaaaaaNMxMHXXXWWHSSSSSSSSSSSBXXXXWBSSBSSDqqqqqqqqj............Dzzccczzzcccczzzzzx.....",
            "..kqrrrrrrrMMWHWWWHBHWWWWWBBMMkqqqqqqqkkkMMMzccczzzzzzzzcccczDDD.kjjjjjjjjkkkkkkMaaaaaaaaaaaaaNMMSWHXXXXXXWBSSSSSSSSSBWXXXXXBBSBBBSDqqqqqqqj.............zzccczzzzccccczzz......",
            "...qrrrrrrrMMBBWHWWWHBHWWHBBMMqqqqqqqqqqqkkzccczzcczzzzzzccczx....kkjjjkkkkkkkkMaaaaaaNxMMMMMxxxDBWXXXXXXXXWBSSSSSSSSBHXXXXXHBDBBBBSDStqqqqj.............xzcczzzcczzzzzzxk......",
            "...qrrrrrrrMMBBBBWWWWWHBSBBMMjqqqqqqqqqqqjjzccczzccczcczzzzzzzx.....kkkkkkkkkkMNaaaMMMxSBSSSBtDDDBWWXXXXXXXWSSSSSSSSSBHXXXXXXBSBBBBBSBSSqqjj.............kxzzzzzccccczzx........",
            "...qrrrrrrrtMMBBBBBHWWWBSBMMkqqqqqqqqqqqkkjzccczzccczcczcczxkjxk.......kkkkkkkMNaaMttSBBHHBBBBDDDSHWWXXXXXWBSSSSSSSSSSBHXXXXHBSBBBBBBBBBBDxj..............kxxjzzzzzzzzz.........",
            "...qrrrrrrrrMMBBBBBBBHWHSBMMkqqqqqqqqqjj..kxzcczccczccczcczzzzMMM......kkkkkkkMNMMxBWWWWWWWHBBSDDSBHWWWWWWBSSSSSSSSSSSSBHXXXWBSSBBBBBBBSSSSD.................jzccczzzzz.........",
            "...qrrrrrrrzqMMBBBBBBBHHSMMkqqqqqqqqjkk.....xzzzcczzccczcczNMzzzzzx..M........xMBWWXWWWWWXXWSSBDDSSSBHHHHBSSSSSSSDSSSSSSSHWWBSSDBBBBBBSSBBBBD.................xzczzzxk..........",
            "..kqrrrrrrzzq.MMMBBBBBBHSMMkqqqqqqjkk.......kMzzzzzzcccccczxMNNNNNMkMk........tHWWWXWWXXXXXXWBBSDSSSSSSSSSSSSSSSSDSSSSSSSSBBSSSSSBBBBBBBBBBBSD................kxzzzzk...........",
            "..jrrrrrrrzqk..MMMMMMBNNMMkjqqqqk............kxzzzzzzzzcczxk.kMMMMMkM.........SWWWWWWXXXXXXWXHBB.DSSSSSSSSSSSSSSS.SSSSSSSSSSSSSSDSSBBBBBBBBBBSD.................xxxk............",
            "..qrrrrrrczq.....MMMMMNMM..kk.kk...............kkxzNxzxzzk.......kk.kx.......SWWWHHHWHXXXXXXWXBBSDSSSSSSSSSSSSSSS.DSSSSSSSSSSSSSDSDSSBBBBBBBBBSD................................",
            "..qrrrrrrzqk.........M............................xxkkkxk...........zzx......BWWWWHHWWXXWWWWWWSSDDSSSSSSSSSSSSSSS..SSSSSSSSSSSSSDSSSSBBBBBBBSSBSD...............................",
            "..qrrrrrczj.........................................................zzx....DSHWWWWHWXXXXWWWWWXSSSDDSSSSSSSSSSSSSS.DSSSSSSSSSSSSSSSBBBBBBBBBBSSSSSS..............................",
            "..qrrrrrczq.........................................................zzx.....BWWWWWWWWXXXXWWWWWSSSDDSSSSSSSSSSSSSS.DSSSSSSSSSSSSSSDBBBBBBSSSBBBSSBD..............................",
            "..qrrrrrzrq.......................................................kkzzx....SWWWWWHWWWXXXXXWWHWSSS.DSSSSSSSSSSSSSD.D.SSSSSSSSSSSSSDBBBBBBBBBBBBBBSDD.............................",
            "..qrrrrczqj.......................................................Mxzzx....HXWWWWHWWXXXXWWWWWWSBB.DSSSSSSSSSSSSSD.D.SSSSSSSSSSSSSDBBBBBBBBBBBBBBBBSD............................",
            "..qrrrrczk........................................................Mzzzx....HWWWWWHWXXXXXWWWWWWBBB.DSSSSSSSSSSSSSDDD.SSSSSSSSSSSSDDBBBBBBBBBBBBBBBBBSD...........................",
            "..qrrrrzzq........................................................Mzzzx...DHHHHWWHHHXXXXWWXWWSSBB..DSSSSSSSSSSSSDDD.DSSSSSSSSSSSDDBBBBBBBBBBBBBSSBBBSD..........................",
            "..qrrrczrk.......................................................kMzzzx..DSBWXXWWHWXXXWWWWXWWSSBS..DSSSSSSSSSSSS..DD.DSSSSSSSSSSDSSBBBBBBBBBBBBBSBBBBD..........................",
            "..kqrrczq........................................................Mkzzzx..DSBWXWWXBWWXXWWXWXWWSBSD...SSSSSSSSSSSS.....DSSSSSSSSSS.SSSBBBBBBBBBBBBSBBBBSD......D..................",
            "..kqrrzzj........................................................Mkzzzx..DSBWWWWXHWXXXWWHHWWWBBSD....SSSSSSSSSSD......SSSSSSSSSD.SSSSBBBBBBBBBBBSSBBBSD.....DD..................",
            "...qrzzrj........................................................M.zzzx..DSBWWWWXBWXXXWHHWWWWSSDD.....DSSSSSSSS.......SSSSSSDDDDSSSSSSBBBBBBBBBBSSBBBBSD..DDD...................",
            "...qrzrq.........................................................k.xxx...DBBWWWWXHWWWHWWWWHWWDSD.......DDSSSSSD.......SSSSDDDDSSSSSSSSSBBBBBSSSSSSSBBSSS.DSSD...................",
            "...qrzrj.................................................................DDBWWWWWBWWHWWWWWWWWDD..........DSSSD........SSDD..DSSSSSSSSSSSBBBSSSSSSSSBSSDDDSSDD...................",
            "...qrzrj.................................................................DSBHHWWHHHHWWWWWXWHWDD...........DSD.........DD....DDDDDSSSSSSSSSSDDSDDDDDDDSDDDDDDD...................",
            "....jzrj................................................................SSBBBWHWWHHWWXWWXXXHHD...................................DDDSSSSSSDDSDDDDDDDSSSSDDDD....................",
            "....qzrk...............................................................DSBBBBHHWXHHWWWWWWXXHBD......................................DSSSSSSDSSSSSSSSSDDDDDDD....................",
            ".....q..........................................................D.....DSSBBBBHWWXHWWWWWWWWWHD........................................DSSSSDDDDDDDDDDDDDDDDDD....................",
            ".....k..........................................................DDDDDSSSBBSBBBHWXHWWWWWWWHBBD.........................................DDSSSSSDDDDDDDDDDDDDDD....................",
            "................................................................DD.SBBBBBSBBBBBHWHWWWWHHHBBD............................................DSDDDtDDDDDDDDDDDDD.....................",
            ".............................................................Mk.DD.BBBBBSBBBBBBBHBHWWHBBBBSD...............................................MxxtDDDDDDDDDDDD.....................",
            "............................................................kaa.DDDDSBBBSSBBBBBBBSBBBBBBBSD................................................MNNMMD.DDDDDDDDxNM...................",
            "..........................................................DSxaa.DDDSDBBBSBBBBBBBBSBBBBBBSD................................................DxNNNaNMk.......NM....................",
            "........................................................DDSStaaDDDDSSDBSSBBBSSBBSBBBBSSSD.................................................DDDxMNMNNMMMMMMMMx....................",
            "........................................................SSSStaa.DDDDSDDDSBBBBBSSSSSSSD...................................................DDDDDDDxMNNNNNNMxDD....................",
            ".......................................................DSSSSxMNMDDDDDSSD.SBBBSSSSDD......................................................DDDDDDDDDDDDDDDDDD.....................",
            ".......................................................SSSDDDMMN.DDDDDSDDDSDDSSSSD.......................................................DDDDDDDDDDDDDDDDDD.....................",
            ".......................................................SSDDDDDMNMDDDDDDDSS...DDDD.........................................................DDDDDDDDDDDDDDDDD.....................",
            ".......................................................DDDDDDDDMNMDDDDDDDSSSSSD............................................................DDDDDDDDDDDDDDDD.....................",
            ".......................................................DDDDDDDDDxN.DDDDDDDDDDDDDD...........................................................DDDDDDDDDDDDDD......................",
            "........................................................DDDDDDDDDMNkkDDDDDDDDD................................................................DDDDDDDDDDDD......................",
            "........................................................DDDDDDDDDDMMxk...........................................................................DDDDDDDDD......................",
            ".......................................................DDDDDDDDDDDDDDxxMMMMMx.......................................................................DDDDDD......................",
            ".......................................................DDDDDDDDDDDDDDDtD..........................................................................DDDDDDDD......................",
            ".......................................................DDDDDDDDDDDDDD..............................................................................DDDDDDD......................",
            "......................................................DDDDDDDDDDDD.................................................................................DDDDDDMMx....................",
            ".....................................................DDDDDDDDDD..................................................................................kMDD..DxNaNM...................",
            ".....................................................DDDDDDDDD..................................................................................MNMDSSSDxaaMkDD.................",
            ".................................................DDkxDDDDDDDD...................................................................................xM.DSBBSDMMxDDDDD...............",
            "................................................DSNNNxxDDDDD...................................................................................DDx.SSSSSDxxDDSSSDDD.............",
            "................................................DxMaaNNMxxD...................................................................................DDDDDDSSSDDDDDSSSSSSDDDDD.........",
            ".................................................DMaaaaNMMBS..................................................................................DDDDDDDSDDDDDDSSSSSSSSDDDD........",
            "...............................................DDDDMaaaaNxBD..................................................................................DDDDDDD.DDDDDDSSSSSSSSSSSSDDDD....",
            "..............................................DDDDDxxMNN.DSD..................................................................................DDDDDDDDDDDDDDDSSSSSSSSSSSSSSSDD..",
            ".............................................DDSSSSSDDxx.SD...................................................................................DDDDDDDDDDDDDDDDSSSSSSSSSSSSSSSS..",
            "............................................DSSSSSSSSSDD.......................................................................................DDDDDDDDDDDDDDDDSSSSSSSSSSSSSSD..",
            "...........................................DSSSSSSSSSSDD.D.................................................................................................DDDDDDDDDDDDDDDDDDD..",
            "..........................................DSSSSSSSSSSSSDDD......................................................................................................................",
            ".........................................DDDDDDSSSSSSSS.DD......................................................................................................................",
            "........................................DSSSSSSDSSSSSSSDDD......................................................................................................................",
            ".......................................DSSSSSSSSSSSSSSDDDD......................................................................................................................",
            "......................................DSSSSSSSSSSSSSSS..........................................................................................................................",
            ".....................................DSSSSSSSSSSSSSSSD..........................................................................................................................",
            ".....................................DSSSSSSSSSSSSDD............................................................................................................................",
            ".....................................DDDDDDDDDDDDD..............................................................................................................................",
            ".......................................DDDDDDDDD................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
            "................................................................................................................................................................................",
        ]),
        // No eye boxes: his face is drawn under the helmet, in profile, and
        // the app's pair would land on his cheek and on the brow guard.
        eyes: [], eyeSize: 2, eyeInk: .light,
        sweep: .radiate,
        // Seventeen tones of armour, collapsed three to a rung — the deepest
        // ramp any sheet has brought to this shelf, and the least arguable
        // claim on it: the blues are the larger area, carry the most tones,
        // and are the character's own body rather than something hanging off
        // him. See `THOR_SLOTS` in `Scripts/trace.py`.
        //
        // **The bottom two rungs are lifted off what the sheet draws**, and
        // this is the one place his colour is not the sheet's. He is painted
        // against pure black, so his dark end was free to run down to a
        // luminance of 0.12 — which is almost exactly the drawer's own
        // material. Drawn as sampled, the tunic, the greaves and both boots
        // sat on the background rather than on top of it, and a third of him
        // read as a hole. The hue and the spacing are the sheet's; only the
        // floor has come up, which is the same bargain `SpritePalette` makes
        // for the metals in Dark.
        ramp: ChassisRamp(deep: RGB(0.157, 0.173, 0.224),
                          shade: RGB(0.251, 0.278, 0.357),
                          mid: RGB(0.393, 0.425, 0.561),
                          base: RGB(0.565, 0.600, 0.727),
                          light: RGB(0.770, 0.774, 0.877),
                          spec: RGB(0.925, 0.929, 0.976)),
        // 60, the shelf's number, which every character in a cohort has to
        // share or the room's row comes out ragged.
        //
        // **His tell is outside it, and that is the trade this figure was
        // fitted to.** Nothing is cropped in the full sprite — that is what
        // the 176-wide frame buys — but a portrait crops to the head, and
        // Mjolnir is at the end of an outstretched arm on the far side of
        // the frame. The badge draws the whole sprite and is where his mood
        // is read; the portraits are portraits.
        headRows: 60,
        // Startled burns hotter rather than going white. See `Mascot.flare`.
        flare: .accent, cohort: .marvel, bobScale: 1,
        mirrored: false,
        // Bracketed around the head rather than around everything drawn in
        // those 60 rows, which run columns 9 to 153 because the cape sweeps
        // across the top of the frame. His helmet is columns 88 to 125, so
        // this keeps it with room on both sides and spends the rest on the
        // shoulder and fist to his left.
        headBox: Mascot.HeadBox(x: 58, width: 96),
        // 96, the shelf's number, for the same reason the Hulk's is: this is
        // what the mood mark and counter chips are sized from, and
        // `SpriteLayout.furniture` only has rungs at 3 and 6. His own 172
        // would fall off the end of that ladder.
        figureWidth: 96)

    public static let ironman = Mascot(
        id: .ironman, name: "Iron Man",
        tellName: "the thrusters under his boots and the arc reactor",
        blurb: "Red and gold. Never actually lands.",
        sprite: Sprite([
            "................................................................................................................................................",
            ".......................................................................SSSSSSSSS................................................................",
            ".....................................................................SSHHHWWSHWWS...............................................................",
            "....................................................................SSSHWHXnSSHHSS..............................................................",
            "...................................................................SHSHHHHnooSHWWWS.............................................................",
            "...................................................................SSHHHHHnoooSSSSSS............................................................",
            "..................................................................SHHWkkWnnoooHHWWWS............................................................",
            "..................................................................SWWkSSkWnnooxWHWWS............................................................",
            "..................................................................SHkSWSWSknoxnonnnn............................................................",
            "..................................................................SHkWWWWSknooxxxxxx............................................................",
            "...................................................................SkSWWWHkonkeennnx............................................................",
            "...................................................................SSWkkkDWxnokknnn.............................................................",
            ".........................................................SSSSSS....SHSSSWWWxnonnnnx.............................................................",
            ".......................................................HSWWHHHXSS..SSWHHSSWxnxxxxx..............................................................",
            ".....................................................SSHWWHHWHHHXS.DSSSWWWSxnxnnxx..............................................................",
            "...................................................SSWWHHHWWHWWWHXSSmmmDSHWxxnBBH...............................................................",
            "..................................................SSSSSSSWHWWHWWWHHSSSSmSSHHSSSSSSSSSSSS........................................................",
            ".................................................SHHHWWWWSSWHWWWHHHHSHSSSWWWWWWWWSSSDHHSSSS.....................................................",
            "................................................HHHWWHWWWWWSSWHHHHHHSWXXWWWWWWWWWWWSSDHHSSWWS...................................................",
            "...............................................SHHWHHWHSSSHHHDHHHHHSWXWWWWWWWWWWWWWWSSDHHSWWWS..................................................",
            "...............................................HHHWSSSSWHHSSSHSHHHSWWWWWWWWWWWWWWWWWWSDDkkSWWWS.................................................",
            "...............................................SHSSnnooxSDDHHSHSHSDDWWWWWWWWWWWWWWHHHHmmmmmkmWWS................................................",
            "...............................................SHnnnoooxoSDDWWSHSHDDHWHWWWWWWWWWWHHHHHmaNNNNNHHWS...............................................",
            "...............................................xnnnonoxooooSWWWSSHDDWHHWHHWWWWWWHHHHHSmaNaaNNkHHS...............................................",
            "...............................................xnnonooxnooonSWWWHDDDHDWHWWHWHWWWWHHHHSmaaaaaakHWS...............................................",
            "...............................................xnononxonoonnnSWSHDHDHHHHHHWHHHWWWWHHHHmNNNNNNHHWS...............................................",
            "..............................................xnnnonoxnoonnnxxSSDDDDDHDHWWHHWWHWHWWHHHkNNaaNkDHWS...............................................",
            "..............................................xxnnnnnononnnnxWSSHDDDDHHDHHWHHHHHHHHHHSkHkmmHkWDWS...............................................",
            "..............................................xnxxxxonnnnnnxWWSHSHDDDDDDHHHDWHHHHHHHHkHHHHHHSkDHS...............................................",
            ".............................................SxnonoonnnnnnxWWSSHHSSSSDDDDDDHHSSSSSSSSkDDDDHHHkHS................................................",
            "..........................................xxxWDxxnnnnnnnxxWWWSHHHSSSSSSSSSSSSnononooooSSDHHHHSk.................................................",
            "......................................SSSSSWHxDHxxxnnnxxxDWWHSWWWHHSSWWWWxnononononnoooSDDHHSx..............SSD.................................",
            "...........................S...SSH...SSWWWWSWHnxDHWxxxSSDHWHSDWWWWHHWSWWWWxxnnonononnnxSDHHSnx.............SHHnDHHnHS...........................",
            "..........................SnSSBWWHn.HSWWWWSSWWHoxDHWHWSDWDHSDDWDWWWHHWSWWWWHxnnnnnnnxxHHSDHSxDDD..........DDDnnHDSSSSS..........................",
            ".........................SHHnWSBHnHSSWSSSSSWWWWHnxWWHHSDDDSDDDDDDHDHHHSWWWWWWxxxxSxxxWHHSSSHSDDHSDDD.....DHHDDHHDHnHHDS.........................",
            "........................SWHHHnSSnHHSHSWSSSSWWWWHoxDDDDSSSSSDDDWDHDWDWWSHDDHDDDDDSSHWWWWWWHWWSDDHSHHHHDSDSDHHHDDDSSSSSSS.........................",
            ".......................SBDHHHSnWSSSHWWSSWWSSWWHHHnDDHSS...SHDDDDDDHWDWDDDDWHHWSSSDDDWDWWHHWWSDDHSHHHHHSHHSHHHHHDSHnHHHHS........................",
            ".......................SDDHBSHHSnWBSWWWSWWWSDHHHHnxDD......SSDDHDDDHDWDWSHDDWSnSxHDSSSSSSSSSSDDHSHHHHHSSWSSHHHHDHHSSSSHS........................",
            ".......................SDDDHWHSWHnSSSWWSHWWSDHHHHnxx.........SDDDDHDDDWDHSSSSoxxWSSSHDWWWHWWSDDHSSSSSSSSHSDSSSSDHSnHHHSS........................",
            "........................SDDDHBWHHSnnBSHHSHHSDHHHHnx............SSSSSSSDDDSnnoxWWWSHDDDWWWHWWSSDHHHHHHHDSHSSHHHHSDSHSSHHS........................",
            ".........................SHHBHHHSHHWnSHHSHHSDDDHDx.................SSnnnnooxxHHHHSDHDHDHHSWHSDDDDDDDDDDSHSHHHHHHDSHSHHHS........................",
            ".........................SDSHHHHSHHBSHHHSHHSDHDD.....................SxxxxWWHWWWWSSSSSSSSSSSDDDDDDDDDDDSDSDHHHHDSDDSHHD.........................",
            ".........................SDHHHHSHHHBHHHHSDDDDDS......................SDDDDDDDHHWWWSDDWWWWHWSDDDDDDDDDDDSDSDDDDDSDDHHHDS.........................",
            ".........................SDDSSBHDHBHHHHSDDSSHSS......................SSSSSSDDDDWWWSDWWWWHHWSDDDDDDDDDDDSSDSDDDSSDDDDDS..........................",
            ".........................SSDDHDHDDDDDBSDDSSSS.......................SDDWWWWSSSSDHHSDDDHHWWHSkSSSSSSSSSS....SSSSSSSSS............................",
            "..........................SSSHHSSDDDSSSSS...........................SSSDHDHWWWWSSSSSDDDDHHHSS..............SSSDHHHSS............................",
            ".............................SSSSDDSS..............................SHSWSSSSHHHHWWHWWDDDDDDDSH................SSSSSS.............................",
            "...................................................................SSDDWWWWSSWDHHHHWWSSSSSSWS...................................................",
            "...................................................................SDDDDWSSSSkSDDWWHHWWHWHWSS...................................................",
            "...................................................................SHSSSSStttktSWDDDWHHHWHHSkkk.................................................",
            "...................................................................SSkttttmmtkttSWDWWWWWWWWSmmekkk..............................................",
            "..................................................................SWWktttmmtkttttSSDDDDDWDWSttmmeekk............................................",
            "..................................................................SSWktmmemtktmmmttkDDDDWWWStttmmmmeek..........................................",
            ".................................................................SWSWktmeemtktmemttkSDDDDDWStttttmmmmekk........................................",
            ".................................................................SWSWktmeemtktmemtkWSSDDDWWkkktttttmmmmek.......................................",
            ".................................................................SWSWktmeemtktmemtkWHSDDDDHSWWkkkttttmmmk.......................................",
            ".................................................................SDSSktmemttkmeemtkWSSDDDHHSHHWWWkkttttmmk......................................",
            ".................................................................SDSWktmemtktmemtkWWSSDDDSSDDDHHWWWkkttttmek....................................",
            ".................................................................SWSSktmmmtktmemtkWSHSDDSHHSSSSHHWWWWkktttmemk..................................",
            ".................................................................SSWWktmttkktmmtkSWSHSDSDDDHHHSSHHHWWWWkkttttmk.................................",
            ".................................................................SDWDkttkktkttmtkWSDHSSSDDDDHHHSSSHHWWSSWkttttmkk...............................",
            ".................................................................SDWHkkkemetktttkWSWDSSHDHDHHHHHHSSHSSSWWWkttttmek..............................",
            ".................................................................SDHHxtttemmkttkDDWSHSSDDDDDHHHHHHSSSHWWSSSkkttttmk.............................",
            ".................................................................SHxxkxkkktttktkDWDSSS.SHDHDDHHHHHHSHHSSWWWWWktttkS.............................",
            ".................................................................SDxnnxnnokktkHkDDWHS...SDDDDDHHHHHHSSSHWWWWWWktkWS.............................",
            ".................................................................SSnnnnxononkkkHDDDHS...SSDDHDDHHHHHSHHHHHWWWWxxxHHS............................",
            "..................................................................SnnnnxnnnooxxxxDDSS.....SDDDDDHHHHSHHHHHWxxxxoonnS............................",
            "..................................................................SSnnnnxnonnxooxxDD.......SSDDDDHHHSHHHHxxnonoooooS............................",
            "...................................................................SnnnxxnnonxoooxSS.........SSDDDDHSHHxxxxnnonnnSSHS...........................",
            "....................................................................SxxnnnSSnxxoooS............SSSDDHxxxxxnxxnnnSHHHHS..........................",
            "....................................................................SSSSSXWSSSoxxnS...............SSHxnnnxxxnxnSHHHSWS..........................",
            "...................................................................SBHSSWHWHHnnnnx.................DDnxxnxxxxxSSBBHSWW..........................",
            ".................................................................SSSBHSHHHWHBBSSS.................DSSSSnxxnxSHHBBHSSHH..........................",
            "...............................................................SSHHSBHHSSSHHHBS.................DSDDDHHSSSSSHBBBBHSHSS..........................",
            "..............................................................SHHHHSBWWWWWSSBBS................DDDHHHHHHSSSBBBBBBSSWW...........................",
            ".............................................................SHHHHHSBHSSWHHBBS................DBDBHHHHHSHHHSBBBBBSSSS...........................",
            ".............................................................SHHHHHSSWWSSSHBBS...............DSDDBBBBHHSHHHHSBBBSSWW............................",
            "............................................................SBBHHHHxnSHWWHBBSS...............DSDDBBBBBBSBBBBBSBSSHH.............................",
            "............................................................SBBBBHHxxnSSSSBSBS..............DSDDBBBBBBSBBBBBBBSBSS..............................",
            "...........................................................SSBBBBBSxnnnnSBSBBS..............DSDDBBBBBBSBBBBBBxnS................................",
            "...........................................................SBBBBBBSxxxnnSSBBBS..............DDDDBBBBBSBBBBBBxnnx................................",
            "...........................................................SBBBBBSSBBBxxBBBBBS..............DDDDDBBBSBBBBBBSBxxx................................",
            "...........................................................SBDBBBSBSSBBSBBBBBS..............DBDDDDDBSBBBBBSBBBS.................................",
            "...........................................................SDBBBSSBBBSSSBBBBS...............SSSSSSSSBBBBSSSSSS..................................",
            "...........................................................SDBBBSBSSBBSBBBBSS...............DDBBBBBBBBSSSBBBS...................................",
            "...........................................................SDDBBSBBBSSSBBBBS................DDBBBBBBBBSBSSSS....................................",
            "...........................................................SBDBSDBBBBSBBBBS.................DBBBBBBBBSBBBBS.....................................",
            "............................................................SDBSDDBBBSBBBS..................DDDBBBBBSSBBBS......................................",
            "............................................................SDDSDBBBSBBSS..................DDDBBBBSSBBBBB.......................................",
            "............................................................SDSDDSSSSBSS...................DBBBBBBSSSSSS........................................",
            "............................................................SBSSBBBSBBS...................DDDBBBSSSBBBS.........................................",
            "............................................................SSBDSSSSBS..................SSSDDDBBSBBSSS..........................................",
            "............................................................SSBBBBBSDS................SDBBSDDDBSDBBBS...........................................",
            "...........................................................SSSDBBBSBS................SDBSSSBDBSDDBBS............................................",
            "..........................................................SDSDDBBBSBD...............SBDSWWWSBDDDBBS.............................................",
            ".........................................................SDDSDDBBBDS...............SDDDWWWWSSDBDDS..............................................",
            ".........................................................SDSBDDDBSDSS.............SBDBSHWWSWWDSSS...............................................",
            ".........................................................SDSDDBDBSSSWS............SBDBSSSSWWWWWWS...............................................",
            "..........................................................SWSDDDSSWSWS............SBBBSBSWWWWWWWS...............................................",
            "..........................................................DDWBDBSWWSHS.............SBSBBSHWWWWWWS...............................................",
            ".........................................................SWWWWWWWWWSS...............SSDSDHWWWWWWS...............................................",
            ".........................................................SWWDWWWWWWS..................SSDBHWWWWWS...............................................",
            "........................................................SDDDDWWWWWWS....................DBHWWWWWS...............................................",
            "........................................................SDDXXWWWWWBS....................SDDWWWWWS...............................................",
            ".......................................................SDDDDXXXXWWBS....................DBDWWBBBB...............................................",
            ".......................................................SHDDDDDHHHBBS.....................SBSBWWWWS..............................................",
            ".......................................................SSSSSDDSSSSSS.....................DSDDDDWWB..............................................",
            ".......................................................SHWWSDDSWWWHS.....................DDDDSDDWWS.............................................",
            ".......................................................DHWWSSSSWWBBS......................DDDDXDXXSS............................................",
            ".......................................................SHSXWWWWWBHS.......................DBDSSSSSSSD...........................................",
            ".......................................................SDDSXXXWSHBS........................DDDDBBBBBS...........................................",
            "........................................................DDHHHHHSBS..........................DDBDBBBBS...........................................",
            ".........................................................SDDHHHSS............................DDDBBSSS...........................................",
            "..........................................................SSSSS................................SSSS.............................................",
            "..........................................................NacaNM..............................MNccNM............................................",
            "........................................................MNacccaNM............................MNaccaNM...........................................",
            ".......................................................MMNNcccNNM...........................MMNNccNNM...........................................",
            ".......................................................MNNacccaNN............................MNaccaN............................................",
            "........................................................NNacccaNNM...........................NNaccaNNM..........................................",
            "......................................................MMNNNacaNNNMMM........................MMNaccaNMMM.........................................",
            "......................................................MMNNaaaaaNNMM.........................MNNaaaaNNM..........................................",
            ".....................................................MMMNNaaaaaNNMM........................MMNNaaaaNNM..........................................",
            "......................................................MMNNNaaaNNNM.........................MMMNNaaNNMM..........................................",
            ".....................................................MMMNNNaaaNNNMMM.......................MMNNNaaNNNMM.........................................",
            "......................................................MMNNNaaaNNNMMM........................MNNNaaNNNMM.........................................",
            ".....................................................MMMMNNNaNNNMMMMM......................MMMNNaaNNMMMM........................................",
            "....................................................MMMMNNNaaaNNNMMM......................MMMNNNaaNNNMM.........................................",
            ".....................................................MMMNNNNaNNNNMM........................MMMNNaaNNMM..........................................",
            ".....................................................MMMNNNNaNNNNMMM.......................MMNNNaaNNNMM.........................................",
            "......................................................MMMNNNNNNNMMMM........................MMNNNNNNMMM.........................................",
            ".....................................................MMMMNNNNNNNMMMM.......................MMMNNNNNNMMM.........................................",
            ".....................................................MMMNNNNNNNNNMMMM......................MMMNNNNNNMMMM........................................",
            "....................................................MMMMMMNNNNNMMMMM......................MMMMMNNNNMMMM.........................................",
            "......................................................MMMMNNNNNMMMM........................MMMMNNNNMMMM.........................................",
            ".......................................................MMMNNNNNMMM...........................MMNNNNMM...........................................",
            "......................................................MMMMMNNNMMMMM.........................MMMMNNMMMM..........................................",
            ".......................................................MMMMNNNMMMM..........................MMMMNNMMMM..........................................",
            ".......................................................MMMMNNNMMMM...........................MMMNNMMM...........................................",
            ".......................................................MMMMMNMMMM...........................MMMMMMMMM...........................................",
            ".........................................................MM.MM.MM.............................M.MM.MM...........................................",
            ".........................................................M.MN.MM...............................MM.MM............................................",
            "...........................................................M.M...................................M..............................................",
            "............................................................MM..................................MM..............................................",
            "............................................................M...................................M...............................................",
        ]),
        // No eye boxes: the helmet's slits are drawn, and painting the app's
        // pair over them would give a mask a pair of pupils.
        eyes: [], eyeSize: 2, eyeInk: .light,
        sweep: .radiate,
        // The armour, six tones as drawn with the bottom two lifted off the
        // sheet — see `IRONMAN_RAMP` in `Scripts/trace.py`. The red has the
        // better part of four thousand pixels to the gold's five hundred and
        // is the only thing here with six separable tones, so there was
        // nothing to decide.
        ramp: ChassisRamp(deep: RGB(0.282, 0.047, 0.039),
                          shade: RGB(0.353, 0.055, 0.047),
                          mid: RGB(0.463, 0.035, 0.035),
                          base: RGB(0.475, 0.082, 0.075),
                          light: RGB(0.604, 0.110, 0.094),
                          spec: RGB(0.980, 0.325, 0.325)),
        // 60, the shelf's number, which every character in a cohort has to
        // share or the room's row comes out ragged.
        //
        // **He is the first one whose tell is deliberately in two places,
        // and the crop is why.** The thrusters are the tell Rogelio asked
        // for and they are on rows 114 to 143 — further outside a 60-row
        // portrait than anything on this shelf has been, Mjolnir included.
        // The arc reactor is the answer: it is 29 cells on rows 22 to 26, it
        // is a lamp rather than a costume detail, and lighting it costs
        // nothing anywhere else. The badge draws the whole sprite and reads
        // the mood off the jets; the portrait reads it off his chest.
        headRows: 60,
        // Startled burns hotter rather than going white. See `Mascot.flare`.
        flare: .accent, cohort: .marvel, bobScale: 1,
        mirrored: false,
        // Bracketed to what is drawn in those 60 rows, which is the whole
        // figure: his far fist starts at column 23 and his near one ends at
        // 119. Nothing had to be traded here — he is 97 columns in a
        // 144-wide frame, so the crop can simply take all of him.
        headBox: Mascot.HeadBox(x: 23, width: 97),
        // 96, the shelf's number. His own 97 is within a column of it and
        // `SpriteLayout.furniture` only has rungs at 3 and 6 — see the
        // Hulk's note, which is where this field came from.
        figureWidth: 96,
        // The jets are a drawing, not a lamp. See `Mascot.shadedTell` — he
        // is the only character who sets it, and `flare` above is unused
        // because of it: wide eyes lift the whole flame a rung instead of
        // painting it one.
        shadedTell: true)

    public static let reed = Mascot(
        id: .reed, name: "Mr Fantastic", tellName: "the four on his chest",
        blurb: "Reads the whole thread before answering.",
        sprite: Sprite([
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "........................................................................kkxxxxkkkk..............................................................",
            "......................................................................kxxxxxxxzcxxkkk...........................................................",
            "......................................................................kxxxxxxxxxxxzxxx..........................................................",
            "......................................................................kkxxxxkkxxxxxxxxk.........................................................",
            ".....................................................................ewtxxxxkkxxxxxxxxk.........................................................",
            ".....................................................................ewwwwwwzcxxxxxkkxv..........................kDvvvvtD.......................",
            ".....................................................................wwcwwwwwccxxcczkk..........................Dttttttttkt.....................",
            "....................................................................twzzwwwzzczkwccczk.........................ktttttttttkt.....................",
            "....................................................................tzccwwzzczkkwccccw........................kvttvkkkktttt.....................",
            "....................................................................tzcxzzzzccczkkwzzk......................kkkkkkkvtttttttt....................",
            "....................................................................tzcxxxzzzczwxxkxxk.....................kvkkkkvvttttttttkt...................",
            "....................................................................twxxxxzxzccczzczxe....................ttttkkvvvvvkkkvtttt...................",
            "....................................................................twzxxczczccczzcxt.....................vtttkkvvvvkvvtttttt...................",
            "....................................................................ewczxxzcccccczzet.....................vtttkkvvvktttttttttt..................",
            "...................................................................txcczkkzcczzzzzxkt.....................vtttkkkkkkttttkttttt..................",
            "...................................................................kkzxzkkxzcczxxxxt......................Dtttkkkkkkvtttttvttt..................",
            "...........................kvkk...................................kktkkxzkkxzccczzx........................kvvvkkkkkvvkttttttt..................",
            ".........................kkttttkkD.................................vtkkkkkkkxxzcccxHHW......................kkvkkvkkkvvttttttv..................",
            "......................kktttttttttkkkk............................kkktkvkkkkkkxxxxxXXXXXHHHH..................kkkkkvvkkvvkkkkkk..................",
            ".....................kvvtttkkkkkkkkttk.......................DHWBkvvttkvvvkkkkkkkktWXXXXXXXXWB.................kkkvvkkvvkvvvkk..................",
            ".....................vtttttkvtvvkktttk.......................HWBBvkvttkvDkkkkkkkkkHHWXXWHXXXXX.................kkkvvkkvvkvvkkt..................",
            "....................ktttttvtttttvkkttD...................XXWWXXkttvvttkvkkkkkkkkkkkHHHWXHXWXXXXX...............tkkvvvkkkkkkkkt..................",
            "....................ktttttttttvvkkvvtt..............BBBHHWSWWSWDvtvvktkkkkkkkkkkkkkBHBWXXXXWXXXXHW..............kkkvvkkkkkkkDt..................",
            "....................kkttttttkktvtvktttk............HWHWHHHHHBBHDtvttkkkkkvkkkkkkDSDSHXXXXXXXHWXXXXW.............kkkkkkvkvvvvt...................",
            "....................kvtttttkvtttttkvttk...........XXXXXBHWXXHWHBBtttttvvvvtvkkSktWHHXXXXXXXXWHXXXH..............kkvkkkvvvvkt....................",
            "....................kkttttkvtttttkkkttD..........XXXXXSWXXXXXXXWWtkktkkvvtkkDtXXXWHHWXXXXXXXXHHXXX..............kvvvvvvkkkk.....................",
            ".....................ktttttttttttkkkvtk..........XXXXXBXXXXXXXXXX..H.HHHXXXXXXXXXXXHHHXXXXXXXXHXHSH............kvvvvvvvvvk......................",
            ".....................kttttttttkkkkkkktk........SBXXXXHHXXXXXXXXNNNNNN.XXXXXXXXXXXXXWHHHHHWXXXXHHSSBHW..........kDvvvvvvkkkS.....................",
            ".....................kttttttktvtvtkkkt.........BBWXXXHHXXXXXXXNNNaaNNNXXXXXXXXXXXXXHHHHHHHHHWHHHBBXHWH.........ktvvvvvvvkt......................",
            ".....................kvvttttkttttttkkk.........BBHHWWSXXXXXXXNNaakkkaNNXXXXXXXXXXXHHBBBHHHHHBBHHHHXXXWH........tttvvvvvkk.......................",
            ".....................tvtttvkttttkvvkvk.........SBHHHHSHWWXXWHNaakkkkaaNtXXXXXXXWWHHHHDDBBDBBSHHHHHXXXXXH......ktttvvvvvvk.......................",
            "......................kktttttttvvvkkvk.........SBHHHHDWHHWWWNNakkakkaaNN.XXXWWWHHHHHBSDDDDDBHBHHHHXXXXXWHX....vtttvvvvvkk.......................",
            "......................kvvtttvvvvkvkkkk.........SBHHHHDWHHHHWNNakaakkaaNN.XXWHHHHHHHBSDtSDDBBHHBHHHHXXXXXXXW..ktttvvvvvvkk.......................",
            "......................kkvvvvvvvkkvvkk............BHSBBBHHHHHNNakkkkkkaNNHHHHHHHHHHSDDBBBBSDBBHHSWHHHHXXXXXWB.ttttvvvvvvk........................",
            "........................kvvvkkkvvvkkk............DBSBBDDSSSDkNaaaakkaaNkDDSSSSSBDDDBBBBBBSDSBWHHSSBHHHHWXXWSttttvvvvvvvk........................",
            ".........................kvvvvvvvvkkvk.........kDWWHBBDWW.XWkNNaaakkaNN..XXXXXHHWWHHHBBBBSDDBWHHHWHHHHHHHHHtvtttvvvvvvvk........................",
            ".........................tkvvvvvvvvvvk.........DSHHHHSDHHXXWtkNNNaaNNNtXXXXXXXHHHHHHHBBBBDDDBHHHHHHHHHHHHHHSttttkvvvvvvk........................",
            "..........................kkvkvvvkvvvk........XBXWHHHSDHHXXXXDtNNNNNNtXXXXXXXXXXHHHHHHBBBSDBBBWHHHHHBHHSHHSvttttvvvvvvvk........................",
            "..........................tDkkvvvvvvvkk.......HWXWHHHDDHHHWXXWHDDBDDDSHXXXXXXXXHHHHHHHBBDS..BDBHHHHHHHHBBBBDvvttvvvvvvkS........................",
            "...........................tkkvvvvvvvkk.......HXXHHHHDDSSHHWHHBBHBBBBBWHHWWWWWWHHHHHHHBBDD...tDHHHHHHHHHHHHBtkktvvvvvvkt........................",
            "............................kvvvvvvvvkvkk....BXXWHHHHDtDDBHHBBHWHHHWHHHSSBHHHHHHHHHHBHBSD.....HDHHHHHHHHHHHXtkvvvvvvvvk.........................",
            ".............................kvvvvvvvvvvkk...WXXXHHHHDBtSDBSBHHHHHBWHHHHHHHSSBHHHHHBDBSt........DDSHWHHHWHWXX.tkkkkkkkk.........................",
            ".............................ktvvvvvvvvvvvD.SXXXHHHHSHBBBSDWHHHHHHBBHHHHHHHHHBSBHHHDDSD............DBWWHSBWXWHBBHWWHH...........................",
            "..............................ktttvvvvvvvvvkBXXHHHHHSHBSBSDDHHHHHHBBHHHHHHHHHHHHHHSDDH...............DB.SHWHHHSHHHHHHH..........................",
            "..............................kttttvvvvvvvvtSHXHHHHHBHBBSD.DHHHHHHHBWHHHHHHHHHHHHHWtB.................DBWHHHHBBHHHHHW...........................",
            "..............................tttttttvvvvvvDtSWHHHHHHHBSS.DDHHHHHHHBHHHHHHHHHHHHHHHDS.................tDHHHHHBBHHHHHH...........................",
            "...............................kktttttvvvvkk.HHHHHSBWHBDD..BHHHHHHHHHHHHHHHBHHHHHHHHS..................tSSHBBBHHHHHB............................",
            "...............................ttvtttttttvDSXXBHHHHBHBDt....DHHHHHHHHHHHHHHHHHHHHHHkS...................HBBHHWHHHHDB............................",
            ".................................vtttttttkSWXXBHHHHHHDt.....kHSHHHHHBHHHHHHBHHHHHBSDt.....................HBHHHHHBSt............................",
            ".................................ktttttvkkHHWXWWHBHHHD......ktBHHHHHSHHHHHHBHHHHtSkkD......................DSWWWBS..............................",
            "..................................kvkkkkDHHHHHWSBHHHB.......kktttHSHSHHSHHBHHtkkkkkkt........................DDDDS..............................",
            "...................................kkkWWWHHHHHHSBBBHH.......kvkkkkkkktkkkkkkkvkkkkkkt...........................................................",
            "....................................k.WWHHHHHHHHHHBD........kvtttttttttvtvvkvvvvkkkkt...........................................................",
            ".....................................SHHHHHHHHHHHHBt........kvttttttvtvvvvvvvvkvkkkkD...........................................................",
            "......................................BBHHHHHHHHHB..........Dkttttttvvvvvvvvvvkkkkkkt...........................................................",
            "......................................t..BWHHHHBHS..........DDtttkktvvvkkkkvDtDtSStBt...........................................................",
            ".........................................H.BSBD..H..........DtHBBttttttttttSBHBHHHBBBt..........................................................",
            "...........................................DDDD.............DHHHHWWWHHHHHHHBHHHHHHSBSD..........................................................",
            "...........................................................DtHHHHHHHHHHHHHHHHHHHHHHHWSt.........................................................",
            ".........................................................DSHHHSHHHHHHHHHHHHHHHHSBBHWHSD.........................................................",
            ".....................................................DDSBHWHHHSWHHHHHHHHHHHBHHHWHHBHHHB.........................................................",
            "...................................................HSDBBHHHHHHSHHHHHHHHHHHHBHHHHHHBHHHHH........................................................",
            "..................................................HBHHHHHHHHHHHBHHHHHHHHHHHHHHHHWWWHBHWB........................................................",
            ".................................................HHHHHHHHHHHHHHSHHHHHHHHHHBBHHHXXXXSBHXXBH......................................................",
            "...............................................BHSHHHBBHHHHHHHHHHHHHHHHHHHBBBHWXXXXWHBXXWWW.....................................................",
            "..............................................HDDWHWHSSHHHHHHHHHHBHHHHHHWSBHBHXXXXXXWSXXXXWB....................................................",
            "..............................................H.XXXSSHHHHHHBHHHHHDHHHHHHHHHHBHXXXXXXWHXXXXXSB...................................................",
            ".............................................D.XXWXXXHHHHHBHHHHHHSBHHHHHHHDHBBXXXXXXWWXXXXXXH...................................................",
            "............................................D.HHHXXXXHHHHBHHHHHHHtDHHHHHHHDHWXHXWXXXXXXXXXXXWS..................................................",
            "...........................................tDHWWXXXXXHHBHHHHHHHHHDDBBHWHHDHHHXWHXXXXXXWXXXXXWS..................................................",
            "...........................................DWXXXXXXXXHHDWHHHHHHSSSSDDBDSBDSWHWXWHXXXXXHXXXXXXHH.................................................",
            "..........................................tHXXXXXXXXWHBSHHHHHBBBBHtDD...DDDDHHXXXWXXXXBXXXXXXXD.................................................",
            "..........................................BXXXXXXXXWHHSWHHHHHHHHHHBB....ttDSSHXXXXWXWXSXXXXXXXWH................................................",
            "..........................................WXXXXXXXXXBBtHHHHHHHWHHtDD......DDDWXXXXXWHHB.XXXXXXXD................................................",
            ".........................................HXXXXXXXXWHBBHHHHHSWWHHHtD........DBBHXXXXXXXHBXXXXXXXS................................................",
            ".......................................SXXHXXXXXXHHHtBWHHHHHHHWSS...........DBHHXXXXXXXHBBXXXXXHDS..............................................",
            "......................................SXXXXBXXXHHHHBDWHHHHHHWWDDD............DHHHHXXXXXXHHBHXXXHDS..............................................",
            ".....................................HHXXXWSXHHHWHHDBWBHHHHBSD...............DBHHHWXXXXXWXHWHHWHDS..............................................",
            ".....................................BWXXXXDWHHBBDDHHSHBBSS...................DBHHHWXXXXXWXXHHSBSB..............................................",
            ".....................................DHWXXXHDSDDDBBHDDSDD......................DBHHHWWXXXSHXXXHHHBDt............................................",
            ".....................................DHHHWHHDBBBBHHSD...........................DDBHHHWHXXHWXXXXWWSBHH..........................................",
            ".....................................DHHHHHHBHHWWHDDD...........................DDBHHHHHXXHXXXXXXWBHSB..........................................",
            ".....................................DDWHHHHBHHHHtDD..............................DSHHHHHHHXXXXWHHSBHHHH........................................",
            ".....................................DDWHHHHBHHHHDtD................................DSWWHHHDXXWHHHHHXXXWSH......................................",
            ".....................................DBHHHHHHHHSHWHBD.................................DSHHttHXHHHHWSBHXXXWB.....................................",
            ".....................................DHSBHHHHHSHHHHBD...................................DDDDDWHHHHHHBHHXXXWB....................................",
            ".....................................DWSBHHHHHHHHHHHB...................................W..DDSHHHHHHBHHHWHXW....................................",
            ".....................................DHBBHHHHHHHHHHHB......................................DDtDBBHWWHHHHHHWWW...................................",
            ".....................................DHBBHHHHHHHHHHHB.......................................tDBHDDSSBBHHHHHHWB..................................",
            ".....................................kHBBHHHHHHHHHHHB........................................DWHBBBBHHBHHHHWHBB.................................",
            ".....................................ktBHHHHHHHHHHHHS........................................DHHHWWHHHHHHHHHW.D.................................",
            "....................................kvD..HHtHHHHHHHHD........................................D.HHHHHHHHBHHHHH.kk................................",
            "....................................ktkkktkkkttHDD.tD.........................................SHHHHHHHHBHWHHtkvk................................",
            "....................................kttttttvvkkkkkkkk.........................................DWHHHHHHHHSBHtkvtkkt..............................",
            "....................................kttttttttvvkkvkkk..........................................BHHHHHHHHSBkttttkk...............................",
            "....................................kvtttttttvvkvvvkk..........................................DHHHHHHHkDvttttttkt..............................",
            "....................................kvtttvvvvvvvvvvk............................................DSHBSkDkvvvtttttvvt.............................",
            "....................................kktttvvvvvvvvvkD.............................................tDDkkkvvvvvtttttttt............................",
            "....................................kvtttvvvvkvvvvkk..............................................kvvkvvvvvvvvttttk.............................",
            "....................................kvtttvvvvkvvvk................................................kvkvvvvvvvvvvtttkt............................",
            "....................................DkttvvvvvvvvvD.................................................kvvvvvvvvvvvvttkv............................",
            ".....................................kvttvvvvvkvvD..................................................kvvvvvvvvvvvvttvt...........................",
            ".....................................kvttvvvvvvvk....................................................kkvvvvvvvvvvtttt...........................",
            ".....................................kvttvvvvvvkt......................................................kvvvvvvvvvvtttt..........................",
            ".....................................kvttvvvvkvk.........................................................kkvvvvvvvtttt..........................",
            ".....................................kvttvvvvkk............................................................tkvvvvvvtttt.........................",
            ".....................................kvtvvvvvvkk............................................................kkvvvvvttDk.........................",
            ".....................................kvtvvvvvvk..............................................................kkvvvvvttk.........................",
            ".....................................kvvvvkvvkk...............................................................kvvvvvttkt........................",
            ".....................................kvvvvkkkkkk...............................................................ktvvvvkkkv.......................",
            "....................................kkkvvvkkkkkDD..............................................................ktvvvvkkvD.......................",
            "...................................Dkvvvvvkkkkvkk...............................................................kkkvvvtvk.......................",
            "...............................Dkktkvvvvvvvkvvvk................................................................kkvvvtttvDt.....................",
            "............................SDtkvvtttvvvvvvvvvvkvt..............................................................kkvvkvtttkt.....................",
            "............................kkkkvvvttvvvvvvvvvvkkD..............................................................kkvvkvvttkt.....................",
            ".........................kktvtttttvvvvvvvvvvvvvvv...............................................................kvvvvvvttvvS....................",
            "........................vtttttttvvvvvvvvvvvvvvvvkD.............................................................kvvvvvvvvtttk....................",
            "......................kktttttvvvvvvvvvvvvvvvvvvkkk.............................................................kvvvvvvvvtttvt...................",
            "......................kkktttvvvvvvvvvvvvvvvvvkkkk.............................................................Dvkvvvvvvvttttt...................",
            ".......................kkkkvvvvvvvkkkkkkkkkkk.................................................................kvvvvvvvkkkvvkkt..................",
            ".........................kkkkkkkkkk..........................................................................Skvvvvvvvvtttttkt..................",
            ".............................................................................................................kvvvvtttttttttvkt..................",
            ".............................................................................................................kvvvvttttttvtvvkt..................",
            ".............................................................................................................kkvvvvvvvvvkvvkkS..................",
            "..............................................................................................................kkvvvvvvvvvkvk....................",
            "................................................................................................................kkkkkkk.kk......................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
            "................................................................................................................................................",
        ]),
        // No eye boxes, and he is the one where that was a decision rather
        // than a shape. Everybody else on this shelf is masked, visored or
        // drawn in profile; his face is a face, with eyes in it. The app's
        // pair would still be painted *over* the ones the artist drew, on a
        // head twenty-two cells tall, and the shelf's answer is already
        // there: with no boxes the blink puts the tell out instead. His
        // badge going dark is a better-read blink than two cells of pupil.
        eyes: [], eyeSize: 2, eyeInk: .light,
        sweep: .radiate,
        // The sheet's own six blues, untouched. He is the first figure here
        // that needed no lift at the bottom — see `REED_RAMP` in
        // `Scripts/trace.py` — because his deepest tone is a saturated navy
        // rather than a near-neutral, and holds its hue against the drawer's
        // material where Thor's and Iron Man's greyed out.
        ramp: ChassisRamp(deep: RGB(0.024, 0.098, 0.416),
                          shade: RGB(0.082, 0.227, 0.553),
                          mid: RGB(0.090, 0.282, 0.639),
                          base: RGB(0.129, 0.380, 0.780),
                          light: RGB(0.169, 0.455, 0.902),
                          spec: RGB(0.188, 0.490, 0.980)),
        // 60, the shelf's number, and the easiest fit it has had. His whole
        // tell is 111 cells on rows 36 to 46 — a badge in the middle of his
        // chest, well inside the crop, with nothing out at a fist or under a
        // boot to trade away. Thor loses Mjolnir to this crop and Iron Man
        // had to light his reactor to survive it; Reed just wears his.
        headRows: 60,
        // Startled burns hotter rather than going white. See `Mascot.flare`.
        flare: .accent, cohort: .marvel, bobScale: 1,
        mirrored: false,
        // Bracketed to what is drawn in those 60 rows, which is the whole
        // width of him: his braced fists put the far one at column 20 and
        // the near one at 125.
        headBox: Mascot.HeadBox(x: 20, width: 106),
        // 96, the shelf's number. His own 106 is what the braced stance
        // costs and is not what the mood mark and the counter chips should
        // be sized from — see the Hulk's note, where this field came from.
        figureWidth: 96,
        // The badge is a drawing, not a lamp. See `Mascot.shadedTell`.
        //
        // A smaller claim than Iron Man's, and still worth making. His
        // emblem is a fill and a rim, and `tellOrigin` is the middle of it,
        // so every cell is the same distance from the front and the
        // assigning passes paint fill and rim the same tone — a flat
        // coloured counter rather than a badge with an edge. Shifted, the
        // rim stays a rung under the fill.
        //
        // The four itself does not need this and deliberately does not have
        // it: it is stamped in `outline`, which is not a tell, so nothing
        // repaints it in any state. That is what makes it legible at badge
        // size — see `EMBLEM` in `Scripts/trace.py`.
        shadedTell: true,
        // The emblem's box, so his four stays a four when the badge's menu
        // turns him round. The only character who needs it, because he is
        // the only one with a numeral printed on him.
        upright: Mascot.Upright(x: 60, y: 36, width: 12, height: 11))
}
