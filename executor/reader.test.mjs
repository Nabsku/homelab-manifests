import assert from "node:assert/strict";
import test from "node:test";
import { readPage } from "../apps/executor/integrations/crawl4ai/reader.ts";

const url = "https://example.org/a?view=full";

test("send only a public page URL to the fixed Markdown endpoint", async () => {
  const result = await readPage(async (endpoint, init) => {
    assert.equal(endpoint, "http://crawl4ai.web-tools.svc.cluster.local:11235/md");
    assert.equal(init.method, "POST");
    assert.equal(init.redirect, "manual");
    assert.equal(init.headers.Authorization, "Bearer test-handle");
    assert.deepEqual(JSON.parse(init.body), { url, f: "fit" });
    return Response.json({ success: true, markdown: "# Page", extra: "ignored" });
  }, "test-handle", url);
  assert.deepEqual(result, { url, markdown: "# Page", truncated: false });
});

test("reject non-web, local, literal, credentialed and malformed targets before fetch", async () => {
  for (const target of ["raw:x", "file:///x", "http://localhost", "http://127.1", "http://0x7f000001",
    "https://[::1]", "http://169.254.169.254", "http://x.svc.cluster.local.", "https://secret@example.org",
    "https://example.org:8443", "https://executor.apps.homeops.wahner.dev", "https://host.internal",
    "https://example.org/\n", "https://example.org/" + "x".repeat(4096)]) {
    await assert.rejects(readPage(() => assert.fail("unexpected fetch"), "", target), /public HTTP/);
  }
});

test("do not return upstream diagnostics or redirects", async () => {
  for (const response of [new Response("private", { status: 401 }), Response.redirect(url),
    Response.json({ success: false, markdown: "private" }), new Response("private")]) {
    await assert.rejects(readPage(async () => response, "", url), { message: "Page extraction failed" });
  }
});

test("bound the returned text", async () => {
  const result = await readPage(async () => Response.json({ success: true, markdown: "x".repeat(50000) }), "", url);
  assert.equal(result.markdown.length, 32000);
  assert.equal(result.truncated, true);
});
