import { statSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Match escapes and code spans before ordinary inline Markdown links. Capture
// only the destination, keeping the label and optional title exactly as written.
const inline = /\\[^\r\n]|(?<!`)(?<ticks>`+)(?!`)[\s\S]*?(?<!`)\k<ticks>(?!`)|(?<start>!?\[(?:\\.|[^\[\]\\\r\n])*\]\([ \t]*)(?:<(?<angle>[^<>\r\n]+)>|(?<bare>(?:\\.|[^\s()\\]|\([^()\s]*\))+))(?<end>(?:[ \t]+(?:"[^"\r\n]*"|'[^'\r\n]*'|\([^()\r\n]*\)))?[ \t]*\))/g;
const fence = /^(?:[ \t]{0,3}>[ \t]?)*[ \t]{0,3}(`{3,}|~{3,})([^\r\n]*)/;

function fileUrl(target: string, cwd: string): string | undefined {
  // Leave schemes, network paths, root-relative links and standalone anchors alone.
  if (/^(?:[a-z][a-z\d+.-]*:|[/\\#?])/i.test(target) || target.includes("?")) return;
  try {
    const path = resolve(cwd, decodeURIComponent(target.split("#", 1)[0].replace(/\\([()])/g, "$1")));
    if (!statSync(path, { throwIfNoEntry: false })?.isFile()) return;
    // A Pi-only handler chooses Neovim for text and delegates everything else
    // to the normal desktop opener, without changing file-type associations.
    return pathToFileURL(path).href.replace(/^file:/, "pi-relative-file:");
  } catch {
    // Invalid percent escapes, inaccessible files, etc.: keep the original link.
  }
}

export function rewriteLocalFileLinks(markdown: string, cwd: string): string {
  const rewriteProse = (prose: string) => prose.replace(inline, (match, ...args) => {
    const groups = args.at(-1) as Record<string, string | undefined>;
    const { start, bare, angle, end } = groups;
    if (!start || start.startsWith("!")) return match;
    const url = fileUrl(angle ?? bare!, cwd);
    return url ? `${start}<${url}>${end}` : match;
  });

  const out: string[] = [];
  let prose: string[] = [];
  let openFence: string | undefined;
  for (const line of markdown.match(/[^\n]*\n|[^\n]+$/g) ?? []) {
    const marker = fence.exec(line);
    if (openFence) {
      out.push(line);
      if (marker && marker[1][0] === openFence[0] && marker[1].length >= openFence.length && !marker[2].trim()) {
        openFence = undefined;
      }
    } else if (marker && (marker[1][0] === "~" || !marker[2].includes("`"))) {
      out.push(rewriteProse(prose.join("")), line);
      prose = [];
      openFence = marker[1];
    } else if (/^(?: {4}|\t)/.test(line)) {
      out.push(rewriteProse(prose.join("")), line);
      prose = [];
    } else {
      prose.push(line);
    }
  }
  out.push(rewriteProse(prose.join("")));
  return out.join("");
}

export default function (pi: ExtensionAPI) {
  let cwd = process.cwd();
  pi.on("session_start", (_event, ctx) => {
    // A resumed session may belong to a different directory than Pi's launch cwd.
    cwd = ctx.sessionManager.getHeader()?.cwd || ctx.sessionManager.getCwd();
  });
  pi.registerMarkdownTransformer((markdown, { isStreaming }) => {
    return isStreaming ? markdown : rewriteLocalFileLinks(markdown, cwd);
  }, { messageTypes: ["assistant"] });
}
