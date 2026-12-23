import { withPluginApi } from "discourse/lib/plugin-api";
import ChatSlapAdminActions from "discourse/plugins/discourse-chat-slap/admin/components/chat-slap-admin-actions";

const PLUGIN_ID = "discourse-chat-slap";

export default {
  name: "chat-slap-admin",

  initialize(container) {
    if (!container.lookup("service:current-user")?.admin) {
      return;
    }

    withPluginApi((api) => {
      api.registerPluginHeaderActionComponent(PLUGIN_ID, ChatSlapAdminActions);
    });
  },
};
