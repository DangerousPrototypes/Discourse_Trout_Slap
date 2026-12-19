# Discourse Chat `/slap`

Adds an IRC-style `/slap` command to Discourse Chat.

```text
/slap @bob
```

The message is rendered as an action:

> *alice slaps @bob around a bit with a large trout*

The `@` is optional, so `/slap bob` produces the same result.

## Requirements

- Discourse Chat
- Discourse 3.5 or newer

The plugin targets Discourse commit `1862c7adf07005981b026e3a0a3c000f05d07f70` and its built-in `/me` action handling.

## Installation

Add the plugin repository to your Discourse `app.yml`:

```yaml
hooks:
  after_code:
    - exec:
        cd: $home/plugins
        cmd:
          - git clone <your-plugin-repository-url>
```

Then rebuild the container:

```bash
cd /var/discourse
./launcher rebuild app
```

## Settings

The plugin adds these site settings:

- `chat_slap_enabled`: enables or disables `/slap`.
- `chat_slap_object`: controls the object used in the generated action.

## Behavior

Only a complete, single-line command is matched:

```text
/slap username
/slap @username
```

Other uses remain ordinary chat messages. The original `/slap` text is retained in the database while its cooked representation is generated from Discourse's native `/me` action formatter. This preserves the normal action appearance, edit behavior, mention handling, and notification pipeline.

## Development

From a Discourse development checkout with this plugin installed in `plugins/`, run:

```bash
LOAD_PLUGINS=1 bundle exec rspec plugins/discourse-chat-slap/spec
```
