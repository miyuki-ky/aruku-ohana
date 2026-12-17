# あるくお花

歩いた歩数がお水になって、お花が育つiPhoneアプリです。

<p>
<img src="images/grow.png" width="240" alt="つぼみまで育ったバラの画面">
<img src="images/bloom.png" width="240" alt="バラが満開になった画面">
<img src="images/garden.png" width="240" alt="咲いたお花が並ぶ花畑の画面">
</p>

画面の歩数は見本のデータです。

## できること

- ヘルスケアの歩数を自動で読み取ります（Apple Watchの歩数も含みます）
- 歩数がお水としてたまり、「水をあげる」で育ちます
- お花は7種類、それぞれ3色。何色が咲くかは咲いてからのお楽しみです
- 咲いたお花は花畑に並び、図鑑に残ります
- 歩かない日があっても枯れません
- 毎日決まった時刻にお知らせを出せます

## プライバシー

iPhoneアプリは、歩数とお花の記録をiPhoneの中だけに保存します。外部への通信はしません。ヘルスケアへの書き込みもしません。

## 必要なもの

- iOS 17.5以降のiPhone
- MacとXcode 16以降
- Apple Account（無料のもので試せます）

macOS Sequoia 15.8.3のIntel Macで、Xcode 26.3からiOS 27.0.1のiPhone 17に入れて動くことを確認しています。

## iPhoneに入れる

1. `ArukuOhana.xcodeproj` をXcodeで開きます。
2. TARGETSの`ArukuOhana` → Signing & Capabilities で、Teamに自分の名前を選びます。
3. Bundle Identifierの `com.example.arukuohana` を、ほかと重ならない名前に変えます。
4. iPhoneをつなぎ、「設定」→「プライバシーとセキュリティ」→「デベロッパモード」をオンにします。
5. 行き先に自分のiPhoneを選び、▶を押します。
6. 「信頼されていないデベロッパ」と出たら、「設定」→「一般」→「VPNとデバイス管理」で自分のアカウントを信頼します。

無料のApple Accountで入れたアプリは、7日ほどで開けなくなります。アプリを消さずにもう一度▶を押すと、記録を残したまま使えます。

## ブラウザで試す

歩数を手で入力する試作版があります。リンクを開くだけで遊べます。

https://miyuki-ky.github.io/aruku-ohana/

記録はそのブラウザの中だけに残ります。文字の表示にGoogle Fontsを使っています。中身は `docs/index.html` です。

## 中身

| ファイル | 役割 |
|---|---|
| `ArukuOhana/index.html` | 画面、お花の絵、育つ仕組み |
| `ArukuOhana/StepReader.swift` | ヘルスケアから歩数を読む |
| `ArukuOhana/GardenBridge.swift` | 画面とiPhoneの機能をつなぐ |
| `ArukuOhana/GardenStore.swift` | 記録の保存 |
| `ArukuOhana/ReminderScheduler.swift` | 毎日のお知らせ |
| `Config/` | アプリの名前や許可の設定 |

お花の絵は画像ファイルを使わず、コードで描いています。

## 設計ドキュメント

要件定義書・基本設計書・詳細設計書・データ設計書・iOS連携仕様書・テスト仕様書は [`docs/`](docs/README.md) にあります。

## 作り方について

Claude（Anthropic）と相談しながら作りました。
