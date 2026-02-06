const Appointment = require('../models/Appointment');

// APPROVE
exports.approveAppointment = async (req, res) => {
  const appointment = await Appointment.findById(req.params.id);
  if (!appointment) {
    return res.status(404).json({ message: 'Appointment not found' });
  }

  appointment.status = 'approved';
  await appointment.save();

  res.json({ message: 'Appointment approved' });
};

// COMPLETE
exports.completeAppointment = async (req, res) => {
  const appointment = await Appointment.findById(req.params.id);
  if (!appointment) {
    return res.status(404).json({ message: 'Appointment not found' });
  }

  appointment.status = 'completed'; // Hadda WAA OK
  await appointment.save();

  res.json({ message: 'Appointment completed' });
};
