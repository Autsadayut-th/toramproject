/**
 * Integration tests for api/recommend.js endpoint
 */
const crypto = require('crypto');
const handler = require('./recommend');
const { createRequest, createResponse } = require('node-mocks-http');

const middleware = require('./middleware');
const firebaseAuth = require('./firebase-auth');

function createSelfSignedCertAndKey() {
  const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', {
    modulusLength: 2048,
    publicKeyEncoding: { type: 'spki', format: 'pem' },
    privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
  });
  return { privateKey, publicKey };
}

function signTestJwt({ privateKey, kid = 'test-kid-1', projectId = 'toramproject-212ee', sub = 'user-123', expOffsetSec = 3600 }) {
  const nowSec = Math.floor(Date.now() / 1000);
  const header = Buffer.from(JSON.stringify({ alg: 'RS256', typ: 'JWT', kid })).toString('base64url');
  const payload = Buffer.from(
    JSON.stringify({
      iss: `https://securetoken.google.com/${projectId}`,
      aud: projectId,
      auth_time: nowSec - 60,
      user_id: sub,
      sub,
      iat: nowSec - 30,
      exp: nowSec + expOffsetSec,
      email: 'tester@example.com',
      email_verified: true,
    }),
  ).toString('base64url');
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(`${header}.${payload}`);
  signer.end();
  const signature = signer.sign(privateKey, 'base64url');
  return `${header}.${payload}.${signature}`;
}

describe('POST /api/recommend', () => {
  let testPrivateKey;
  let testPublicKey;
  let validToken;

  beforeAll(() => {
    const keys = createSelfSignedCertAndKey();
    testPrivateKey = keys.privateKey;
    testPublicKey = keys.publicKey;
    firebaseAuth.setCertsFetcherForTesting(async () => ({
      certs: { 'test-kid-1': testPublicKey },
      maxAgeSeconds: 3600,
    }));
  });

  afterAll(() => {
    firebaseAuth.setCertsFetcherForTesting(null);
  });

  beforeEach(() => {
    // Clear environment
    delete process.env.GEMINI_API_KEY;
    delete process.env.GROQ_API_KEY;
    delete process.env.OPENAI_API_KEY;
    delete process.env.AI_PROVIDER;
    delete process.env.ALLOW_UNAUTHENTICATED_API;

    firebaseAuth.resetCertsCacheForTesting();
    middleware.resetRateLimitStore();
    validToken = signTestJwt({ privateKey: testPrivateKey });
  });

  function authHeaders(extra = {}) {
    return {
      'content-type': 'application/json',
      authorization: `Bearer ${validToken}`,
      ...extra,
    };
  }

  describe('Authentication', () => {
    it('should reject POST without Authorization header', async () => {
      const req = createRequest({
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({}),
      });
      const res = createResponse();
      await handler(req, res);

      expect(res._getStatusCode()).toBe(401);
      const data = JSON.parse(res._getData());
      expect(data.errorCode).toBe('UNAUTHORIZED');
    });

    it('should reject POST with invalid bearer token', async () => {
      const req = createRequest({
        method: 'POST',
        headers: {
          'content-type': 'application/json',
          authorization: 'Bearer invalid.jwt.token',
        },
        body: JSON.stringify({}),
      });
      const res = createResponse();
      await handler(req, res);

      expect(res._getStatusCode()).toBe(401);
      const data = JSON.parse(res._getData());
      expect(data.errorCode).toBe('UNAUTHORIZED');
    });

    it('should reject expired token', async () => {
      const expiredToken = signTestJwt({
        privateKey: testPrivateKey,
        expOffsetSec: -600,
      });
      const req = createRequest({
        method: 'POST',
        headers: {
          'content-type': 'application/json',
          authorization: `Bearer ${expiredToken}`,
        },
        body: JSON.stringify({}),
      });
      const res = createResponse();
      await handler(req, res);

      expect(res._getStatusCode()).toBe(401);
    });
  });

  describe('HTTP methods', () => {
    it('should reject GET requests', async () => {
      const req = createRequest({ method: 'GET' });
      const res = createResponse();
      await handler(req, res);
      expect(res._getStatusCode()).toBe(405);
    });

    it('should accept OPTIONS requests', async () => {
      const req = createRequest({ method: 'OPTIONS' });
      const res = createResponse();
      await handler(req, res);
      expect(res._getStatusCode()).toBe(200);
    });

    it('should accept authenticated POST requests', async () => {
      const req = createRequest({
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({}),
      });
      const res = createResponse();
      await handler(req, res);
      expect(res._getStatusCode()).not.toBe(405);
      expect(res._getStatusCode()).not.toBe(401);
    });
  });

  describe('Rate limiting', () => {
    it('should allow requests under limit', async () => {
      for (let i = 0; i < 5; i += 1) {
        const req = createRequest({
          method: 'POST',
          headers: authHeaders(),
          body: JSON.stringify({}),
        });
        const res = createResponse();
        await handler(req, res);
        expect(res._getStatusCode()).not.toBe(429);
      }
    });
  });

  describe('Request size validation', () => {
    it('should reject oversized requests', async () => {
      const largeData = 'x'.repeat(101 * 1024); // 101KB
      const req = createRequest({
        method: 'POST',
        headers: authHeaders({
          'content-length': String(101 * 1024),
        }),
        body: JSON.stringify({ data: largeData }),
      });
      const res = createResponse();
      await handler(req, res);
      expect(res._getStatusCode()).toBe(413);
      const data = JSON.parse(res._getData());
      expect(data.error).toBe('Payload Too Large');
    });
  });

  describe('Input validation', () => {
    it('should reject invalid character stats', async () => {
      const req = createRequest({
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({
          character: { STR: 99999 },
        }),
      });
      const res = createResponse();
      await handler(req, res);
      expect(res._getStatusCode()).toBe(400);
      const data = JSON.parse(res._getData());
      expect(data.error).toBe('Bad Request');
    });

    it('should accept valid empty request', async () => {
      const req = createRequest({
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({}),
      });
      const res = createResponse();
      await handler(req, res);
      expect(res._getStatusCode()).not.toBe(400);
    });

    it('should accept valid build data including CritRate and MagicPierce', async () => {
      const req = createRequest({
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({
          level: 250,
          personalStatType: 'CRT',
          personalStatValue: 255,
          character: {
            STR: 100,
            DEX: 50,
            INT: 75,
          },
          summary: {
            ATK: 500,
            DEF: 300,
            HP: 1000,
            CritRate: 110,
            MagicPierce: 20,
          },
          equipmentSlots: {
            mainWeaponId: 'sword_001',
            armorMode: 'light',
            enhanceMain: 5,
          },
        }),
      });
      const res = createResponse();
      await handler(req, res);
      expect(res._getStatusCode()).not.toBe(400);
    });
  });

  describe('Security headers', () => {
    it('should include security headers in response', async () => {
      const req = createRequest({
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({}),
      });
      const res = createResponse();
      await handler(req, res);

      expect(res._getHeaders()['x-content-type-options']).toBe('nosniff');
      expect(res._getHeaders()['x-frame-options']).toBe('DENY');
      expect(res._getHeaders()['cache-control']).toContain('no-cache');
    });

    it('should include CORS headers', async () => {
      const req = createRequest({ method: 'OPTIONS' });
      const res = createResponse();
      await handler(req, res);

      expect(res._getHeaders()['access-control-allow-origin']).toBeDefined();
      expect(res._getHeaders()['access-control-allow-methods']).toBeDefined();
      expect(res._getHeaders()['access-control-allow-headers']).toContain('Authorization');
    });

    it('should include request id header', async () => {
      const req = createRequest({
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({}),
      });
      const res = createResponse();
      await handler(req, res);

      expect(res._getHeaders()['x-request-id']).toBeDefined();
    });
  });

  describe('Response format', () => {
    it('should return JSON response for valid input', async () => {
      const req = createRequest({
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({
          fallbackRecommendations: ['Build faster', 'Farm more'],
        }),
      });
      const res = createResponse();
      await handler(req, res);

      const data = JSON.parse(res._getData());
      expect(data).toHaveProperty('recommendations');
      expect(data).toHaveProperty('source');
      expect(Array.isArray(data.recommendations)).toBe(true);
    });

    it('should return fallback recommendations and safe error message when AI unavailable', async () => {
      const req = createRequest({
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({}),
      });
      const res = createResponse();
      await handler(req, res);

      const data = JSON.parse(res._getData());
      expect(data.recommendations).toBeDefined();
      expect(data.status).toBe('fallback');
      expect(data.recommendations.length).toBeGreaterThan(0);
      expect(data.message).not.toContain('GEMINI_API_KEY');
    });
  });

  describe('Error handling', () => {
    it('should return 429 for rate limited requests', async () => {
      for (let i = 0; i < 31; i += 1) {
        const req = createRequest({
          method: 'POST',
          headers: authHeaders(),
          body: JSON.stringify({}),
        });
        const res = createResponse();
        await handler(req, res);

        if (i === 30) {
          expect(res._getStatusCode()).toBe(429);
        }
      }
    });

    it('should include INVALID_INPUT code for invalid payload', async () => {
      const req = createRequest({
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({
          character: { STR: 99999 },
        }),
      });
      const res = createResponse();
      await handler(req, res);

      const data = JSON.parse(res._getData());
      expect(res._getStatusCode()).toBe(400);
      expect(data.errorCode).toBe('INVALID_INPUT');
      expect(data.requestId).toBeDefined();
    });
  });
});
