const crypto = require('crypto');
const firebaseAuth = require('./firebase-auth');

function createKeyPair() {
  return crypto.generateKeyPairSync('rsa', {
    modulusLength: 2048,
    publicKeyEncoding: { type: 'spki', format: 'pem' },
    privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
  });
}

function signToken({
  privateKey,
  header = { alg: 'RS256', typ: 'JWT', kid: 'kid-1' },
  payloadOverrides = {},
}) {
  const nowSec = Math.floor(Date.now() / 1000);
  const payload = {
    iss: 'https://securetoken.google.com/toramproject-212ee',
    aud: 'toramproject-212ee',
    auth_time: nowSec - 60,
    sub: 'user-123',
    iat: nowSec - 30,
    exp: nowSec + 3600,
    email: 'user@example.com',
    email_verified: true,
    ...payloadOverrides,
  };
  const headerB64 = Buffer.from(JSON.stringify(header)).toString('base64url');
  const payloadB64 = Buffer.from(JSON.stringify(payload)).toString('base64url');
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(`${headerB64}.${payloadB64}`);
  signer.end();
  const signatureB64 = signer.sign(privateKey, 'base64url');
  return `${headerB64}.${payloadB64}.${signatureB64}`;
}

describe('firebase-auth', () => {
  let privateKey;
  let publicKey;
  const originalFetch = global.fetch;

  beforeAll(() => {
    const pair = createKeyPair();
    privateKey = pair.privateKey;
    publicKey = pair.publicKey;
  });

  beforeEach(() => {
    delete process.env.FIREBASE_PROJECT_ID;
    delete process.env.ALLOW_UNAUTHENTICATED_API;
    firebaseAuth.setCertsFetcherForTesting(async () => ({
      certs: { 'kid-1': publicKey },
      maxAgeSeconds: 3600,
    }));
    firebaseAuth.resetCertsCacheForTesting();
  });

  afterEach(() => {
    global.fetch = originalFetch;
    firebaseAuth.setCertsFetcherForTesting(null);
  });

  describe('helpers', () => {
    it('extractBearerToken extracts token case-insensitively', () => {
      expect(
        firebaseAuth.extractBearerToken({
          headers: { authorization: 'Bearer abc.def.ghi' },
        }),
      ).toBe('abc.def.ghi');
      expect(
        firebaseAuth.extractBearerToken({
          headers: { Authorization: 'bearer tok123' },
        }),
      ).toBe('tok123');
      expect(firebaseAuth.extractBearerToken({ headers: {} })).toBe('');
      expect(
        firebaseAuth.extractBearerToken({ headers: { authorization: 'Basic xyz' } }),
      ).toBe('');
    });

    it('isAuthRequired defaults to true and respects ALLOW_UNAUTHENTICATED_API', () => {
      expect(firebaseAuth.isAuthRequired()).toBe(true);
      process.env.ALLOW_UNAUTHENTICATED_API = 'true';
      expect(firebaseAuth.isAuthRequired()).toBe(false);
    });

    it('resolveFirebaseProjectId uses FIREBASE_PROJECT_ID or default', () => {
      expect(firebaseAuth.resolveFirebaseProjectId()).toBe('toramproject-212ee');
      process.env.FIREBASE_PROJECT_ID = 'custom-proj';
      expect(firebaseAuth.resolveFirebaseProjectId()).toBe('custom-proj');
    });
  });

  describe('verifyFirebaseIdToken', () => {
    it('verifies a valid RS256 Firebase ID token', async () => {
      const token = signToken({ privateKey });
      const user = await firebaseAuth.verifyFirebaseIdToken(token);
      expect(user).toEqual({
        uid: 'user-123',
        email: 'user@example.com',
        emailVerified: true,
      });
    });

    it('rejects missing or malformed tokens', async () => {
      await expect(firebaseAuth.verifyFirebaseIdToken('')).rejects.toThrow(
        'Missing authentication token',
      );
      await expect(firebaseAuth.verifyFirebaseIdToken('not-a-jwt')).rejects.toThrow(
        'Malformed authentication token',
      );
      await expect(firebaseAuth.verifyFirebaseIdToken('a.b.c')).rejects.toThrow(
        'Invalid token encoding',
      );
    });

    it('rejects unsupported alg or missing kid', async () => {
      const badAlg = signToken({
        privateKey,
        header: { alg: 'HS256', kid: 'kid-1' },
      });
      await expect(firebaseAuth.verifyFirebaseIdToken(badAlg)).rejects.toThrow(
        'Unsupported token header',
      );

      const unknownKid = signToken({
        privateKey,
        header: { alg: 'RS256', kid: 'unknown-kid' },
      });
      await expect(firebaseAuth.verifyFirebaseIdToken(unknownKid)).rejects.toThrow(
        'Unknown token signing key',
      );
    });

    it('rejects invalid signature', async () => {
      const otherKeys = createKeyPair();
      const badSigToken = signToken({ privateKey: otherKeys.privateKey });
      await expect(firebaseAuth.verifyFirebaseIdToken(badSigToken)).rejects.toThrow(
        'Invalid token signature',
      );
    });

    it('rejects invalid aud, iss, sub, exp, iat, auth_time', async () => {
      await expect(
        firebaseAuth.verifyFirebaseIdToken(
          signToken({ privateKey, payloadOverrides: { aud: 'other' } }),
        ),
      ).rejects.toThrow('Invalid token audience');

      await expect(
        firebaseAuth.verifyFirebaseIdToken(
          signToken({ privateKey, payloadOverrides: { iss: 'https://evil.test' } }),
        ),
      ).rejects.toThrow('Invalid token issuer');

      await expect(
        firebaseAuth.verifyFirebaseIdToken(
          signToken({ privateKey, payloadOverrides: { sub: '' } }),
        ),
      ).rejects.toThrow('Invalid token subject');

      const nowSec = Math.floor(Date.now() / 1000);
      await expect(
        firebaseAuth.verifyFirebaseIdToken(
          signToken({ privateKey, payloadOverrides: { exp: nowSec - 600 } }),
        ),
      ).rejects.toThrow('Authentication token expired');

      await expect(
        firebaseAuth.verifyFirebaseIdToken(
          signToken({ privateKey, payloadOverrides: { iat: nowSec + 900 } }),
        ),
      ).rejects.toThrow('Invalid token issued-at time');

      await expect(
        firebaseAuth.verifyFirebaseIdToken(
          signToken({ privateKey, payloadOverrides: { auth_time: nowSec + 900 } }),
        ),
      ).rejects.toThrow('Invalid token auth time');
    });

    it('fetches and caches Google public certs when no custom fetcher is set', async () => {
      firebaseAuth.setCertsFetcherForTesting(null);
      const mockFetch = jest.fn().mockResolvedValue({
        ok: true,
        headers: { get: () => 'public, max-age=120' },
        json: async () => ({ 'kid-1': publicKey }),
      });
      global.fetch = mockFetch;

      const token = signToken({ privateKey });
      const first = await firebaseAuth.verifyFirebaseIdToken(token);
      const second = await firebaseAuth.verifyFirebaseIdToken(token);
      expect(first.uid).toBe('user-123');
      expect(second.uid).toBe('user-123');
      expect(mockFetch).toHaveBeenCalledTimes(1);
    });

    it('throws when Google certs endpoint fails', async () => {
      firebaseAuth.setCertsFetcherForTesting(null);
      global.fetch = jest.fn().mockResolvedValue({
        ok: false,
        status: 503,
        headers: { get: () => null },
      });

      const token = signToken({ privateKey });
      await expect(firebaseAuth.verifyFirebaseIdToken(token)).rejects.toThrow(
        'Failed to fetch Firebase public keys (503)',
      );
    });
  });
});
