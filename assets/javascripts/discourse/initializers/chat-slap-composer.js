import { withPluginApi } from "discourse/lib/plugin-api";
import { primaryChatSlapAlias } from "discourse/plugins/discourse-chat-slap/discourse/lib/chat-slap";

export default {
  name: "chat-slap-composer",

  initialize() {
    withPluginApi((api) => {
      api.registerChatComposerButton({
        id: "chat-slap",
        icon: "face-smile",
        label: "discourse_chat_slap.composer.label",
        title: "discourse_chat_slap.composer.title",
        position: "dropdown",
        priority: 50,
        dependentKeys: [
          "siteSettings.chat_slap_enabled",
          "siteSettings.chat_slap_formatting_enabled",
        ],
        displayed() {
          return (
            this.siteSettings.chat_slap_enabled &&
            this.siteSettings.chat_slap_formatting_enabled
          );
        },
        action() {
          const alias = primaryChatSlapAlias(
            this.siteSettings.chat_slap_aliases
          );
          this.editor.addText(this.editor.getSelected(), `${alias} @`);
        },
      });
    });
  },
};
