const express = require('express');
const router = express.Router();

const {
  registerPatient,
  loginPatient
} = require('../controllers/patientAuth.controller');

const protect = require('../middleware/auth.middleware');
const allowRoles = require('../middleware/role.middleware');

// AUTH
router.post('/register', registerPatient);
router.post('/login', loginPatient);

// DASHBOARD (PATIENT ONLY)
router.get(
  '/dashboard',
  protect,
  allowRoles('patient'),
  (req, res) => {
    res.json({
      message: 'Welcome patient',
      user: req.user
    });
  }
);

module.exports = router;
