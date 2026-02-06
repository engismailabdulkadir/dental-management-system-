const express = require('express');
const router = express.Router();

const protect = require('../middleware/auth.middleware');
const allowRoles = require('../middleware/role.middleware');
const {
  makePayment,
  getMyPayments,
  getAllPayments
} = require('../controllers/payment.controller');

// PATIENT -> make payment
router.post('/', protect, allowRoles('patient'), makePayment);

// PATIENT -> list own payments
router.get('/my', protect, allowRoles('patient'), getMyPayments);

// ADMIN -> list all payments
router.get('/', protect, allowRoles('admin'), getAllPayments);

module.exports = router;
