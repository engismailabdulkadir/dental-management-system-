const Appointment = require('../models/Appointment');

// CREATE APPOINTMENT
exports.createAppointment = async (req, res) => {
  try {
    const { dentistId, service, appointmentDate } = req.body;

    const appointment = await Appointment.create({
      patient: req.user.id,
      dentist: dentistId,
      service,
      appointmentDate,
      price: 50
    });

    res.status(201).json({
      message: 'Appointment created successfully',
      appointment
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// GET MY APPOINTMENTS
exports.getMyAppointments = async (req, res) => {
  try {
    const appointments = await Appointment.find({
      patient: req.user.id
    }).populate('dentist', 'name email role');

    res.json({
      message: 'My appointments',
      appointments
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
