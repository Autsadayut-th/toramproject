require('dotenv').config();
const http = require('http');
const recommendHandler = require('./api/recommend');
const { REQUEST_SIZE_LIMIT, setSecurityHeaders } = require('./api/middleware');

const PORT = process.env.PORT || 3000;

class PayloadTooLargeError extends Error {
  constructor(limitBytes) {
    super(`Request body exceeds limit of ${limitBytes} bytes.`);
    this.name = 'PayloadTooLargeError';
  }
}

class InvalidJsonError extends Error {
  constructor() {
    super('Invalid JSON payload.');
    this.name = 'InvalidJsonError';
  }
}

// Wrapper to add Express-like methods to Node.js response
function enhanceResponse(res) {
  if (res.status) return res; // Already wrapped

  res.status = function (code) {
    this.statusCode = code;
    return this;
  };

  res.json = function (data) {
    this.setHeader('Content-Type', 'application/json');
    this.end(JSON.stringify(data));
    return this;
  };

  return res;
}

// Wrapper to add bounded body parsing for Node.js request
function parseRequestBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let totalBytes = 0;
    let settled = false;

    req.on('data', (chunk) => {
      if (settled) return;
      const buf = Buffer.isBuffer(chunk) ? chunk : Buffer.from(String(chunk));
      totalBytes += buf.length;
      if (totalBytes > REQUEST_SIZE_LIMIT) {
        settled = true;
        req.destroy();
        reject(new PayloadTooLargeError(REQUEST_SIZE_LIMIT));
        return;
      }
      chunks.push(buf);
    });

    req.on('error', (error) => {
      if (settled) return;
      settled = true;
      reject(error);
    });

    req.on('end', () => {
      if (settled) return;
      settled = true;
      const rawBody = Buffer.concat(chunks).toString('utf8').trim();
      if (!rawBody) {
        req.body = {};
        resolve();
        return;
      }
      try {
        req.body = JSON.parse(rawBody);
        resolve();
      } catch {
        reject(new InvalidJsonError());
      }
    });
  });
}

const server = http.createServer(async (req, res) => {
  const pathname = (req.url || '/').split('?')[0];

  enhanceResponse(res);
  setSecurityHeaders(res, { methods: 'POST, OPTIONS, GET' });

  // Route: POST /api/recommend
  if (pathname === '/api/recommend') {
    try {
      await parseRequestBody(req);
      await recommendHandler(req, res);
    } catch (error) {
      if (error instanceof PayloadTooLargeError) {
        res.status(413).json({
          error: 'Payload Too Large',
          errorCode: 'PAYLOAD_TOO_LARGE',
          message: error.message,
        });
        return;
      }
      if (error instanceof InvalidJsonError) {
        res.status(400).json({
          error: 'Bad Request',
          errorCode: 'INVALID_JSON',
          message: error.message,
        });
        return;
      }
      console.error('Handler error:', error);
      res.status(500).json({ error: 'Internal Server Error' });
    }
    return;
  }

  // Route: GET / (health check)
  if (pathname === '/' && req.method === 'GET') {
    res.status(200).json({
      status: 'ok',
      message: 'ToramOnline API Server',
      endpoints: [
        'POST /api/recommend - Get AI recommendations',
        'OPTIONS /api/recommend - CORS preflight',
        'GET / - Health check',
      ],
    });
    return;
  }

  // Route not found
  res.status(404).json({ error: 'Not Found' });
});

if (require.main === module) {
  server.listen(PORT, () => {
    console.log(`Server running on http://localhost:${PORT}`);
  });

  process.on('SIGINT', () => {
    server.close(() => {
      process.exit(0);
    });
  });
}

module.exports = { server, parseRequestBody };
