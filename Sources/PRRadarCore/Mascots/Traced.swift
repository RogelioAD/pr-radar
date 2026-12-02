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

}
