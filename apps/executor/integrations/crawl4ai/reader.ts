export const service = "crawl4ai.web-tools.svc.cluster.local:11235";

function publicPage(input: string): string {
  const invalid = new Error("Expected a public HTTP or HTTPS page URL");
  if (input.length > 4096 || !/^https?:\/\//i.test(input) || /[\s\\]/.test(input)) throw invalid;
  let page: URL;
  try {
    page = new URL(input);
  } catch {
    throw invalid;
  }
  const host = page.hostname.replace(/\.$/, "");
  if (page.username || page.password || page.port || !host.includes(".") ||
      !/^[a-z0-9.-]+$/.test(host) || /\.\d+$/.test(host) || host.includes("..") ||
      /(^|\.)(localhost|local|internal|svc|home\.arpa|ts\.net|homeops\.wahner\.dev)$/.test(host)) {
    throw invalid;
  }
  return page.href;
}

export async function readPage(
  send: (endpoint: string, init: RequestInit) => Promise<Response>, token: string, input: string,
) {
  const url = publicPage(input);
  try {
    const response = await send(`http://${service}/md`, {
      method: "POST",
      redirect: "manual",
      headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
      body: JSON.stringify({ url, f: "fit" }),
    });
    if (!response.ok) throw new Error();
    const page = await response.json() as { success?: boolean; markdown?: string };
    if (page.success !== true || typeof page.markdown !== "string") throw new Error();
    return { url, markdown: page.markdown.slice(0, 32000), truncated: page.markdown.length > 32000 };
  } catch {
    throw new Error("Page extraction failed");
  }
}
