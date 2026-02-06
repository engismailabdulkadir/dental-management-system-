const Appointment = require('../models/Appointment');

// Dentist dashboard
exports.getDentistDashboard = async (req, res) => {
  return res.json({
    message: 'Welcome dentist',
    dentist: req.user
  });
};

// Dentist -> list own appointments
exports.getDentistAppointments = async (req, res) => {
  try {
    const appointments = await Appointment.find()
      .populate('patient', 'name email phone gender role')
      .populate('dentist', 'name email')
      .sort({ appointmentDate: 1, createdAt: -1 });

    const availableAppointments = appointments.filter((a) =>
      ['pending', 'approved'].includes(a.status)
    );

    return res.json({
      message: 'All appointments',
      appointments,
      availableAppointments
    });
  } catch (error) {
    return res.status(500).json({ message: error.message });
  }
};

// Dentist -> list patients linked to own appointments
exports.getDentistPatients = async (req, res) => {
  try {
    const appointments = await Appointment.find()
      .populate('patient', 'name email phone gender role')
      .sort({ createdAt: -1 });

    const unique = new Map();
    appointments.forEach((item) => {
      const patient = item.patient;
      if (patient && patient._id) {
        unique.set(patient._id.toString(), {
          _id: patient._id,
          name: patient.name,
          email: patient.email,
          phone: patient.phone,
          gender: patient.gender,
          role: patient.role || 'patient'
        });
      }
    });

    return res.json({
      message: 'All patients',
      patients: Array.from(unique.values())
    });
  } catch (error) {
    return res.status(500).json({ message: error.message });
  }
};
