
const { Pool } = require("pg");

// Configure a PostgreSQL connection pool.
// ECS supplies these environment variables at runtime.
const pool = new Pool({
  host: process.env.DB_HOST,
  port: Number(process.env.DB_PORT || 5432),
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,

  // Encrypt connections to Amazon RDS.
  // In AWS, provide the trusted RDS CA certificate.
  ssl: {
  ca: require("fs").readFileSync(
    require("path").join(__dirname, "certs", "global-bundle.pem"),
    "utf8"
  ),
  rejectUnauthorized: true,
},

  max: 5,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 5000,
});

// Report unexpected errors from idle database clients.
pool.on("error", (err) => {
  console.error("Unexpected PostgreSQL pool error:", err.message);
});

module.exports = pool;
