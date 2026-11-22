
const express = require("express");
const { v4: uuidv4 } = require("uuid");
const client = require("prom-client");
const pool = require("./db");
const { CORS_ORIGIN } = require("./config");

const ID = uuidv4();
const PORT = 8080;

const app = express();
app.use(express.json());

// ============================================================
// PROMETHEUS METRICS
// ============================================================

const register = new client.Registry();

client.collectDefaultMetrics({ register });

const httpRequestDuration = new client.Histogram({
  name: "http_request_duration_seconds",
  help: "Duration of HTTP requests in seconds",
  labelNames: ["method", "route", "status_code"],
  buckets: [
    0.005, 0.01, 0.025, 0.05, 0.1,
    0.25, 0.5, 1, 2.5, 5, 10
  ],
  registers: [register]
});

const httpRequestsTotal = new client.Counter({
  name: "http_requests_total",
  help: "Total number of HTTP requests",
  labelNames: ["method", "route", "status_code"],
  registers: [register]
});

app.use((req, res, next) => {
  if (req.path === "/metrics") {
    return next();
  }

  const end = httpRequestDuration.startTimer();

  res.on("finish", () => {
    const labels = {
      method: req.method,
      route: "app",
      status_code: String(res.statusCode)
    };

    end(labels);
    httpRequestsTotal.inc(labels);
  });

  next();
});

// ============================================================
// PROMETHEUS ENDPOINT
// ============================================================

app.get("/metrics", async (req, res) => {
  try {
    res.set("Content-Type", register.contentType);
    res.end(await register.metrics());
  } catch (error) {
    console.error("Prometheus metrics error:", error);
    res.status(500).end("Metrics unavailable");
  }
});

// ============================================================
// CORS CONFIGURATION
// ============================================================

app.use((req, res, next) => {
  res.setHeader("Access-Control-Allow-Origin", CORS_ORIGIN);
  res.setHeader("Access-Control-Allow-Methods", "GET");
  res.setHeader("Access-Control-Allow-Headers", "*");
  next();
});

// ============================================================
// DATABASE HEALTH CHECK
// ============================================================

app.get("/api/db-health", async (req, res) => {
  try {
    const result = await pool.query(
      "SELECT NOW() AS server_time"
    );

    res.status(200).json({
      status: "healthy",
      database: "connected",
      serverTime: result.rows[0].server_time
    });
  } catch (error) {
    console.error(
      "Database health check failed:",
      error.message
    );

    res.status(503).json({
      status: "unhealthy",
      database: "disconnected"
    });
  }
});

// ============================================================
// APPLICATION API
// ============================================================

// nosemgrep: javascript.express.security.audit.express-check-csurf-middleware-usage.express-check-csurf-middleware-usage
app.get(/.*/, (req, res) => {
  console.log(`${new Date().toISOString()} GET`);
  res.json({ id: ID });
});

// ============================================================
// SERVER STARTUP
// ============================================================

// Start the server only when executed directly.
// Automated tests can import the Express app without
// automatically listening on port 8080.

if (require.main === module) {
  app.listen(PORT, () => {
    console.log(
      `Backend started on ${PORT}. ctrl+c to exit`
    );
  });
}

module.exports = app;
