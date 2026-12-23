import { module, test } from "qunit";
import { primaryChatSlapAlias } from "discourse/plugins/discourse-chat-slap/discourse/lib/chat-slap";

module("Unit | Lib | chat-slap", function () {
  test("selects the first configured alias", function (assert) {
    assert.strictEqual(primaryChatSlapAlias("/slap|/trout"), "/slap");
  });

  test("falls back when no alias is configured", function (assert) {
    assert.strictEqual(primaryChatSlapAlias(""), "/slap");
  });
});
