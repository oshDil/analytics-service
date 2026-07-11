const express = require('express')
const controller = require('../controllers/analytics.controller')

const router = express.Router()

router.post('/', controller.ingestEvent)

module.exports = router
