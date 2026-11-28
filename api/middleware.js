// Rate limiting in-memory store (for single server; use Redis for distributed)
const RATE_LIMIT_STORE = new Map();
const RATE_LIMIT_WINDOW_MS = 60 * 1000; // 1 minute window
const RATE_LIMIT_MAX_REQUESTS = 30; // 30 requests per minute
const RATE_LIMIT_MAX_KEYS = 2000;
const REQUEST_SIZE_LIMIT = 1024 * 100; // 100KB max request size
const ALLOWED_PERSONAL_STAT_TYPES = new Set(['', 'CRT', 'LUK', 'TEC', 'MNT']);
const ALLOWED_ARMOR_MODES = new Set(['', 'normal', 'heavy', 'light']);

function cleanupRateLimitStore(now) {
  for (const [key, record] of RATE_LIMIT_STORE.entries()) {
    if (!record || now - record.windowStart > RATE_LIMIT_WINDOW_MS) {
      RATE_LIMIT_STORE.delete(key);
    }
  }
  if (RATE_LIMIT_STORE.size > RATE_LIMIT_MAX_KEYS) {
    const excess = RATE_LIMIT_STORE.size - RATE_LIMIT_MAX_KEYS;
    let removed = 0;
    for (const key of RATE_LIMIT_STORE.keys()) {
      RATE_LIMIT_STORE.delete(key);
      removed += 1;
      if (removed >= excess) {
        break;
      }
    }
  }
}

/**
 * Simple rate limiter by IP address
 * @param {string} ip - Client IP address
 * @returns {boolean} - true if request is allowed, false if rate limited
 */
function checkRateLimit(ip) {
  const now = Date.now();
  const key = `rate:${ip}`;

  if (RATE_LIMIT_STORE.size > RATE_LIMIT_MAX_KEYS) {
    cleanupRateLimitStore(now);
  }

  if (!RATE_LIMIT_STORE.has(key)) {
    RATE_LIMIT_STORE.set(key, {
      requests: 1,
      windowStart: now,
    });
    return true;
  }

  const record = RATE_LIMIT_STORE.get(key);
  const windowElapsed = now - record.windowStart;

  // Reset window if expired
  if (windowElapsed > RATE_LIMIT_WINDOW_MS) {
    RATE_LIMIT_STORE.set(key, {
      requests: 1,
      windowStart: now,
    });
    return true;
  }

  // Check if over limit
  if (record.requests >= RATE_LIMIT_MAX_REQUESTS) {
    return false;
  }

  // Increment request count
  record.requests += 1;
  return true;
}

/**
 * Get client IP from request (handles proxies)
 * @param {object} req - Node request object
 * @returns {string} - Client IP address
 */
function getClientIp(req) {
  // Try headers set by reverse proxies
  const forwarded = req.headers['x-forwarded-for'];
  if (forwarded) {
    // x-forwarded-for can be comma-separated list
    return forwarded.split(',')[0].trim();
  }

  const realIp = req.headers['x-real-ip'];
  if (realIp) {
    return realIp;
  }

  // Fallback to direct connection
  return req.socket?.remoteAddress || req.connection?.remoteAddress || 'unknown';
}

/**
 * Validate and sanitize input payload
 * @param {object} input - Raw input object
 * @returns {object} - Validated/sanitized input, or throws on invalid
 */
function validateInput(input) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    throw new Error('Request body must be a JSON object.');
  }

  if (input.level !== undefined) {
    const level = Number(input.level);
    if (!Number.isFinite(level) || level < 1 || level > 999) {
      throw new Error('Invalid level: must be a number 1-999.');
    }
  }

  if (input.personalStatType !== undefined) {
    const statType = String(input.personalStatType || '').trim().toUpperCase();
    if (statType.length > 16 || !ALLOWED_PERSONAL_STAT_TYPES.has(statType)) {
      throw new Error('Invalid personalStatType: must be CRT, LUK, TEC, or MNT.');
    }
  }

  if (input.personalStatValue !== undefined) {
    const statValue = Number(input.personalStatValue);
    if (!Number.isFinite(statValue) || statValue < 0 || statValue > 255) {
      throw new Error('Invalid personalStatValue: must be a number 0-255.');
    }
  }

  // Validate character stats (if present)
  if (input.character && typeof input.character === 'object') {
    const validStats = ['STR', 'DEX', 'INT', 'AGI', 'VIT'];
    for (const stat of validStats) {
      if (input.character[stat] !== undefined) {
        const value = Number(input.character[stat]);
        if (!Number.isFinite(value) || value < 0 || value > 10000) {
          throw new Error(`Invalid ${stat}: must be a number 0-10000.`);
        }
      }
    }
  }

  // Validate equipment IDs (if present)
  if (input.equipmentSlots && typeof input.equipmentSlots === 'object') {
    const slotNames = [
      'mainWeaponId',
      'subWeaponId',
      'armorId',
      'helmetId',
      'ringId',
      'mainCrystal1',
      'mainCrystal2',
      'armorCrystal1',
      'armorCrystal2',
      'helmetCrystal1',
      'helmetCrystal2',
      'ringCrystal1',
      'ringCrystal2',
    ];
    for (const slotName of slotNames) {
      if (
        input.equipmentSlots[slotName] !== undefined &&
        input.equipmentSlots[slotName] !== null
      ) {
        const id = String(input.equipmentSlots[slotName] || '').trim();
        // Allow empty or valid strings, reject obviously malicious input
        if (id.length > 256 || /[^\w\-\.]/g.test(id)) {
          throw new Error(`Invalid ${slotName}: must be alphanumeric.`);
        }
      }
    }
    if (
      input.equipmentSlots.armorMode !== undefined &&
      input.equipmentSlots.armorMode !== null
    ) {
      const armorMode = String(input.equipmentSlots.armorMode || '')
        .trim()
        .toLowerCase();
      if (!ALLOWED_ARMOR_MODES.has(armorMode)) {
        throw new Error('Invalid armorMode: must be normal, heavy, or light.');
      }
    }
    // Validate enhance values
    const enhanceFields = [
      'enhanceMain',
      'enhanceSub',
      'enhanceArmor',
      'enhanceHelmet',
      'enhanceRing',
    ];
    for (const field of enhanceFields) {
      if (input.equipmentSlots[field] !== undefined) {
        const value = Number(input.equipmentSlots[field]);
        if (!Number.isFinite(value) || value < 0 || value > 50) {
          throw new Error(`Invalid ${field}: must be a number 0-50.`);
        }
      }
    }
  }

  // Validate build summary stats (if present)
  if (input.summary && typeof input.summary === 'object') {
    const validStats = [
      'ATK',
      'MATK',
      'DEF',
      'MDEF',
      'STR',
      'DEX',
      'INT',
      'AGI',
      'VIT',
      'ASPD',
      'CSPD',
      'FLEE',
      'CritRate',
      'CriticalRate',
      'CriticalDamage',
      'PhysicalPierce',
      'MagicPierce',
      'ElementPierce',
      'Accuracy',
      'Stability',
      'HP',
      'MP',
    ];
    for (const stat of validStats) {
      if (input.summary[stat] !== undefined) {
        const value = Number(input.summary[stat]);
        if (!Number.isFinite(value) || value < 0 || value > 100000) {
          throw new Error(`Invalid ${stat}: must be a number 0-100000.`);
        }
      }
    }
  }

  // Validate arrays
  if (
    input.fallbackRecommendations
    && !Array.isArray(input.fallbackRecommendations)
  ) {
    throw new Error('fallbackRecommendations must be an array.');
  }

  if (
    input.fallbackRecommendationItems
    && !Array.isArray(input.fallbackRecommendationItems)
  ) {
    throw new Error('fallbackRecommendationItems must be an array.');
  }

  // Limit array sizes to prevent memory bombs
  if (
    Array.isArray(input.fallbackRecommendations)
    && input.fallbackRecommendations.length > 20
  ) {
    throw new Error('fallbackRecommendations array too large (max 20 items).');
  }

  if (
    Array.isArray(input.fallbackRecommendationItems)
    && input.fallbackRecommendationItems.length > 20
  ) {
    throw new Error('fallbackRecommendationItems array too large (max 20 items).');
  }

  if (Array.isArray(input.fallbackRecommendations)) {
    for (const item of input.fallbackRecommendations) {
      if (item !== undefined && item !== null && typeof item !== 'string') {
        throw new Error('fallbackRecommendations items must be strings.');
      }
      if (typeof item === 'string' && item.length > 300) {
        throw new Error('fallbackRecommendations item exceeds max length of 300 characters.');
      }
    }
  }

  if (Array.isArray(input.fallbackRecommendationItems)) {
    for (const row of input.fallbackRecommendationItems) {
      if (!row || typeof row !== 'object' || Array.isArray(row)) {
        continue;
      }
      for (const field of ['message', 'text', 'recommendation']) {
        if (typeof row[field] === 'string' && row[field].length > 300) {
          throw new Error(`fallbackRecommendationItems.${field} exceeds max length of 300 characters.`);
        }
      }
      for (const field of ['reason', 'explanation', 'explain']) {
        if (typeof row[field] === 'string' && row[field].length > 500) {
          throw new Error(`fallbackRecommendationItems.${field} exceeds max length of 500 characters.`);
        }
      }
    }
  }

  return input;
}

/**
 * Set security headers on response
 * @param {object} res - Node response object
 * @param {object} options - Header options
 */
function setSecurityHeaders(res, options = {}) {
  // Prevent MIME type sniffing
  res.setHeader('X-Content-Type-Options', 'nosniff');

  // Prevent clickjacking
  res.setHeader('X-Frame-Options', 'DENY');

  // Enable XSS protection
  res.setHeader('X-XSS-Protection', '1; mode=block');

  // Referrer policy
  res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');

  // Permissions policy
  res.setHeader(
    'Permissions-Policy',
    'accelerometer=(), camera=(), geolocation=(), microphone=()',
  );

  // Cache control (don't cache API responses)
  res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
  res.setHeader('Pragma', 'no-cache');
  res.setHeader('Expires', '0');

  // CORS headers
  const origin = process.env.CORS_ORIGIN || '*';
  const methods = options.methods || 'POST, OPTIONS';
  res.setHeader('Access-Control-Allow-Origin', origin);
  res.setHeader('Access-Control-Allow-Methods', methods);
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  res.setHeader('Access-Control-Max-Age', '86400');
}

/**
 * Handle OPTIONS preflight requests
 * @param {object} res - Node response object
 */
function handleOptions(res) {
  setSecurityHeaders(res);
  return res.status(200).end();
}

function resetRateLimitStore() {
  RATE_LIMIT_STORE.clear();
}

module.exports = {
  checkRateLimit,
  getClientIp,
  validateInput,
  setSecurityHeaders,
  handleOptions,
  resetRateLimitStore,
  RATE_LIMIT_WINDOW_MS,
  RATE_LIMIT_MAX_REQUESTS,
  REQUEST_SIZE_LIMIT,
};
