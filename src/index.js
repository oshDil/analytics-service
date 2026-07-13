require('dotenv').config()

const express = require('express')
const cors = require('cors')
const analyticsRouter = require('./routes/analytics.routes')
const errorHandler = require('./middleware/errorHandler')
const { register, metricsMiddleware } = require('./metrics')

const app = express()

// navigator.sendBeacon always sends credentialed requests, which the CORS
// spec forbids pairing with a wildcard Access-Control-Allow-Origin. Reflect
// the request's actual origin instead so beacon calls from the frontend
// don't get silently dropped by the browser.
app.use(cors({ origin: true, credentials: true }))
app.use(express.json())
app.use(metricsMiddleware)

app.get('/health', (req, res) => res.json({ status: 'ok' }))
app.get('/metrics', async (req, res) => {
  res.set('Content-Type', register.contentType)
  res.end(await register.metrics())
})

app.use('/analytics', analyticsRouter)

app.use((req, res) => res.status(404).json({ message: 'Not found' }))
app.use(errorHandler)

const PORT = process.env.PORT || 4004
app.listen(PORT, () => console.log(`Analytics service listening on port ${PORT}`))
