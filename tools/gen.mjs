// Web版の app から、お題と「正解データ」を取り出す
import {createRequire} from 'module';import fs from 'fs';const pw=createRequire(import.meta.url)('/opt/npm-tools/node_modules/playwright');
const S='/home/claude/senpass/',b=await pw.chromium.launch(),p=await b.newPage();
await p.setContent(fs.readFileSync(S+'site/index.html','utf8').replace(/<script.*<\/script>/,''));await p.evaluate(()=>{window.__TEST__={}});await p.addScriptTag({content:fs.readFileSync(S+'app.test.js','utf8')});
const r=await p.evaluate(()=>{const{WORDS,HIRA,KATA,SAMPLES,pack,squeeze}=window.__TEST__.api;
 let seed=7;const rnd=()=>(seed=(seed*16807)%2147483647)/2147483647,G=[];
 for(let k=0;k<12;k++){let x=rnd()*488,y=rnd()*488;const raw=Array.from({length:[2,5,40,300,900][k%5]},()=>[x=Math.max(0,Math.min(487,x+rnd()*60-30)),y=Math.max(0,Math.min(487,y+rnd()*60-30))].map(v=>Math.round(v*4)/4));
  const d={w:[0,1,73,74,363][k%5],pts:squeeze(raw),ms:900+k*913,rally:1+k,pw:k%2?k*20:null,pt:k%2?[42,3842][k%4>>1]:0,name:['','ゆい','🍣Yui','長い名前でも四十文字までなら自由に書ける🍜'][k%4]};G.push({raw,d,code:pack(d)})}
 return{words:WORDS,H:HIRA.join(''),K:KATA.join(''),samples:SAMPLES.map(s=>({w:s.w,pts:s.pts})),G}});await b.close();
const chunks=[];for(let i=0;i<r.words.length;i+=8)chunks.push('    '+r.words.slice(i,i+8).map(w=>`${w.w}:${w.e}:${w.l}`).join(' '));
fs.writeFileSync('Nolift/Core/Words.swift',`import Foundation

struct Word: Hashable {
    let ja: String
    let en: String
    let level: Int
}

/// リンクは番号でお題を指すので、Web版と同じ並びを守り、足すときは末尾だけ。
enum Words {
    static let hiragana = Array("${r.H}")
    static let katakana = Array("${r.K}")
    static let latin = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")

    static let all: [Word] = table.split(whereSeparator: { $0 == " " || $0 == "\\n" }).map { entry in
        let part = entry.split(separator: ":")
        return Word(ja: String(part[0]), en: String(part[1]), level: Int(part[2]) ?? 0)
    }

    static func text(_ index: Int, _ language: Language) -> String {
        language == .ja ? all[index].ja : all[index].en
    }

    /// きょうのお題。Web版と同じ日に同じものが出る。
    static func daily(on date: Date = Date(), calendar: Calendar = .current) -> Int {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        if let word = newYear[(c.month ?? 0) * 100 + (c.day ?? 0)], let index = all.firstIndex(where: { $0.ja == word }) {
            return index
        }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let midnight = utc.date(from: DateComponents(year: c.year, month: c.month, day: c.day)) ?? date
        return Int((midnight.timeIntervalSince1970 / 86_400).rounded(.down)) * 37 % all.count
    }

    /// 大みそかから7日までは、きょうのお題がお正月になる（月×100+日）。
    private static let newYear = [1231: "カウントダウン", 101: "はつひので", 102: "はつゆめ", 103: "おみくじ", 104: "たこあげ", 105: "ししまい", 106: "かがみもち", 107: "こま"]

    static func choices(excluding seen: [Int]) -> [Int] {
        let today = daily()
        return [today] + (0...2).compactMap { level in
            let pool = all.indices.filter { all[$0].level == level && $0 != today }
            return pool.filter { !seen.contains($0) }.randomElement() ?? pool.randomElement()
        }
    }

    /// 文字タイル。答えの順にとなり合わない並びにする。
    static func tiles(for word: String) -> [String] {
        let letters = Array(word)
        let isHiragana = word.unicodeScalars.contains { (0x3041...0x3093).contains($0.value) }
        let isLatin = word.unicodeScalars.allSatisfy { $0.isASCII }
        let pool = isLatin ? latin : (isHiragana ? hiragana : katakana)
        let size = letters.count > 7 ? 15 : 10
        let extra = pool.filter { !letters.contains($0) }.shuffled().prefix(size - letters.count)
        var tiles = (letters + extra).shuffled()
        var tries = 0
        while String(tiles).contains(word), tries < 50 {
            tiles.shuffle()
            tries += 1
        }
        return tiles.map { String($0) }
    }

    private static let table = """
${chunks.join('\n')}
    """
}
`);
const pt=a=>a.map(q=>`${q[0]},${q[1]}`).join(' ');
fs.writeFileSync('NoliftTests/Golden.swift',`// Web版（nolift.pages.dev）のコードで作った正解データ。tools/gen.mjs で作り直す。
struct Golden {
    let raw: String
    let points: String
    let word: Int
    let milliseconds: Double
    let chain: Int
    let previousWord: Int?
    let previousTime: Int
    let name: String
    let code: String

    static let samples: [(word: Int, points: String)] = [
${r.samples.map(s=>`        (${s.w}, "${pt(s.pts)}")`).join(',\n')}
    ]
    static let all: [Golden] = [
${r.G.map(g=>`        Golden(raw: "${pt(g.raw)}", points: "${pt(g.d.pts)}", word: ${g.d.w}, milliseconds: ${g.d.ms}, chain: ${g.d.rally}, previousWord: ${g.d.pw??'nil'}, previousTime: ${g.d.pt}, name: "${g.d.name}", code: "${g.code}")`).join(',\n')}
    ]
}
`);
console.log(r.words.length,'words',r.G.map(g=>g.code.length));
