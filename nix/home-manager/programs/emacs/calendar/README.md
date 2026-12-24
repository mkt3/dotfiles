# Google Calendar の予定を Org Agenda に取り込む

仕事用と自宅用で Google Apps Script のプロジェクトを分け、同じ [Code.gs](Code.gs) を使う。
スクリプトは過去7日から1年先までの予定を取得し、内容が変わったファイルだけを更新する。

| 環境 | Google カレンダー | 出力ファイル | Mac または NixOS への取り込み |
| --- | --- | --- | --- |
| macOS | 仕事用アカウントのメイン | `Work.org` | Google Drive の同期 |
| NixOS | 個人アカウントのメイン | `Personal.org` | `gdrive` でダウンロード |
| NixOS | 個人アカウントから参照できる家族用 | `Home.org` | `gdrive` でダウンロード |

仕事用では「自宅」「オフィス」を除外する。
家族用の予定名には `[家族]` が付く。
個人用と家族用ではイベント ID の先頭にそれぞれ `Personal/` と `Home/` を付けて区別する。

## Google Drive の保存先を用意する

macOS では `~/GoogleDrive/local_data_dir/orgnotes/gtd/` に同期するフォルダを使う。
NixOS では個人の Google Drive に出力専用フォルダを用意する。
フォルダの URL で `/folders/` の直後からクエリ文字列の手前までがフォルダ ID になる。

**自宅用の出力フォルダは個人用と家族用の両方の予定を含む。**
家族とカレンダーを共有していても、出力フォルダを共有する必要はない。
Drive と Nextcloud の共有範囲を確認し、実際の ID、予定ファイル、認証情報は Git に含めない。

## Apps Script を設定する

1. 対象の Google アカウントで [Apps Script](https://script.google.com/) の新規プロジェクトを作成する。
2. 「プロジェクトの設定」でタイムゾーンを端末と合わせる。日本時間なら `Asia/Tokyo` を選ぶ。
3. 同じ画面の「スクリプト プロパティ」に、下表から対象環境の行だけを追加する。
4. エディタの「サービス」の「＋」から Google Calendar API（v3、識別子 `Calendar`）を追加する。標準の Google Cloud プロジェクトを関連付けている場合は、[高度なサービスの設定](https://developers.google.com/apps-script/guides/services/advanced)に従って Cloud 側でも API を有効にする。
5. [Code.gs](Code.gs) を貼り付けて保存し、`previewEvents` を手動実行する。要求された権限を確認して承認する。Drive には書き込まず、実行ログに各ファイルの予定数、キャンセル数、処理予定（`create`、`update`、`unchanged`）を表示する。
6. 自宅用では `Personal.org` と `Home.org` の両方が表示されることを確認する。旧ジョブが稼働中なら、旧同期フォルダの外に非共有のテスト用フォルダを作り、`HOME_FOLDER_ID` に指定する。`getEvents` を手動実行して出力内容を確認する。
7. 旧ジョブと同じファイルを更新しないことを確認してから、「トリガーを追加」で実行する関数に `getEvents` を指定し、時間主導型の分ベースのタイマーを設定する。自宅用は30分おきにする。

| 環境 | プロパティ | 値 |
| --- | --- | --- |
| 仕事用 | `WORK_FOLDER_ID` | 仕事用の保存先フォルダ ID |
| 自宅用 | `HOME_FOLDER_ID` | 個人の Drive の保存先フォルダ ID |
| 自宅用 | `FAMILY_CALENDAR_ID` | Google カレンダーの設定で家族用カレンダーを選び、「カレンダーの統合」で確認したカレンダー ID |

[スクリプト プロパティ](https://developers.google.com/apps-script/guides/properties) は同じスクリプトのユーザー間で共有される。
[インストール型トリガー](https://developers.google.com/apps-script/guides/triggers/installable) は作成者のアカウントで実行される。

## NixOS でダウンロードを設定する

dotfiles のルートで `make apply` を実行する。
[gdrive の認証手順](https://github.com/glotlabs/gdrive#add-google-account-to-gdrive)に従い、`gdrive account add` で個人アカウントを登録する。
Google Drive をマウントする必要はない。

Drive 上の各ファイルの共有リンクで `/d/` と次の `/` の間にある**ファイル ID** を確認する。
下記の値をそれぞれ実際のファイル ID に置き換え、端末で実行する。

```bash
config="${XDG_CONFIG_HOME:-$HOME/.config}/org-calendar"
mkdir -p "$config"
printf '%s\n' 'Personal.orgのファイルID' > "$config/Personal.id"
printf '%s\n' 'Home.orgのファイルID' > "$config/Home.id"
bash ~/.config/emacs/calendar/download.sh ~/Nextcloud/orgnotes/gtd
```

GUI 版の Emacs を再起動すると、[download.sh](download.sh) が起動時と10分ごとに2ファイルを取得する。
両方の取得と形式の確認が済んでから、内容が変わったファイルを置き換える。
取得に成功すると Emacs がすぐに変更を確認し、変更があれば再読み込みする。
ローカルの変更は NixOS では5分ごと、macOS では1分ごとにも確認する。
出力ファイルを Drive 上で削除して作り直した場合は、対応するファイル ID を更新する。

## Emacs で動作を確認する

macOS でも初回は dotfiles のルートで `make apply` を実行し、GUI 版の Emacs を再起動する。
各ファイルの先頭に `#+GCAL_VERSION: 1` があり、各予定に `GCAL_ID` と `GCAL_UPDATED` があることを確認する。

`M-x my:gcal-refresh` でローカルのファイルを読み直せる。
[同期処理](../org-calendar-sync.el) は当日開始の予定を `orgnotes/roam/daily_notes/YYYY-MM.org` の当日見出しにある `Tasks` に取り込む。
手書きのメモは daily note や移動先の project に残す。
Swift の最前面通知は macOS でのみ動作する。
