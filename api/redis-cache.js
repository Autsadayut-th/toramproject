const redis = require('redis');

const DEFAULT_AI_CACHE_TTL_MS = 5 * 60 * 1000; // 5 minutes
let redisClient = null;
let isRedisConnected = false;
let connectPromise = null;

function resolveAiCacheTtlMs() {
  const configured = Number(process.env.AI_CACHE_TTL_MS ?? '');
  if (Number.isFinite(configured) && configured >= 10000 && configured <= 3600000) {
    return Math.floor(configured);
  }
  return DEFAULT_AI_CACHE_TTL_MS;
}

function isRedisEnabled() {
  return Boolean(String(process.env.REDIS_URL || '').trim());
}

async function ensureRedisConnected() {
  if (!isRedisEnabled()) {
    return false;
  }
  if (isRedisConnected && redisClient) {
    return true;
  }
  if (connectPromise) {
    return connectPromise;
  }

  connectPromise = (async () => {
    try {
      redisClient = redis.createClient({
        url: String(process.env.REDIS_URL).trim(),
      });
      redisClient.on('error', (err) => {
        console.error('Redis Client Error:', err);
        isRedisConnected = false;
      });
      await redisClient.connect();
      isRedisConnected = true;
      return true;
    } catch (error) {
      console.error('Failed to connect to Redis:', error);
      isRedisConnected = false;
      return false;
    } finally {
      connectPromise = null;
    }
  })();

  return connectPromise;
}

function buildAiCacheKey(input, recommendations) {
  return `toram:ai:${JSON.stringify({ input, recommendations })}`;
}

async function readAiCache(cacheKey) {
  const ready = await ensureRedisConnected();
  if (!ready || !redisClient) {
    return null;
  }

  try {
    const cachedValue = await redisClient.get(cacheKey);
    if (cachedValue) {
      return JSON.parse(cachedValue);
    }
    return null;
  } catch (error) {
    console.error('Redis read error:', error);
    return null;
  }
}

async function writeAiCache(cacheKey, value) {
  const ready = await ensureRedisConnected();
  if (!ready || !redisClient) {
    return;
  }

  try {
    const ttlSeconds = Math.max(1, Math.floor(resolveAiCacheTtlMs() / 1000));
    await redisClient.setEx(
      cacheKey,
      ttlSeconds,
      JSON.stringify({
        summary: value.summary,
        explanations: value.explanations,
      }),
    );
  } catch (error) {
    console.error('Redis write error:', error);
  }
}

async function cleanupRedis() {
  if (redisClient && isRedisConnected) {
    try {
      await redisClient.quit();
    } catch (error) {
      console.error('Error closing Redis connection:', error);
    } finally {
      isRedisConnected = false;
    }
  }
}

module.exports = {
  buildAiCacheKey,
  cleanupRedis,
  isRedisEnabled,
  readAiCache,
  resolveAiCacheTtlMs,
  writeAiCache,
};
