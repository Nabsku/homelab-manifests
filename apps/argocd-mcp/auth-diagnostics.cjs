const { channel } = require('node:diagnostics_channel');

// Only fixed labels may leave this module, never the challenge or request.
const reasons = new Map([
  ['The access token has expired', 'expired'],
  ['The token is not an access token', 'token_type_or_scope'],
  ['The access token lacks a required claim', 'missing_claim'],
  ['The access token was not issued for this server', 'claim_mismatch'],
  ['The access token is not valid', 'invalid_token'],
  ['The authorization server could not be reached', 'discovery_failed'],
  ['The authorization server key set could not be loaded', 'jwks_failed'],
]);

channel('http.server.response.finish').subscribe(({ response }) => {
  const status = response.statusCode;
  if (!Number.isInteger(status) || status < 400 || status > 599) return;
  const challenge = response.getHeader('www-authenticate');
  const description = typeof challenge === 'string'
    ? /error_description="([^"]{1,100})"/.exec(challenge)?.[1] : undefined;
  const reason = reasons.get(description) ?? (challenge ? 'other_challenge' : 'no_challenge');
  console.info(JSON.stringify({ event: 'mcp_http_failure', status, reason }));
});
console.info('MCP HTTP diagnostics enabled');