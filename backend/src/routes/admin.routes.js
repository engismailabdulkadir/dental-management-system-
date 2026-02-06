const express = require('express');
const router = express.Router();

const protect = require('../middleware/auth.middleware');
const allowRoles = require('../middleware/role.middleware');

const {
  getAdminDashboard,
  getAllPatients,
  getPatientById,
  createPatient,
  updatePatient,
  deletePatient,
  getAllUsers,
  getDentists,
  getUserById,
  updateUser,
  deleteUser,
  getAllAppointments,
  getAppointmentsByStatus,
  updateAppointmentStatus,
  createAppointmentForPatient
} = require('../controllers/admin.controller');

router.get('/dashboard', protect, allowRoles('admin'), getAdminDashboard);

router.get('/patients', protect, allowRoles('admin'), getAllPatients);
router.get('/patients/:id', protect, allowRoles('admin'), getPatientById);
router.post('/patients', protect, allowRoles('admin'), createPatient);
router.put('/patients/:id', protect, allowRoles('admin'), updatePatient);
router.delete('/patients/:id', protect, allowRoles('admin'), deletePatient);

router.get('/users', protect, allowRoles('admin'), getAllUsers);
router.get('/dentists', protect, allowRoles('admin'), getDentists);
router.get('/users/:id', protect, allowRoles('admin'), getUserById);
router.put('/users/:id', protect, allowRoles('admin'), updateUser);
router.delete('/users/:id', protect, allowRoles('admin'), deleteUser);

router.get('/appointments', protect, allowRoles('admin'), getAllAppointments);
router.post('/appointments', protect, allowRoles('admin'), createAppointmentForPatient);
router.get('/appointments/status/:status', protect, allowRoles('admin'), getAppointmentsByStatus);
router.patch('/appointments/:id/status', protect, allowRoles('admin'), updateAppointmentStatus);

module.exports = router;
