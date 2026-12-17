#!/usr/bin/env bash
set -euo pipefail

# Use the loopback proxy identity configured by the replay, not an external IdP.
kubectl -n digarr exec deploy/digarr -c digarr -- bun -e '
  const url = "http://127.0.0.1:3000/api/v1/auth/me";
  const headers = {
    "X-Forwarded-User": process.env.DIGARR_INITIAL_USERNAME,
    "Content-Type": "application/json",
    "Origin": process.env.ALLOWED_ORIGIN,
    "X-Digarr-CSRF": "1"
  };
  if (process.argv.at(-1) === "seed") {
    const saved = await fetch(url + "/locale", {
      method: "PATCH", headers, body: JSON.stringify({preferredLocale: "de"})
    });
    if (!saved.ok) throw new Error("Saving locale failed: " + saved.status);
  }
  const response = await fetch(url, {headers});
  if (!response.ok) throw new Error("Reading profile failed: " + response.status);
  const user = await response.json();
  if (user.username !== process.env.DIGARR_INITIAL_USERNAME || user.preferredLocale !== "de")
    throw new Error("Expected the saved replay profile");
' "$1"
