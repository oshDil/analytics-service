const clickhouse = require('../config/clickhouse')

const REQUIRED_FIELDS = ['event_type', 'session_id', 'page', 'timestamp']

function validatePayload(body) {
  const missing = REQUIRED_FIELDS.filter(
    (field) => body[field] === undefined || body[field] === null || body[field] === ''
  )
  if (missing.length > 0) {
    return `Missing required field(s): ${missing.join(', ')}`
  }
  if (Number.isNaN(Date.parse(body.timestamp))) {
    return 'timestamp must be a valid date/time string'
  }
  return null
}

async function ingestEvent(req, res, next) {
  try {
    const validationError = validatePayload(req.body)
    if (validationError) {
      return res.status(400).json({ message: validationError })
    }

    const {
      event_type,
      session_id,
      page,
      timestamp,
      button,
      scroll_percent,
      duration_seconds,
      event_id,
      status,
      seats_available,
    } = req.body

    await clickhouse.insert({
      table: 'analytics_events',
      values: [
        {
          event_type,
          session_id,
          page,
          occurred_at: timestamp,
          button: button ?? null,
          scroll_percent: scroll_percent ?? null,
          duration_seconds: duration_seconds ?? null,
          event_id: event_id ?? null,
          status: status ?? null,
          seats_available: seats_available ?? null,
          raw: JSON.stringify(req.body),
        },
      ],
      format: 'JSONEachRow',
    })

    res.status(204).end()
  } catch (err) {
    next(err)
  }
}

module.exports = { ingestEvent }
