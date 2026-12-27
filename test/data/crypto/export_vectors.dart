/// Argon2id-Vektoren (Version 1.3, Parallelität 1, 32 Byte) zu #563, erzeugt mit der C-Referenz (`argon2-cffi`, Aufruf
/// `hash_secret_raw(password, salt, t, m, 1, 32, Type.ID, 19)`). Bewusst auch über 256 KiB: `hashlib` rechnete dort bis
/// 2.4.3 im Browser falsch, ohne dass kleine Vektoren es zeigten. Auch `tool/web_selftest.dart` prüft einen davon.
const List<({int m, int t, String password, String salt, String key})> argon2idVectors =
    <({int m, int t, String password, String salt, String key})>[
  (m: 1024, t: 1, password: '85bcdece4da5012cf2d1f011eb5f5d3d74239ad5', salt: '99b2ff9ef4e2e2ea534701dd3014f592', key: '08cea9e0363026c44047220cf68e1e911c19b240420e35c2218f7ecfc07aab99'),
  (m: 1024, t: 3, password: 'a9707974f58d7da77538d1d10603e9899143b65a', salt: 'f200fae8af25cceb0489df70a131e698', key: '7dba67781644dbc4b169f6ee7fcebefc5a3e3e1c35e3f43a49d688fd5c2dd291'),
  (m: 4096, t: 2, password: '3acdc2ad0fd23417ffde56e09937d65e22c55543', salt: '4445d711e048047709519d6b174b48f0', key: 'dc4d5f3dbb1093b2d9cb503b77abd23b54db8397e2f9d43e1e1c8466bf6e6a7f'),
  (m: 16384, t: 1, password: '78fcd52e4223ef8f57999752d2551eaf92b86ec7', salt: '701ea6c3853c10cbabf68a4d725320f4', key: 'b5c278ef9236e2c822844d6ca486bc74b4d5eeb36b2e1390d74443845edfafb1'),
  (m: 19456, t: 2, password: 'a1fa85eca3fd1f9141b3721f291f', salt: 'a2124ccf532d603b5aa94aeab11dcd7b', key: '2570b3c831deaaa7fad7bc85ceceba46ad2742e2a96d41ed0bebbe72f7c7381a'),
  (m: 19456, t: 2, password: '556d6c61757420c3a4c3b6c3bc20c39f20f09f918d2070617373776f7274', salt: '00000000000000000000000000000000', key: '871239dd20addb02a0338317c702bca696b75ee90662a8ebc65741bcfe773df0'),
  (m: 19456, t: 2, password: 'b7faeea302f1130de5be8c97f8b7ba84c19dc28be75d945958039231e5c1c012d7', salt: '57fa60b08320359103ccfc5905571044', key: '5613d5caf0f32862fa87e9e3eaad2900da113a9ea6bcf509e543b3033fd46670'),
  (m: 19456, t: 2, password: '4acb958c935fe22f30228653045a8f76bc897534fa0fed164dfaa60af8490b117e', salt: 'a02a632abfd8334addf47179777870df', key: 'c05a8518a38d1aa0b62bddbb5d6740e8f2d52035993da305fbf30d64a97f168f'),
  (m: 32768, t: 3, password: '02843a55739cfbd693f125742950c67a64a43d6a', salt: 'c5ba150d369c4f9a76acf0108d100697', key: '09a64e9bc3f6019e93e82d5aad2e8303e3537e0c36c5b9208f9a01848cf22b59'),
];
