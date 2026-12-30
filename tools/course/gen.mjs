// コース・翻訳・テストの答えを、Swiftのファイルにする： node tools/course/gen.mjs
import fs from 'fs';
const at = f => new URL(f, import.meta.url), read = f => JSON.parse(fs.readFileSync(at(f), 'utf8'));
const S = read('stages.json'), L = read('lang.json'), G = read('golden.json');
fs.writeFileSync(at('../../Nolift/Core/Stages.swift'), `// tools/course/gen.mjs が作るファイル。手で直さない。
/// 50ステージの道（種と、むずかしさ）。人間役に何百回も遊ばせて選んだ。
let stageTable: [(seed: Int32, hard: Double)] = [
${S.map(s => `    (${s[0]}, ${s[1]})`).join(',\n')}
]
`);
fs.writeFileSync(at('../../Nolift/Core/Texts.swift'), `// tools/course/gen.mjs が作るファイル。直すときは tools/course/lang.json のほうを直す。
let textTable = #"""
${JSON.stringify(L)}
"""#
`);
fs.writeFileSync(at('../../NoliftTests/Golden.swift'), `// tools/course/gen.mjs が作るファイル。デモ（JavaScript）で同じ動きをさせた時の答え。
let golden: [(rows: Int, sum: Double, goal: Double, dots: Double, steps: Int, clear: Bool, x: Double, got: Int, near: Int)] = [
${G.map(g => `    (${g[0]}, ${g[1]}, ${g[2]}, ${g[3]}, ${g[4]}, ${!!g[5]}, ${g[6]}, ${g[7]}, ${g[8]})`).join(',\n')}
]
`);
