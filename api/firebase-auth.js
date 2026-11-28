const crypto = require('crypto');

const GOOGLE_CERTS_URL =
  'https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com';
const DEFAULT_FIREBASE_PROJECT_ID = 'toramproject-212ee';
const CLOCK_SKEW_SECONDS = 300;
const CERTS_TIMEOUT_MS = 5000;

let cachedCerts = null;
let cachedCertsExpiresAt = 0;
let customCertsFetcher = null;

function resolveFirebaseProjectId() {
  return (
    String(process.env.FIREBASE_PROJECT_ID || '').trim() ||
    DEFAULT_FIREBASE_PROJECT_ID
  );
}

function isAuthRequired() {
  return String(process.env.ALLOW_UNAUTHENTICATED_API || '').trim().toLowerCase() !== 'true';
}

function extractBearerToken(req) {
  const rawHeader =
    req?.headers?.authorization || req?.headers?.Authorization || '';
  if (typeof rawHeader !== 'string') {
    return '';
  }
  const match = rawHeader.trim().match(/^Bearer\s+(.+)$/i);
  return match ? match[1].trim() : '';
}

function decodeBase64UrlJson(segment) {
  const jsonText = Buffer.from(segment, 'base64url').toString('utf8');
  return JSON.parse(jsonText);
}

function parseMaxAgeSeconds(cacheControlHeader) {
  if (typeof cacheControlHeader !== 'string') {
    return 3600;
  }
  const match = cacheControlHeader.match(/max-age=(\d+)/i);
  if (!match) {
    return 3600;
  }
  const seconds = Number(match[1]);
  return Number.isFinite(seconds) && seconds > 0 ? seconds : 3600;
}

async function fetchGooglePublicCerts() {
  const now = Date.now();
  if (cachedCerts && now < cachedCertsExpiresAt) {
    return cachedCerts;
  }

  if (typeof customCertsFetcher === 'function') {
    const { certs, maxAgeSeconds = 3600 } = await customCertsFetcher();
    cachedCerts = certs || {};
    cachedCertsExpiresAt = now + maxAgeSeconds * 1000;
    return cachedCerts;
  }

  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), CERTS_TIMEOUT_MS);
  try {
    const response = await fetch(GOOGLE_CERTS_URL, {
      method: 'GET',
      signal: controller.signal,
    });
    if (!response.ok) {
      throw new Error(`Failed to fetch Firebase public keys (${response.status}).`);
    }
    const certs = await response.json();
    const maxAgeSeconds = parseMaxAgeSeconds(response.headers.get('cache-control'));
    cachedCerts = certs;
    cachedCertsExpiresAt = Date.now() + maxAgeSeconds * 1000;
    return cachedCerts;
  } finally {
    clearTimeout(timeoutId);
  }
}

async function verifyFirebaseIdToken(token, options = {}) {
  if (typeof token !== 'string' || !token.trim()) {
    throw new Error('Missing authentication token.');
  }

  const parts = token.trim().split('.');
  if (parts.length !== 3) {
    throw new Error('Malformed authentication token.');
  }

  const [headerB64, payloadB64, signatureB64] = parts;
  let header;
  let payload;
  try {
    header = decodeBase64UrlJson(headerB64);
    payload = decodeBase64UrlJson(payloadB64);
  } catch {
    throw new Error('Invalid token encoding.');
  }

  if (!header || header.alg !== 'RS256' || typeof header.kid !== 'string' || !header.kid) {
    throw new Error('Unsupported token header.');
  }

  const certs = await fetchGooglePublicCerts();
  const publicCert = certs[header.kid];
  if (!publicCert) {
    throw new Error('Unknown token signing key.');
  }

  const verifier = crypto.createVerify('RSA-SHA256');
  verifier.update(`${headerB64}.${payloadB64}`);
  verifier.end();

  const signatureBuffer = Buffer.from(signatureB64, 'base64url');
  const isSignatureValid = verifier.verify(publicCert, signatureBuffer);
  if (!isSignatureValid) {
    throw new Error('Invalid token signature.');
  }

  const projectId = options.projectId || resolveFirebaseProjectId();
  const expectedIssuer = `https://securetoken.google.com/${projectId}`;
  const nowSec = Math.floor(Date.now() / 1000);

  if (payload.aud !== projectId) {
    throw new Error('Invalid token audience.');
  }
  if (payload.iss !== expectedIssuer) {
    throw new Error('Invalid token issuer.');
  }
  if (typeof payload.sub !== 'string' || !payload.sub.trim() || payload.sub.length > 128) {
    throw new Error('Invalid token subject.');
  }
  if (typeof payload.exp !== 'number' || payload.exp <= nowSec - CLOCK_SKEW_SECONDS) {
    throw new Error('Authentication token expired.');
  }
  if (typeof payload.iat !== 'number' || payload.iat > nowSec + CLOCK_SKEW_SECONDS) {
    throw new Error('Invalid token issued-at time.');
  }
  if (
    typeof payload.auth_time === 'number' &&
    payload.auth_time > nowSec + CLOCK_SKEW_SECONDS
  ) {
    throw new Error('Invalid token auth time.');
  }

  return {
    uid: payload.sub,
    email: typeof payload.email === 'string' ? payload.email : undefined,
    emailVerified: Boolean(payload.email_verified),
  };
}

function setCertsFetcherForTesting(fetcher) {
  customCertsFetcher = fetcher;
  cachedCerts = null;
  cachedCertsExpiresAt = 0;
}

function resetCertsCacheForTesting() {
  cachedCerts = null;
  cachedCertsExpiresAt = 0;
}

module.exports = {
  extractBearerToken,
  isAuthRequired,
  resolveFirebaseProjectId,
  verifyFirebaseIdToken,
  setCertsFetcherForTesting,
  resetCertsCacheForTesting,
};
