# esoccer

eサッカーの試合結果を検索したり、選手ごとの勝敗や得失点を集計したりするRuby on Railsのアプリです。試合結果と大会の順位をCSVから取り込んで表示します。

## 機能

- **試合結果一覧**（`/results/search`）：新しい試合から20件ずつ表示します。選手名とチーム名で検索でき、プレイヤー1とプレイヤー2のどちら側に出ている試合も検索にかかります。
- **選手名鑑**（`/players`）：選手の画像を並べ、選手ごとの成績ページへリンクします。
- **選手の成績**（`/players/選手名`）：通算の勝敗、WIN率、Double Chance率（勝ちか引き分けの割合）、1試合あたりの得点と失点を表示します。あわせて、クール（第1〜第3クール）と試合（第1〜第8戦）ごとの成績も表示します。

## 技術スタック

| 分類 | 技術 |
|---|---|
| 言語 | Ruby 4.0 |
| フレームワーク | Rails 8.1 |
| データベース | MySQL 8.4 |
| 検索 | Ransack |
| ページネーション | Kaminari |
| アセット | Sprockets |
| テスト | RSpec, FactoryBot, SimpleCov |
| 静的解析 | RuboCop（rubocop-rails, rubocop-rspec, rubocop-factory_bot）、erb_lint |
| セキュリティ | Brakeman, bundler-audit, CodeQL |
| CI | GitHub Actions |
| 開発環境 | Docker Compose（任意） |

## セットアップ

### 前提条件

- Ruby 4.0.10（`.ruby-version`で指定しています。rbenvなどで入れてください）
- MySQL 8.4

### DBへの接続

`config/database.yml`は、ユーザー`root`、パスワードなしで、socket（`/tmp/mysql.sock`）を使って接続する設定です。HomebrewでインストールしたMySQLなら、この設定のまま接続できます。

ホストだけを変えるときは、環境変数`DB_HOST`を使います。ホストが`localhost`のときだけsocketを使い、それ以外のホストにはTCPで接続します。

```bash
export DB_HOST=127.0.0.1
```

パスワードも設定している場合は、環境変数`DATABASE_URL`で接続先を上書きします。DB名を省くと、`config/database.yml`にある環境ごとのDB名（`esoccer_development`、`esoccer_test`）が使われます。

```bash
export DATABASE_URL=mysql2://root:password@127.0.0.1:3306
```

- ホストを`localhost`にするとsocketで接続しにいくので、TCPで接続するときは`127.0.0.1`を指定してください。
- `DATABASE_URL`を設定していると、下の`bin/rails db:setup`でテスト用のDBが作られません。テストの前に`bin/rails db:test:prepare`を実行してください。

### インストールと起動

```bash
git clone https://github.com/tsk-brc/esoccer.git
cd esoccer
bundle install
bin/rails db:setup
bin/rails server
```

<http://localhost:6005>を開くと、トップページが表示されます。下の手順でデータを取り込むまでは、試合結果一覧は空です。選手名鑑には、`app/assets/images/`に画像を置いた選手が並びます。

`bin/rails db:setup`は、開発用とテスト用のDBを作り、テーブルを作成します。テーブルを作り直すので、データを取り込んだ後に実行すると、取り込んだデータが消えます。2回目以降にスキーマを更新するときは、`bin/rails db:migrate`を使ってください。

### Dockerで起動する

RubyやMySQLを手元に入れなくても、Docker（Docker Compose）があれば起動できます。

```bash
docker compose up
```

初回は、イメージのビルドと、開発用とテスト用のDBの作成まで自動で行います。起動したら<http://localhost:6005>を開きます。

初回は、ブラウザで開けるようになるまで、下の`docker compose run`を実行しないでください。どちらのコンテナも起動時にDBを用意するので、空のDBに同時にテーブルを作ろうとして、片方が失敗します。

テストやRailsのコマンドは、`web`コンテナで実行します。

| コマンド | 内容 |
|---|---|
| `docker compose run --rm web rspec` | 全テストを実行 |
| `docker compose run --rm web bin/ci` | CIと同じチェック |
| `docker compose run --rm web bin/rails console` | Railsコンソール |

データの取り込みも`web`コンテナで実行します。ソースコードと一緒に`db/csv/`と`app/assets/images/`もコンテナと共有しているので、手元に置いたCSVと画像がそのまま使えます。下の「取り込みの手順」と同じループを、1つのコンテナの中で実行します。

```bash
docker compose run --rm web bash -c 'for f in db/csv/tournaments/*.csv; do basename "$f" .csv | bin/rails import:tournaments_data; done; for f in db/csv/matches/*.csv; do basename "$f" .csv | bin/rails import:result_data && bin/rails insert:season_number; done'
```

1日分だけ取り込むときは、日付をパイプで渡します。

```bash
echo 20220101 | docker compose run --rm -T web bin/rails import:tournaments_data
echo 20220101 | docker compose run --rm -T web bin/rails import:result_data
docker compose run --rm web bin/rails insert:season_number
```

- ソースコードはコンテナと共有しているので、編集するとそのまま反映されます。
- Gemfileを変えたときは、`docker compose build`でイメージを作り直してください。
- DBを消して作り直すときは、`docker compose down -v`を実行してから起動し直します。
- ポートは、手元で起動したときと同じ6005です。3000番はほかのアプリの既定と重なりやすいため使っていません。手元のサーバーと同時に起動するときは、どちらかのポートを変えてください（手元は`PORT=6006 bin/rails server`のように指定できます）。
- DBのポートは手元のマシンに公開していないので、手元のMySQLともぶつかりません。

## データの取り込み

試合結果と大会の順位のCSV、選手の画像は、リポジトリに含めていません（`.gitignore`で除外しています）。次の場所に置いてから取り込みます。

| データ | 置き場所 | ファイル名 |
|---|---|---|
| 試合結果 | `db/csv/matches/` | `YYYYMMDD.csv`（1日分で1ファイル） |
| 大会の順位 | `db/csv/tournaments/` | `YYYYMMDD.csv`（1日分で1ファイル） |
| 選手の画像 | `app/assets/images/` | `選手名.png` |

### CSVの形式

試合結果は、1行が1試合です。

```csv
match_date,player1_name,player2_name,player1_team,player2_team,player1_fulltime_score,player2_fulltime_score,player1_halftime_score,player2_halftime_score
2021/11/01 8:01:00,PlayerA,PlayerB,Belgium,Italy,0,1,0,0
```

`match_date`の時刻は日本時間より7時間遅いので、取り込むときに7時間足して日本時間にします。

大会の順位は、1行が1人の順位です。

```csv
cup_name,season_number,rank,player_name,team_name,wins,draws,losses,got_goals,gave_goals,points
England Cup,22,1,PlayerA,Chelsea,4,1,3,22,14,13
```

大会名・シーズン番号・順位が同じで、選手も成績も違う別の大会の行が、隣り合う日付のファイルにも、1つのファイルの中にもあります。どちらも別の大会として全行を取り込みます。大会が行われた日（ファイル名の日付）は`played_on`として一緒に保存します。

### 取り込みの手順

取り込みのrakeタスクは、取り込む日付を標準入力から読みます。次の2つを、この順に実行してください。

1. 大会の順位を取り込みます。

   ```bash
   for f in db/csv/tournaments/*.csv; do basename "$f" .csv | bin/rails import:tournaments_data; done
   ```

2. 試合結果を1日分ずつ取り込み、そのたびに`insert:season_number`で試合にクールと試合の番号を振ります。日付ごとにRailsを2回起動するので、全部の日付を取り込むには時間がかかります。

   ```bash
   for f in db/csv/matches/*.csv; do basename "$f" .csv | bin/rails import:result_data && bin/rails insert:season_number; done
   ```

`insert:season_number`について:

- 試合結果を取り込んだ時点では、クールと試合の番号は0（未設定）です。このタスクが、選手ごとに、番号が0の試合へ試合時間の順に番号を振ります。番号を振るまでは、選手の成績ページのクールごとの表に試合が出ません。
- 番号を振るのは、大会の順位に名前がある選手だけです。そのため、大会の順位を先に取り込みます。
- 番号が0の試合の数が24（8試合×3クール）の倍数になっていない選手は、「24の倍数ではない」というメッセージを出して飛ばし、その選手の試合には1つも番号を振りません。1日分取り込むたびに実行するのはこのためです。全部の日付をまとめて取り込んでから1回だけ実行すると、多くの選手が飛ばされます。
- メッセージが出た選手も、後の日付を取り込んで24の倍数になったときに番号が振られます。
- 実行した時点で番号が0の試合に番号を振るので、試合結果は古い日付から取り込んでください。上のループは、ファイル名の日付順に取り込みます。
- 番号が0の試合だけが対象なので、何度実行しても、振り終えた番号は変わりません。

### 新しい日付のデータを追加する

日付を指定して、1日分だけ取り込めます。

```bash
echo 20220101 | bin/rails import:tournaments_data
echo 20220101 | bin/rails import:result_data
bin/rails insert:season_number
```

取り込み済みの日付をもう一度取り込んでも、重複もエラーもしません。

- 試合結果は、取り込み済みの試合を飛ばします。試合時間とプレイヤー1・プレイヤー2の組み合わせで、同じ試合かどうかを判断します。CSVを直して取り込み直しても、取り込み済みの試合は変わりません。
- 大会の順位は、その日付の行を消してから、CSVの全行を入れ直します。CSVを直して取り込み直すと、直した内容になります。

1つのファイルの中に保存できない行（空の項目など）があると、エラーになり、そのファイルの行は1行も入りません。大会の順位の場合は、消した行も元に戻ります。CSVを直してから取り込み直してください。

### 選手の画像

選手名鑑（`/players`）は、`app/assets/images/`にあるPNGのファイル名から作っています。

- ファイル名（拡張子を除く）は、CSVの選手名と完全に一致させてください。一致しないと、リンク先の成績ページに試合が出ません。
- 画像が無い選手は名鑑に出ませんが、`/players/選手名`を直接開けば成績を見られます。

## テスト

| コマンド | 内容 |
|---|---|
| `bundle exec rspec` | 全テストを実行 |
| `bundle exec rspec spec/requests/players_spec.rb` | ファイルを指定して実行 |

テストのデータはFactoryBotで作るので、CSVや画像が無くても実行できます。

テストを実行すると、SimpleCovが行と分岐のカバレッジを計測し、`coverage/index.html`にレポートを出力します。

| コマンド | 内容 |
|---|---|
| `bundle exec simplecov open` | レポートをブラウザで開く |
| `bundle exec simplecov uncovered` | カバレッジの低いファイルを一覧表示 |

## 静的解析とセキュリティチェック

| コマンド | 内容 |
|---|---|
| `bin/rubocop` | RuboCopでチェック |
| `bin/rubocop -A` | RuboCopで自動修正 |
| `bin/erb_lint --lint-all` | ビューのERBをチェック（タグの中のRubyは`.rubocop.yml`の設定でチェック） |
| `bin/brakeman` | Brakemanで、脆弱性になりうるコードをチェック |
| `bin/bundler-audit` | 使っているgemに既知の脆弱性が無いかをチェック |

文字列は、式展開やエスケープが要らなければ単引用符で書きます。RuboCopは`db/schema.rb`もチェックします。Railsはマイグレーションを流すたびに`db/schema.rb`を二重引用符で書き出す（Dockerの起動時の`db:prepare`でも同じ）ので、そのあと`bin/rubocop -A db/schema.rb`で直してください。ビューのERBの中のRubyは`bin/erb_lint`がチェックします。`config/*.yml`の中のRubyはどちらもチェックしないので、手で単引用符にしてください。erb_lintの`--autocorrect`は、複数行にまたがる`<% %>`を壊すことがあるので、直した差分を確かめてください。

`bin/brakeman`は、新しいバージョンのBrakemanが出ていると失敗します（`--ensure-latest`付きで実行するため）。`bundle update brakeman`で更新してください。

## CI

`bin/ci`を実行すると、CIと同じチェックとテストを手元でまとめて実行できます。

GitHub Actionsでは、PRとmainへのpushごとに次のジョブを実行します。mainにマージするには、`lint`と`test`の成功が必要です。

- `lint`：RuboCop、erb_lint、Brakeman、bundler-audit
- `test`：MySQL 8.4のサービスコンテナに対してRSpecを実行
- `coverage-comment`：行と分岐のカバレッジをPRにコメント。pushのたびに同じコメントを書き換えます

カバレッジのレポートは、testジョブの成果物（Artifacts）の`coverage`からダウンロードできます。数字は、CIの実行結果のSummaryにも表示されます。

ほかに、次の2つが動いています。

- CodeQL（GitHubのdefault setup）：RubyのコードとGitHub Actionsのワークフローを解析します
- Dependabot：gemとGitHub Actionsの更新を週1回確認します。minorとpatchの更新は、CIが通ると自動でマージする設定です。majorの更新は手動で確認してマージします
