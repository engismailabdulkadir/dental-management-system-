const express = require('express');
const router = express.Router();

const protect = require('../middleware/auth.middleware');
const allowRoles = require('../middleware/role.middleware');

const {
  getDentistDashboard,
  getDentistAppointments,
  getDentistPatients
} = require('../controllers/dentist.controller');

router.get('/dashboard', protect, allowRoles('dentist'), getDentistDashboard);
router.get('/appointments', protect, allowRoles('dentist'), getDentistAppointments);
router.get('/patients', protect, allowRoles('dentist'), getDentistPatients);

module.exports = router;
