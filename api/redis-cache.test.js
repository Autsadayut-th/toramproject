const mockRedisClient = {
  on: jest.fn(),
  connect: jest.fn(),
  get: jest.fn(),
  setEx: jest.fn(),
  quit: jest.fn(),
};

jest.mock('redis', () => ({
  createClient: jest.fn(() => mockRedisClient),
}));

const redis = require('redis');
const redisCache = require('./redis-cache');

describe('redis-cache', () => {
  beforeEach(() => {
    delete process.env.REDIS_URL;
    delete process.env.AI_CACHE_TTL_MS;
    jest.clearAllMocks();
    mockRedisClient.connect.mockResolvedValue();
    mockRedisClient.get.mockResolvedValue(null);
    mockRedisClient.setEx.mockResolvedValue('OK');
    mockRedisClient.quit.mockResolvedValue();
  });

  afterEach(async () => {
    await redisCache.cleanupRedis();
  });

  it('reports disabled and skips read/write when REDIS_URL is unset', async () => {
    expect(redisCache.isRedisEnabled()).toBe(false);
    expect(await redisCache.readAiCache('k1')).toBeNull();
    await redisCache.writeAiCache('k1', { summary: 's', explanations: ['e'] });
    expect(redis.createClient).not.toHaveBeenCalled();
  });

  it('resolves AI_CACHE_TTL_MS within bounds', () => {
    expect(redisCache.resolveAiCacheTtlMs()).toBe(300000);
    process.env.AI_CACHE_TTL_MS = '60000';
    expect(redisCache.resolveAiCacheTtlMs()).toBe(60000);
    process.env.AI_CACHE_TTL_MS = '500';
    expect(redisCache.resolveAiCacheTtlMs()).toBe(300000);
  });

  it('builds deterministic cache key', () => {
    const key = redisCache.buildAiCacheKey({ level: 10 }, ['rec1']);
    expect(key).toContain('toram:ai:');
    expect(key).toContain('rec1');
  });

  it('connects lazily, writes and reads cache when REDIS_URL is set', async () => {
    process.env.REDIS_URL = 'redis://localhost:6379';
    expect(redisCache.isRedisEnabled()).toBe(true);

    await redisCache.writeAiCache('k2', {
      summary: 'Good build',
      explanations: ['Use STR'],
    });
    expect(redis.createClient).toHaveBeenCalledWith({
      url: 'redis://localhost:6379',
    });
    expect(mockRedisClient.setEx).toHaveBeenCalledWith(
      'k2',
      300,
      JSON.stringify({ summary: 'Good build', explanations: ['Use STR'] }),
    );

    mockRedisClient.get.mockResolvedValueOnce(
      JSON.stringify({ summary: 'Good build', explanations: ['Use STR'] }),
    );
    const cached = await redisCache.readAiCache('k2');
    expect(cached).toEqual({
      summary: 'Good build',
      explanations: ['Use STR'],
    });

    await redisCache.cleanupRedis();
    expect(mockRedisClient.quit).toHaveBeenCalledTimes(1);
  });

  it('handles redis read/write errors gracefully', async () => {
    process.env.REDIS_URL = 'redis://localhost:6379';
    const errSpy = jest.spyOn(console, 'error').mockImplementation(() => {});

    mockRedisClient.get.mockRejectedValueOnce(new Error('read fail'));
    expect(await redisCache.readAiCache('k3')).toBeNull();

    mockRedisClient.setEx.mockRejectedValueOnce(new Error('write fail'));
    await expect(
      redisCache.writeAiCache('k3', { summary: 's', explanations: [] }),
    ).resolves.toBeUndefined();

    errSpy.mockRestore();
  });
});
