# Discourse Trout Slap

An IRC-style `/slap` command for Discourse Chat.

```text
/slap @jensen
```

Discourse renders the command as a chat action:

> *alice slaps @jensen around a bit with a large trout*

The leading `@` is optional, so `/slap jensen` produces the same result.

## Features

- Adds configurable slash-command aliases, including multiple commands such as `/slap` and `/trout`.
- Supports a safe, administrator-configurable action template and object.
- Validates targets with Discourse's username and mention rules.
- Works from chat composers and server-side chat message creation paths.
- Preserves normal mention processing, notifications, edits, and chat history.
- Supports command, target-group, channel, category, self-target, and rate-limit policies.
- Keeps text safe by rendering administrator-controlled template and object text literally.
- Adds a chat composer shortcut and an administrator preview/help panel.
- Supports rebaking and background message processing through a public Discourse event hook.

## Requirements

- A self-hosted Discourse installation.
- Discourse Chat enabled.
- Discourse 2026.12.0 or newer.

The minimum supported Chat API is the one in Discourse commit
`1862c7adf07005981b026e3a0a3c000f05d07f70`. CI runs against that commit and
Discourse `main`. Incompatible Chat APIs fail during initialization with a
clear list of missing APIs rather than silently changing normal chat behavior.

## Installation

Discourse installs plugins from Git repositories during a container rebuild.

1. Open `/var/discourse/containers/app.yml` on the Discourse server:

   ```bash
   nano /var/discourse/containers/app.yml
   ```

2. Under the existing `hooks:` → `after_code:` section, add:

   ```yaml
   hooks:
     after_code:
       - exec:
           cd: $home/plugins
           cmd:
             - git clone --depth 1 https://github.com/DangerousPrototypes/Discourse_Trout_Slap.git
   ```

   If an `after_code` section already exists, add only the new `exec` item rather than creating a second `after_code` block. Existing plugin clones can remain beside it.

3. Rebuild Discourse:

   ```bash
   cd /var/discourse
   ./launcher rebuild app
   ```

The rebuild downloads the plugin and compiles it into the Discourse application.

## Configuration

After installation, open:

```text
Admin → Settings → Plugins
```

The plugin provides:

| Setting | Default | Description |
| --- | --- | --- |
| `chat_slap_enabled` | `true` | Enables or disables all plugin command processing. |
| `chat_slap_formatting_enabled` | `true` | Controls action formatting independently. When disabled, accepted commands remain literal chat text. |
| `chat_slap_template` | `slaps %{target} around a bit with %{object}` | Full action template. `%{target}` is required exactly once; `%{object}` is optional. |
| `chat_slap_object` | `a large trout` | Object substituted into the template. Empty values use the default object. |
| `chat_slap_aliases` | `/slap` | Allowed slash-command aliases. Separate multiple aliases with `\|`, for example `/slap\|/trout`. |
| `chat_slap_allowed_groups` | logged-in users | Groups allowed to use a command. An empty list permits nobody. |
| `chat_slap_target_groups` | logged-in users | Groups that may be targeted. This can select ordinary users, moderators, staff, or custom groups. |
| `chat_slap_allowed_channels` | empty | Chat channel IDs allowed to use the command. |
| `chat_slap_allowed_categories` | empty | Category IDs allowed to use the command. Channel and category allow-lists are combined; leaving both empty allows all channels. |
| `chat_slap_allow_self` | `false` | Allows a user to target their own username. |
| `chat_slap_allow_global_target` | `false` | Allows `all`/`@all` and `here`/`@here` as boomerang targets that slap the command author. |
| `chat_slap_rate_limit` | `5` | Maximum commands per user in the configured window. Set to zero to disable. |
| `chat_slap_rate_limit_window_minutes` | `1` | Rate-limit window in minutes. |
| `chat_slap_max_action_length` | `500` | Maximum length of the expanded action, including the target and object. |

For example, setting `chat_slap_object` to `a rubber chicken` produces:

> *alice slaps @jensen around a bit with a rubber chicken*

The configured template and object are rendered as literal text. They cannot
inject HTML, Markdown formatting, or additional mentions. The validated target
remains a normal Discourse mention so standard notification, muted-user,
ignored-user, channel membership, and visibility behavior continues to apply.

Use the **Slap guide** action in the plugin administration header to preview the
saved settings and read a short summary of the variables and policies.

## Usage

In any channel where the current user can post:

```text
/slap username
/slap @username
```

Horizontal whitespace is accepted around the command. Only a recognized alias
at the start of a single-line command is transformed. Text such as
`hello /slap jensen` or `/slapping jensen` remains an ordinary chat message.
Malformed commands and targets are rejected with a short validation message.

Multiple aliases can be enabled simultaneously. For example, configure
`chat_slap_aliases` as:

```text
/slap|/trout
```

Both commands will then work:

```text
/slap @jensen
/trout @jensen
```

The default configuration enables only `/slap`; `/trout` is not enabled until
it is added to `chat_slap_aliases`.

Configured aliases also appear in the composer shortcut menu. Selecting one
inserts the command and `@` marker into the editor, allowing Discourse's normal
mention autocomplete to complete the username.

Global boomerang targets are disabled by default. When
`chat_slap_allow_global_target` is enabled, these commands turn the action back
on the author:

```text
/slap @all
/slap @here
```

For example, `/slap @all` sent by `alice` renders as:

> *@all slaps @alice around a bit with a large trout*

## Upgrade behavior

Existing `chat_slap_object` values are retained. New settings use compatibility
defaults equivalent to the previous `/slap` behavior. Invalid legacy or
externally modified templates and aliases fall back to the built-in defaults,
and invalid generated content is rejected before it is saved.

## Updating

1. Ensure the latest plugin commit has been pushed to the Git repository.
2. Rebuild Discourse:

   ```bash
   cd /var/discourse
   ./launcher rebuild app
   ```

To install a specific release instead of the latest default branch, replace the clone command with a tagged branch:

```yaml
- git clone --depth 1 --branch v2.0.0 https://github.com/DangerousPrototypes/Discourse_Trout_Slap.git
```

## Development

Clone the plugin into a Discourse development checkout:

```bash
cd /path/to/discourse/plugins
git clone https://github.com/DangerousPrototypes/Discourse_Trout_Slap.git
```

Run the plugin tests from the Discourse root:

```bash
LOAD_PLUGINS=1 RAILS_ENV=test bundle exec rspec \
  plugins/Discourse_Trout_Slap/spec
```

Run RuboCop:

```bash
bundle exec rubocop \
  plugins/Discourse_Trout_Slap/plugin.rb \
  plugins/Discourse_Trout_Slap/lib \
  plugins/Discourse_Trout_Slap/spec
```

## License

Licensed under the [MIT License](LICENSE).
