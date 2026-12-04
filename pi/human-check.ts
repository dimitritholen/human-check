import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const afterTool =
  'Human-check: before your next decision, write one line: "Human-check (<role>): <what a HUMAN <role> would do next that differs from what I would do> → <what I do now, or why there is no difference>". Then act on it.';
const beforeDone =
  'Human-check missing. Before you finish: write "Human-check (<role>): <what a HUMAN <role> would still do before calling this done> → <what I do now, or why there is no difference>", act on it, then finish.';

export default function (pi: ExtensionAPI) {
  if (process.env.HUMAN_CHECK !== "1") return;

  let seen = false;
  let nudged = false;

  pi.on("input", () => {
    seen = false;
    nudged = false;
  });

  pi.on("message_end", (event) => {
    const message = event.message;
    if (message.role !== "assistant") return;
    if (message.content.some((part) => part.type === "text" && part.text.includes("Human-check"))) seen = true;
  });

  pi.on("tool_result", (event) => ({
    content: [...event.content, { type: "text", text: afterTool }],
    structuredContent: event.structuredContent,
  }));

  pi.on("agent_before_settle", (event) => {
    if (seen || nudged) return;
    nudged = true;
    return {
      entries: [...event.entries, { type: "custom_message", customType: "human-check", content: beforeDone, display: false }],
      continue: true,
    };
  });
}
