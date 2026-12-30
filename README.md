# Nolift for iOS

指をはなしたら、終わり。1本の線で壁をよけて進む、全50ステージのゲームです。

- SwiftUI / iOS 17以上。白黒。9つの言語。
- 記録は端末の中だけ。ランキングだけGame Centerを使います（`app.nolift.stages`：クリア数、`app.nolift.time`：全クリアまでの秒数）。
- `project.yml` からXcodeGenでプロジェクトを作ります。

## コース

`tools/course/` に元のルール（JavaScript）と、人間役に遊ばせて難しさを決めるプログラムがあります。

- `node tools/course/tune.mjs`：コースを選びなおす（`stages.json`）
- `node tools/course/golden.mjs`：答え合わせ用の結果を作る
- `node tools/course/gen.mjs`：Swiftのファイルにする。言葉は `lang.json` を直してからこれを動かす

## 自動テスト

`main` に入るたびにクラウドのMacで動き、元のルールとSwift版の結果が50ステージとも同じかを確かめます。

## TestFlightに送る（Expo）

Macがなくても、WindowsのPowerShellから送れます。

```
npm ci
npx eas-cli@latest login
npx eas-cli@latest init
npx eas-cli@latest build -p ios --profile production --auto-submit
```

手順は `.eas/build/nolift.yml`。React Nativeは使わず、Swiftのままビルドします。CIの `expo` で、署名の直前までを毎回確かめます。

## TestFlightに送る（GitHub Actions）

Actions → TestFlight → Run workflow。次のSecretsが必要です。

| 名前 | 中身 |
| --- | --- |
| `ASC_KEY` | App Store Connect APIキー（.p8）の中身。Admin権限 |
| `ASC_KEY_ID` | キーID |
| `ASC_ISSUER_ID` | Issuer ID |
| `APPLE_TEAM_ID` | チームID |
