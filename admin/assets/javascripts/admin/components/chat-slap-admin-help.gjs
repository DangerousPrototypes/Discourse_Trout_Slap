import Component from "@glimmer/component";
import { service } from "@ember/service";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";

export default class ChatSlapAdminHelp extends Component {
  @service siteSettings;

  get preview() {
    const template =
      this.siteSettings.chat_slap_template ||
      "slaps %{target} around a bit with %{object}";
    const action = template
      .replaceAll("%{target}", "@jensen")
      .replaceAll(
        "%{object}",
        this.siteSettings.chat_slap_object || "a large trout"
      );

    return i18n("discourse_chat_slap.admin.preview", { action });
  }

  <template>
    <DModal
      class="chat-slap-admin-help"
      @closeModal={{@closeModal}}
      @title="discourse_chat_slap.admin.title"
    >
      <section class="chat-slap-admin-help__preview">
        <h3>{{i18n "discourse_chat_slap.admin.preview_title"}}</h3>
        <p><em>{{this.preview}}</em></p>
      </section>

      <section>
        <h3>{{i18n "discourse_chat_slap.admin.variables_title"}}</h3>
        <ul>
          <li>{{i18n "discourse_chat_slap.admin.variables.target"}}</li>
          <li>{{i18n "discourse_chat_slap.admin.variables.object"}}</li>
        </ul>
      </section>

      <section>
        <h3>{{i18n "discourse_chat_slap.admin.policy_title"}}</h3>
        <p>{{i18n "discourse_chat_slap.admin.policy"}}</p>
        <p>
          {{i18n
            "discourse_chat_slap.admin.rate_limit"
            count=this.siteSettings.chat_slap_rate_limit
            minutes=this.siteSettings.chat_slap_rate_limit_window_minutes
          }}
        </p>
      </section>
    </DModal>
  </template>
}
