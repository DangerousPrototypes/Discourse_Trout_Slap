export function primaryChatSlapAlias(value) {
  return (
    String(value || "")
      .split("|")
      .map((item) => item.trim())
      .find(Boolean) || "/slap"
  );
}
