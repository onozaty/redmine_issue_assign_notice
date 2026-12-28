# Redmine issue assign notice plugin

It is a plugin of [Redmine](http://www.redmine.org) that notifies Slack, Rocket.Chat, Teams, Google Chat, Mattermost, etc. that the issue assignee changed.

## Installation

Clone this repository to the Redmine plugin directory, and restart Redmine.

```
cd {RAILS_ROOT}/plugins
git clone https://github.com/onozaty/redmine_issue_assign_notice.git
```

## Usage

From the plugin's configuration screen, configure the settings for notifications.

![Screenshot of plugin configure](screenshots/configure.png)

In the "Notice URL", enter the URL of the Incoming Webhook created in the destination (Slack, Rocket.Chat, etc.).

When the assignee changed, the webhook set in the "Notice URL" will be executed and the following message will be posted.

![Screenshot of slack message](screenshots/slack_message.png)

The content of the message is as follows.

* Line #1: Information on change of assignee
* Line #2: Project name, tracker, ticket number, title, status
* Line #3: New ticket creation: description, ticket modification: note (up to 200 characters)

### Microsoft Teams

For Microsoft Teams notifications, you can use a webhook created from the **Send webhook alerts to a channel** template in Teams Workflows. After creating the workflow and selecting the destination team and channel, set the generated webhook URL in Redmine's `Notice URL`.

### Set Notice URL for each project?

If you check "Set Notice URL for each project?", you can set the Notice URL for each project.  
The Notice URL for each project is set in the custom field "Assign Notice URL" of the project. You should create a custom field and set it in each project.

![Screenshot of create project custom field](screenshots/create_project_custom_field.png)

![Screenshot of project setting](screenshots/project_setting.png)

### Mention to assignee? (Except when you assign yourself)

If you check "Mention to assignee? (Except when you assign yourself)", you can include mention for the user who was assigned to the message. However, the one set by the assignee themselves will not be notified.  

![Screenshot of slack message](screenshots/slack_mention.png)

For the mention ID, the "Assign Notice ID" of the user's custom field is used. Make sure to create a custom field and set it for each user.

![Screenshot of create user custom field](screenshots/create_user_custom_field.png)

![Screenshot of my account](screenshots/my_account.png)

The ID to be entered depends on the notification destination.

* Slack: member ID
* Rocket.Chat: user name
* Teams: UPN (email address)
* Google Chat: user ID
* Mattermost: user name

### Disable sending description and notes?

If you check "Disable sending description and notes?", the issue description and notes will not be included in notices.

### Block notice destinations

If users you do not fully trust can set the Notice URL of a project (hosted Redmine, for example), it is recommended to block notices to internal addresses.

List the destinations to block in Redmine's `config/configuration.yml`, and restart Redmine.

```yaml
default:
  redmine_issue_assign_notice_blocklist:
    # Link-local
    - "169.254.0.0/16"
    - "fe80::/10"
    # The Redmine server itself (localhost)
    - "127.0.0.0/8"
    - "::1"
    - "0.0.0.0"
    - "::"
    # Private networks
    - "10.0.0.0/8"
    - "172.16.0.0/12"
    - "192.168.0.0/16"
    - "fc00::/7"
    # Hostnames
    - "internal.example.com"
    - "*.example.org"
```

* If the setting is absent, no destination is blocked.
* The format is the same as `webhook_blocklist` of Redmine 7.0. The two settings are independent.
* Quote each entry. Without quotes, YAML does not read values such as `::1` and `*.example.org` correctly.
* The setting applies to both the global Notice URL and the Notice URL of each project.
* When the setting is present, notices are also not sent if the URL is not http/https or the hostname cannot be resolved on the Redmine server.
* Ruby 2.7 or later is required. On older versions, no notices are sent when the setting is present.
* The destination is checked when a notice is sent, not when the URL is saved. If a notice is blocked, a warning is written to the Redmine log.

## Development

A Dev Container is provided for development. Open this repository in VS Code and reopen it in the container.

Redmine starts at http://localhost:8080 .

Run the tests from the Redmine directory.

```
cd /usr/src/redmine
bundle exec rake redmine:plugins:test NAME=redmine_issue_assign_notice RAILS_ENV=test
```

## Supported versions

* Current version : Redmine 4.0.x or later
* 2.3.0 : Redmine 3.0.x - 3.4.x, 4.0.x or later

## License

MIT License

## Author

[onozaty](https://github.com/onozaty)

## Acknowledgements

This plugin was created with the help of the following plugin implementation. I would like to thank the author for publishing such a great plugin.

* [sciyoshi/redmine\-slack: Slack notification plugin for Redmine](https://github.com/sciyoshi/redmine-slack)

Part of the code of this plugin belongs to the above project.
