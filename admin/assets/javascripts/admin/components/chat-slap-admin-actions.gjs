import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import ChatSlapAdminHelp from "discourse/plugins/discourse-chat-slap/admin/components/chat-slap-admin-help";

export default class ChatSlapAdminActions extends Component {
  @service modal;

  @action
  openHelp() {
    this.modal.show(ChatSlapAdminHelp);
  }

  <template>
    <@actions.Default
      @action={{this.openHelp}}
      @icon="circle-info"
      @label="discourse_chat_slap.admin.open"
      @title="discourse_chat_slap.admin.open"
    />
  </template>
}
