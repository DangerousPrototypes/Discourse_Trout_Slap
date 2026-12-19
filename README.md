# Discourse Trout Slap

An IRC-style `/slap` command for Discourse Chat.

```text
/slap @bob
```

Discourse renders the command as a chat action:

> *alice slaps @bob around a bit with a large trout*

The leading `@` is optional, so `/slap bob` produces the same result.

## Features

- Adds `/slap username` and `/slap @username` to Discourse Chat.
- Uses Discourse's native `/me` action formatting.
- Works from chat composers and server-side chat message creation paths.
- Preserves normal mention processing, notifications, edits, and chat history.
- Supports an administrator-configurable slap object.
- Can be enabled or disabled through a site setting.

## Requirements

- A self-hosted Discourse installation.
- Discourse Chat enabled.
- Discourse 3.5 or newer.

This plugin targets Discourse commit `1862c7adf07005981b026e3a0a3c000f05d07f70` and uses the Chat plugin's built-in action-message formatter.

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
| `chat_slap_enabled` | `true` | Enables or disables `/slap`. |
| `chat_slap_object` | `a large trout` | Object used in the generated action. |

For example, setting `chat_slap_object` to `a rubber chicken` produces:

> *alice slaps @bob around a bit with a rubber chicken*

## Usage

In any channel where the current user can post:

```text
/slap username
/slap @username
```

Only a complete, single-line command is transformed. Text such as `hello /slap bob`, `/slapping bob`, or a multiline message remains an ordinary chat message.

## Updating

1. Ensure the latest plugin commit has been pushed to the Git repository.
2. Rebuild Discourse:

   ```bash
   cd /var/discourse
   ./launcher rebuild app
   ```

To install a specific release instead of the latest default branch, replace the clone command with a tagged branch:

```yaml
- git clone --depth 1 --branch v1.0.0 https://github.com/DangerousPrototypes/Discourse_Trout_Slap.git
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
