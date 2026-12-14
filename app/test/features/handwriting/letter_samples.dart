import 'dart:ui';

typedef Writing = List<List<Offset>>;

const oval = [
  Offset(151, 70),
  Offset(108, 77),
  Offset(77, 105),
  Offset(62, 146),
  Offset(60, 192),
  Offset(72, 238),
  Offset(101, 274),
  Offset(141, 288),
  Offset(184, 281),
  Offset(218, 250),
  Offset(235, 207),
  Offset(237, 159),
  Offset(224, 113),
  Offset(197, 83),
  Offset(158, 70),
];
const tail = [Offset(164, 215), Offset(206, 258), Offset(252, 307)];
const ess = [
  Offset(191, 149),
  Offset(190, 138),
  Offset(177, 128),
  Offset(156, 119),
  Offset(136, 115),
  Offset(107, 115),
  Offset(99, 122),
  Offset(98, 154),
  Offset(108, 182),
  Offset(119, 196),
  Offset(137, 202),
  Offset(173, 203),
  Offset(192, 211),
  Offset(208, 230),
  Offset(218, 256),
  Offset(217, 273),
  Offset(203, 293),
  Offset(180, 306),
  Offset(154, 313),
  Offset(137, 312),
  Offset(115, 297),
  Offset(100, 268),
];
const cross = [
  [Offset(55, 87), Offset(138, 190), Offset(246, 310)],
  [Offset(241, 96), Offset(156, 199), Offset(61, 298)],
];
const bar = [Offset(46, 195), Offset(252, 195)];
const upright = [Offset(148, 82), Offset(148, 312)];
const arch = [
  [Offset(66, 64), Offset(65, 185), Offset(67, 298)],
  [
    Offset(65, 188),
    Offset(80, 146),
    Offset(109, 119),
    Offset(145, 110),
    Offset(185, 114),
    Offset(218, 137),
    Offset(230, 178),
    Offset(231, 298)
  ],
];
Writing reflected(Writing strokes) => [
      for (final path in strokes)
        [for (final p in path) Offset(300 - p.dx, p.dy)]
    ];
final samples = <String, (Writing, Writing)>{
  'Q': (const [oval, tail], reflected([oval, tail])),
  'S': (const [ess], reflected([ess])),
  'X': (cross, [...cross, bar, upright]),
  'n': (arch, reflected(arch)),
  'x': (cross, [...cross, bar, upright]),
};
