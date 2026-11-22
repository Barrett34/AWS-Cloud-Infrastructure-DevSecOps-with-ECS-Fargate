
const express = require('express');
const { v4: uuidv4 } = require('uuid');
const client = require('prom-client');
const pool = require("./db")

// Import backend configuration
const { CORS_ORIGIN } = require('./config');


// Generate a unique ID when the backend starts
const ID = uuidv4();

// Backend application port
const PORT = 8080;

// Initialize Express
const app = express();
app.use(express.json());

// ==========================================
// PROMETHEUS METRICS CONFIGURATION
// ==========================================

// Create a registry for application metrics
const register = new client.Registry();

// Collect default Node.js metrics:
// CPU, memory, garbage collection, event loop, etc.
client.collectDefaultMetrics({ register });

// Track HTTP request durations and status codes
const httpRequestDuration = new client.Histogram({
    name: 'http_request_duration_seconds',
    help: 'Duration of HTTP requests in seconds',
    labelNames: ['method', 'route', 'status_code'],
    buckets: [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10],
    registers: [register]
});

// Track total HTTP requests
const httpRequestsTotal = new client.Counter({
    name: 'http_requests_total',
    help: 'Total number of HTTP requests',
    labelNames: ['method', 'route', 'status_code'],
    registers: [register]
});

// Middleware to collect HTTP metrics
app.use((req, res, next) => {

    // Exclude Prometheus scrapes from application metrics
    if (req.path === '/metrics') {
        return next();
    }

    const end = httpRequestDuration.startTimer();

    res.on('finish', () => {
        const labels = {
            method: req.method,
            route: 'app',
            status_code: String(res.statusCode)
        };

        end(labels);
        httpRequestsTotal.inc(labels);
    });

    next();
});

// ==========================================
// PROMETHEUS METRICS ENDPOINT
// ==========================================

app.get('/metrics', async (req, res) => {
    try {
        res.set('Content-Type', register.contentType);
        res.end(await register.metrics());
    } catch (error) {
        console.error('Prometheus metrics error:', error);
        res.status(500).end('Metrics unavailable');
    }
});

// ==========================================
// CORS CONFIGURATION
// ==========================================

app.use((req, res, next) => {
    res.setHeader('Access-Control-Allow-Origin', CORS_ORIGIN);
    res.setHeader('Access-Control-Allow-Methods', 'GET');
    res.setHeader('Access-Control-Allow-Headers', '*');
    next();
});

// ==========================================
// APPLICATION API
// ==========================================

// This API exposes unauthenticated, read-only
// GET endpoints. No sessions or state-changing
// operations are implemented.

// Verify PostgreSQL connectivity.
app.get("/api/db-health", async (req, res) => {
  try {
    const result = await pool.query("SELECT NOW() AS server_time");

    res.status(200).json({
      status: "healthy",
      database: "connected",
      serverTime: result.rows[0].server_time,
    });
  } catch (error) {
    console.error("Database health check failed:", error.message);

    res.status(503).json({
      status: "unhealthy",
      database: "disconnected",
    });
  }
});

// nosemgrep: javascript.express.security.audit.express-check-csurf-middleware-usage.express-check-csurf-middleware-usage
app.get(/.*/, (req, res) => {
    console.log(`${new Date().toISOString()} GET`);
    res.json({ id: ID });
});



// ==========================================
// START EXPRESS SERVER
// ==========================================

app.listen(PORT, () => {
    console.log(`Backend started on ${PORT}. ctrl+c to exit`);
});
