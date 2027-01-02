import { execFileSync } from "node:child_process";
import assert from "node:assert/strict";

assert.equal(process.env.RUNNER_ENVIRONMENT, "github-hosted");
for (const name of ["EXECUTOR_HOST", "EXECUTOR_API_KEY", "EXECUTOR_ACCESS_TOKEN"]) {
  assert.ok(!process.env[name]);
}
function apps(...args) {
  return JSON.parse(execFileSync("executor", ["apps", ...args], { encoding: "utf8" }));
}
const source = "apps/executor/integrations/crawl4ai";
const { id } = apps("create", "--name", "Crawl4AI", "--files", source);
const { revision } = apps("source", "--app", id);
const { version } = apps("deploy", "--app", id, "--commit", revision.commit);
assert.ok(version.id);
assert.equal(apps("list").find(app => app.id === id).activeVersion, version.id);
