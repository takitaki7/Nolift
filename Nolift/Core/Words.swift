import Foundation

struct Word: Hashable {
    let ja: String
    let en: String
    let level: Int
}

/// リンクは番号でお題を指すので、Web版と同じ並びを守り、足すときは末尾だけ。
enum Words {
    static let hiragana = Array("あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわんがぎだでばぶ")
    static let katakana = Array("アイウエオカキクケコサシスセソタチツテトナニネノハヒフヘホマミムメモヤユヨラリルレロワンガギダデバブ")
    static let latin = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")

    static let all: [Word] = table.split(whereSeparator: { $0 == " " || $0 == "\n" }).map { entry in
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
    さかな:FISH:0 かさ:UMBRELLA:0 ねこ:CAT:0 いえ:HOUSE:0 りんご:APPLE:0 くつ:SHOE:0 つき:MOON:0 ふね:BOAT:0
    くも:CLOUD:0 はな:FLOWER:0 へび:SNAKE:0 かぎ:KEY:0 やま:MOUNTAIN:0 ほし:STAR:0 ゆきだるま:SNOWMAN:0 バナナ:BANANA:0
    ハート:HEART:0 コップ:CUP:0 メガネ:GLASSES:0 きのこ:MUSHROOM:0 おにぎり:ONIGIRI:0 ろうそく:CANDLE:0 ヨット:YACHT:0 うさぎ:RABBIT:1
    ぞう:ELEPHANT:1 くじら:WHALE:1 キリン:GIRAFFE:1 ペンギン:PENGUIN:1 かたつむり:SNAIL:1 ひこうき:PLANE:1 じてんしゃ:BIKE:1 でんしゃ:TRAIN:1
    ギター:GUITAR:1 ケーキ:CAKE:1 ラーメン:RAMEN:1 たこやき:TAKOYAKI:1 サンタ:SANTA:1 おばけ:GHOST:1 かに:CRAB:1 とけい:CLOCK:1
    いぬ:DOG:1 ぼうし:HAT:1 てぶくろ:GLOVE:1 マイク:MIC:1 スマホ:PHONE:1 イヤホン:EARBUDS:1 ハンバーガー:BURGER:1 ピアノ:PIANO:1
    ふじさん:FUJI:1 すべりだい:SLIDE:1 サボテン:CACTUS:1 きょうりゅう:DINOSAUR:1 カメラ:CAMERA:1 ねぼう:OVERSLEEP:2 しつれん:BREAKUP:2 かたおもい:CRUSH:2
    たいふう:TYPHOON:2 なつやすみ:SUMMER:2 バズる:VIRAL:2 にどね:SNOOZE:2 くしゃみ:SNEEZE:2 ねぐせ:BEDHEAD:2 じゅうでん:CHARGE:2 ひとめぼれ:SMITTEN:2
    おとしだま:ENVELOPE:2 はつゆめ:DREAM:2 かくれんぼ:HIDING:2 つなひき:TUG:2 バンジー:BUNGEE:2 サウナ:SAUNA:2 ドライヤー:DRYER:2 まよなか:MIDNIGHT:2
    しゅくだい:HOMEWORK:2 ちこく:LATE:2 たいよう:SUN:0 にじ:RAINBOW:0 かみなり:LIGHTNING:0 あめ:RAIN:0 もり:FOREST:0 はっぱ:LEAF:0
    さくら:SAKURA:0 チューリップ:TULIP:0 ひまわり:SUNFLOWER:0 かえる:FROG:0 とり:BIRD:0 ひよこ:CHICK:0 にわとり:CHICKEN:0 あひる:DUCK:0
    ちょうちょ:BUTTERFLY:0 はち:BEE:0 てんとうむし:LADYBUG:0 クモ:SPIDER:0 たこ:OCTOPUS:0 いか:SQUID:0 かめ:TURTLE:0 さめ:SHARK:0
    イルカ:DOLPHIN:0 ぶた:PIG:0 うし:COW:0 うま:HORSE:0 ひつじ:SHEEP:0 くま:BEAR:0 パンダ:PANDA:0 コアラ:KOALA:0
    ライオン:LION:0 きつね:FOX:0 さる:MONKEY:0 ねずみ:MOUSE:0 みかん:ORANGE:0 ぶどう:GRAPES:0 いちご:BERRY:0 メロン:MELON:0
    もも:PEACH:0 レモン:LEMON:0 さくらんぼ:CHERRY:0 パイナップル:PINEAPPLE:0 にんじん:CARROT:0 なす:EGGPLANT:0 トマト:TOMATO:0 とうもろこし:CORN:0
    たまご:EGG:0 パン:BREAD:0 ピザ:PIZZA:0 アイス:ICECREAM:0 ドーナツ:DONUT:0 クッキー:COOKIE:0 キャンディ:CANDY:0 プリン:PUDDING:0
    チーズ:CHEESE:0 いす:CHAIR:0 つくえ:DESK:0 ベッド:BED:0 ドア:DOOR:0 まど:WINDOW:0 でんきゅう:LIGHTBULB:0 えんぴつ:PENCIL:0
    ほん:BOOK:0 はさみ:SCISSORS:0 ボール:BALL:0 ふうせん:BALLOON:0 くるま:CAR:0 バス:BUS:0 トラック:TRUCK:0 ロケット:ROCKET:0
    ゆびわ:RING:0 ネクタイ:NECKTIE:0 くつした:SOCK:0 シャツ:SHIRT:0 ズボン:PANTS:0 リボン:RIBBON:0 かがみ:MIRROR:0 あし:FOOT:0
    みみ:EAR:0 くち:MOUTH:0 ひげ:MUSTACHE:0 ほね:BONE:0 スプーン:SPOON:0 フォーク:FORK:0 なべ:POT:0 フライパン:PAN:0
    ポット:KETTLE:0 はし:BRIDGE:0 カンガルー:KANGAROO:1 らくだ:CAMEL:1 しまうま:ZEBRA:1 カバ:HIPPO:1 サイ:RHINO:1 わに:CROCODILE:1
    フクロウ:OWL:1 はくちょう:SWAN:1 フラミンゴ:FLAMINGO:1 くじゃく:PEACOCK:1 ハムスター:HAMSTER:1 ハリネズミ:HEDGEHOG:1 りす:SQUIRREL:1 コウモリ:BAT:1
    クラゲ:JELLYFISH:1 えび:SHRIMP:1 ひとで:STARFISH:1 カマキリ:MANTIS:1 せみ:CICADA:1 とんぼ:DRAGONFLY:1 すし:SUSHI:1 うどん:UDON:1
    カレー:CURRY:1 ぎょうざ:GYOZA:1 えだまめ:EDAMAME:1 やきとり:YAKITORI:1 ポテト:FRIES:1 ホットドッグ:HOTDOG:1 タコス:TACOS:1 パフェ:PARFAIT:1
    クレープ:CREPE:1 タピオカ:BOBA:1 コーヒー:COFFEE:1 ジュース:JUICE:1 ポップコーン:POPCORN:1 サンドイッチ:SANDWICH:1 パンケーキ:PANCAKE:1 たいやき:TAIYAKI:1
    だんご:DANGO:1 おでん:ODEN:1 せんぷうき:FAN:1 れいぞうこ:FRIDGE:1 せんたくき:WASHER:1 そうじき:VACUUM:1 テレビ:TV:1 パソコン:COMPUTER:1
    キーボード:KEYBOARD:1 ゲーム:GAME:1 ロボット:ROBOT:1 ドローン:DRONE:1 うちゅうじん:ALIEN:1 ユーフォー:UFO:1 ふうしゃ:WINDMILL:1 おしろ:CASTLE:1
    タワー:TOWER:1 ピラミッド:PYRAMID:1 ブランコ:SWING:1 バイク:MOTORBIKE:1 せんすいかん:SUBMARINE:1 スケボー:SKATE:1 サーフィン:SURFING:1 スキー:SKI:1
    サッカー:SOCCER:1 やきゅう:BASEBALL:1 テニス:TENNIS:1 バスケ:HOOPS:1 ボウリング:BOWLING:1 つり:FISHING:1 ゴルフ:GOLF:1 ダンス:DANCE:1
    ドラム:DRUM:1 トランペット:TRUMPET:1 バイオリン:VIOLIN:1 ヘッドホン:HEADPHONE:1 スピーカー:SPEAKER:1 サングラス:SHADES:1 ネックレス:NECKLACE:1 うでどけい:WATCH:1
    リュック:BACKPACK:1 さいふ:WALLET:1 ハイヒール:HEELS:1 ブーツ:BOOTS:1 マフラー:SCARF:1 ドレス:DRESS:1 きもの:KIMONO:1 おうかん:CROWN:1
    まほうつかい:WIZARD:1 まじょ:WITCH:1 にんじゃ:NINJA:1 さむらい:SAMURAI:1 にんぎょ:MERMAID:1 ドラゴン:DRAGON:1 ユニコーン:UNICORN:1 てんし:ANGEL:1
    あくま:DEVIL:1 ゾンビ:ZOMBIE:1 ドクロ:SKULL:1 けん:SWORD:1 たからばこ:TREASURE:1 ダイヤ:DIAMOND:1 サイコロ:DICE:1 トランプ:CARDS:1
    パズル:PUZZLE:1 はなび:FIREWORKS:1 ちょうちん:LANTERN:1 とりい:TORII:1 だるま:DARUMA:1 プレゼント:GIFT:1 クリスマス:CHRISTMAS:1 かぼちゃ:PUMPKIN:1
    てがみ:LETTER:1 カレンダー:CALENDAR:1 ほうき:BROOM:1 バケツ:BUCKET:1 じしゃく:MAGNET:1 でんち:BATTERY:1 しんごう:SIGNAL:1 ちず:MAP:1
    コンパス:COMPASS:1 テント:TENT:1 たきび:CAMPFIRE:1 しま:ISLAND:1 かざん:VOLCANO:1 たき:WATERFALL:1 なみ:WAVE:1 ちきゅう:EARTH:1
    どせい:SATURN:1 りゅうせい:METEOR:1 あくび:YAWN:2 いびき:SNORE:2 きんにく:MUSCLE:2 ジム:GYM:2 ウインク:WINK:2 なみだ:TEAR:2
    えがお:SMILE:2 いかり:ANGER:2 キス:KISS:2 けっこん:WEDDING:2 プロポーズ:PROPOSAL:2 デート:DATE:2 むしば:CAVITY:2 ちゅうしゃ:INJECTION:2
    ほうたい:BANDAGE:2 よふかし:NIGHTOWL:2 おしゃべり:CHAT:2 ひみつ:SECRET:2 うわさ:GOSSIP:2 テスト:EXAM:2 ゆうしょう:VICTORY:2 メダル:MEDAL:2
    トロフィー:TROPHY:2 おうえん:CHEER:2 ライブ:CONCERT:2 カラオケ:KARAOKE:2 おしかつ:FANDOM:2 じどり:SELFIE:2 どうが:VIDEO:2 はいしん:STREAM:2
    ハッシュタグ:HASHTAG:2 フォロー:FOLLOW:2 ブロック:BLOCK:2 つうち:ALERT:2 きどく:SEEN:2 パスワード:PASSWORD:2 ワイファイ:WIFI:2 アプリ:APP:2
    バグ:BUG:2 ハッカー:HACKER:2 まいご:LOST:2 ていでん:BLACKOUT:2 はなみ:HANAMI:2 おんせん:ONSEN:2 キャンプ:CAMPING:2 たび:JOURNEY:2
    パスポート:PASSPORT:2 ざんぎょう:OVERTIME:2 バイト:JOB:2 めんせつ:INTERVIEW:2 せいふく:UNIFORM:2 ぶかつ:CLUB:2 じゅぎょう:CLASS:2 じゃんけん:JANKEN:2
    おにごっこ:TAG:2 なわとび:JUMPROPE:2 さかだち:HANDSTAND:2 ジャンプ:JUMP:2 マラソン:MARATHON:2 すもう:SUMO:2 からて:KARATE:2 ヨガ:YOGA:2
    おとしあな:TRAP:2 どろぼう:THIEF:2 けいさつ:POLICE:2 たんてい:DETECTIVE:2 いたずら:PRANK:2 びっくり:SURPRISE:2 ゆうやけ:SUNSET:2 オーロラ:AURORA:2
    のろい:CURSE:2 うんめい:FATE:2 ラッキー:LUCKY:2 おかねもち:RICH:2 はつひので:SUNRISE:0 かがみもち:MOCHI:0 かどまつ:KADOMATSU:0 たこあげ:KITE:0
    おみくじ:FORTUNE:0 こま:TOP:0 おせち:OSECHI:1 おぞうに:OZONI:1 ししまい:LIONDANCE:1 かるた:KARUTA:1 じょやのかね:BELL:1 カウントダウン:COUNTDOWN:2
    はつもうで:SHRINE:2
    """
}
