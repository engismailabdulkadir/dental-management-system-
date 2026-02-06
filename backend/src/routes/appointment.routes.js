const express = require('express');
const router = express.Router();

const protect = require('../middleware/auth.middleware');
const allowRoles = require('../middleware/role.middleware');

// PATIENT CONTROLLERS
const {
  createAppointment,
  getMyAppointments
} = require('../controllers/patientAppointment.controller');

// DENTIST CONTROLLERS
const {
  approveAppointment,
  completeAppointment
} = require('../controllers/appointmentStatus.controller');


// =====================
// 👤 PATIENT ROUTES
// =====================

// CREATE APPOINTMENT
router.post(
  '/',
  protect,
  allowRoles('patient'),
  createAppointment
);

// VIEW OWN APPOINTMENTS
router.get(
  '/my',
  protect,
  allowRoles('patient'),
  getMyAppointments
);


// =====================
// 🦷 DENTIST ROUTES
// =====================

// APPROVE APPOINTMENT
router.patch(
  '/:id/approve',
  protect,
  allowRoles('dentist'),
  approveAppointment
);

// COMPLETE APPOINTMENT
router.patch(
  '/:id/complete',
  protect,
  allowRoles('dentist'),
  completeAppointment
);

module.exports = router;
