# Nolift for iOS

指を離したら終わりの、一筆書きお絵かきクイズ。Web版（https://nolift.pages.dev）と同じリンクで遊べます。

- SwiftUI / iOS 17以上。iOS 26ではLiquid Glassになります。
- サーバーなし。集める情報もありません。記録は端末の中だけに残ります。
- `project.yml` からXcodeGenでプロジェクトを作ります。

## 自動テスト（Build and test）

`main` に入るたびにクラウドのMacで動きます。Web版との互換、壊れたリンク、描く→送る→当てる→返すの通し操作を確かめ、各画面の写真を成果物 `result` に残します。

## TestFlightに送る（TestFlight）

Actions → TestFlight → Run workflow。次のSecretsが必要です。

| 名前 | 中身 |
| --- | --- |
| `ASC_KEY_BASE64` | App Store Connect APIキー（.p8）をbase64にしたもの |
| `ASC_KEY_ID` | キーID |
| `ASC_ISSUER_ID` | Issuer ID |
| `APPLE_TEAM_ID` | チームID |

お題を足すときは、Web版の末尾に足してから `Words.swift` にも同じ順で足します。途中に入れると、古いリンクの答えが変わります。
