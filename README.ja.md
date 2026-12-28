# Redmine issue assign notice plugin

チケットの担当者に変更があったことを、SlackやRocket.Chat、Teams、Google Chat、Mattermost などに通知する[Redmine](http://www.redmine.org)のプラグインです。

## インストール方法

Redmineのプラグインディレクトリに、本リポジトリをクローンし、Redmineを再起動します。

```
cd {RAILS_ROOT}/plugins
git clone https://github.com/onozaty/redmine_issue_assign_notice.git
```

## 利用方法

プラグインの設定画面から、通知に関する設定を行います。

![Screenshot of plugin configure](screenshots/configure.png)

「Notice URL」には、通知先(Slack、Rocket.Chat等)で発行したIncoming WebhookのURLを入力します。

チケットの担当者が変更されたとき、Notice URLで設定したWebhookが実行され、下記のようなメッセージが投稿されるようになります。

![Screenshot of slack message](screenshots/slack_message.png)

メッセージの内容は下記の通りです。

* 1行目: 担当者変更に関する情報
* 2行目: プロジェクト名、トラッカー、チケット番号、題名、ステータス
* 3行目: チケット新規作成時は説明、チケット変更時は注記(先頭200文字まで)

### Microsoft Teams

Microsoft Teamsへの通知には、Teams Workflowsの「Webhook アラートをチャネルに送信する」テンプレートで作成したWebhookを利用できます。Workflowを作成して通知先のチームとチャネルを選択するとWebhook URLが発行されるため、そのURLをRedmineの `Notice URL` に設定してください。

### Set Notice URL for each project?

「Set Notice URL for each project?」をチェックすると、プロジェクト毎にNotice URLを設定できます。  
プロジェクト毎のNotice URLは、プロジェクトのカスタムフィールドの「Assign Notice URL」が利用されます。カスタムフィールドを作成して、各プロジェクトで設定を行うようにしてください。

![Screenshot of create project custom field](screenshots/create_project_custom_field.png)

![Screenshot of project setting](screenshots/project_setting.png)

### Mention to assignee? (Except when you assign yourself)

「Mention to assignee? (Except when you assign yourself)」をチェックすると、担当者となったユーザに対してのメンションをメッセージに含めることができます。ただし、担当者自身で設定したものは通知しません。

![Screenshot of slack message](screenshots/slack_mention.png)

メンション先のIDは、ユーザのカスタムフィールドの「Assign Notice ID」が利用されます。カスタムフィールドを作成して、各ユーザで設定を行うようにしてください。

![Screenshot of create user custom field](screenshots/create_user_custom_field.png)

![Screenshot of my account](screenshots/my_account.png)

入力するIDは、通知先によって異なります。

* Slack: メンバーID
* Rocket.Chat: ユーザ名
* Teams: UPN (メールアドレス)
* Google Chat: ユーザID
* Mattermost: ユーザ名

### Disable sending description and notes?

「Disable sending description and notes?」をチェックすると、説明および注記をメッセージに含みません。

### 通知先の拒否

信頼できないユーザがプロジェクトのNotice URLを設定できる環境(SaaSなど)では、内部のアドレスへの通知を拒否するように設定することを推奨します。

Redmineの `config/configuration.yml` に拒否する通知先を記載し、Redmineを再起動してください。

```yaml
default:
  redmine_issue_assign_notice_blocklist:
    # リンクローカル
    - "169.254.0.0/16"
    - "fe80::/10"
    # Redmineのサーバ自身(localhost)
    - "127.0.0.0/8"
    - "::1"
    - "0.0.0.0"
    - "::"
    # プライベートネットワーク
    - "10.0.0.0/8"
    - "172.16.0.0/12"
    - "192.168.0.0/16"
    - "fc00::/7"
    # ホスト名
    - "internal.example.com"
    - "*.example.org"
```

* 設定がない場合、通知先は制限されません。
* 書き方はRedmine 7.0の `webhook_blocklist` と同じです。それぞれ独立した設定です。
* 値は引用符で囲んでください。引用符がないと、`::1` や `*.example.org` などがYAMLとして正しく読み込まれません。
* 全体のNotice URLと、プロジェクト毎のNotice URLの両方が対象です。
* 設定がある場合は、http/https以外のURLや、Redmineのサーバでホスト名を名前解決できないURLにも通知しません。
* Ruby 2.7以降が必要です。それより古いバージョンで設定した場合、通知は送信されません。
* チェックはURLの保存時ではなく、通知の送信時に行います。拒否した場合は、Redmineのログに警告を出力します。

## 開発

Dev Container を使った開発環境を用意しています。VS Code でこのリポジトリを開き、コンテナ内で再度開いてください。

Redmine は http://localhost:8080 で起動します。

テストは Redmine のディレクトリで実行します。

```
cd /usr/src/redmine
bundle exec rake redmine:plugins:test NAME=redmine_issue_assign_notice RAILS_ENV=test
```

## サポートバージョン

* 最新バージョン : Redmine 4.0.x 以降
* 2.3.0 : Redmine 3.0.x から 3.4.x、4.0.x 以降

## ライセンス

MIT License

## 作者

[onozaty](https://github.com/onozaty)

## 謝辞

このプラグインは、下記のプラグインの実装を参考に作成しました。このようなすばらしいプラグインを公開してくれた作者に感謝します。

* [sciyoshi/redmine\-slack: Slack notification plugin for Redmine](https://github.com/sciyoshi/redmine-slack)

本プラグインのコードの一部は、上記プロジェクトに帰属します。
