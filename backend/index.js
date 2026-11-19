// Import Express
// Express is the Node.js framework used to create our backend servers


const express = require('express')
const { v4: uuidv4 } = require('uuid');

// Import CORS_ORIGIN from our configuration file
// CORS_ORIGIN determines which frontend origin is allowed 
// to make requests to this backend
const { CORS_ORIGIN } = require('./config')
console.log(require('./config'))
console.log(CORS_ORIGIN)

const ID = uuidv4()

// Define the port that the backend server will listen on
// The backend will be available on port 8080
const PORT = 8080

// This API only exposes unauthenticated, read-only GET endpoints.
// No cookies, sessions, or state-changing operations are implemented.
// CSRF protection is not applicable to the current API design.
// nosemgrep: javascript.express.security.audit.express-check-csurf-middleware-usage.express-check-csurf-middleware-usage
const app = express()
app.use(express.json())

app.use((req, res, next) => {
    res.setHeader('Access-Control-Allow-Origin', CORS_ORIGIN)
    res.setHeader('Access-Control-Allow-Methods', 'GET')
    res.setHeader('Access-Control-Allow-Headers', '*')
    next();
})
app.get(/.*/, (req, res) => {
    console.log(`${new Date().toISOString()} GET`)
    res.json({id: ID})
})

app.listen(PORT, () => {
    console.log(`Backend started on ${PORT}. ctrl+c to exit`)
})