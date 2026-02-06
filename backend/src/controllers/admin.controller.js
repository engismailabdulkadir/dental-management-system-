const User = require('../models/User');
const Patient = require('../models/Patient');
const Appointment = require('../models/Appointment');
const bcrypt = require('bcryptjs');

// Admin Dashboard (stats overview)
exports.getAdminDashboard = async (req, res) => {
  try {
    const totalUsers = await User.countDocuments();
    const totalPatients = await Patient.countDocuments();
    const totalDentists = await User.countDocuments({ role: 'dentist' });

    const totalAppointments = await Appointment.countDocuments();
    const pendingAppointments = await Appointment.countDocuments({ status: 'pending' });
    const approvedAppointments = await Appointment.countDocuments({ status: 'approved' });
    const completedAppointments = await Appointment.countDocuments({ status: 'completed' });

    res.json({
      message: 'Admin dashboard overview',
      stats: {
        users: {
          totalUsers,
          totalPatients,
          totalDentists
        },
        appointments: {
          totalAppointments,
          pendingAppointments,
          approvedAppointments,
          completedAppointments
        }
      }
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> get all dentists
exports.getDentists = async (req, res) => {
  try {
    const dentists = await User.find({ role: 'dentist' })
      .select('-password')
      .sort({ createdAt: -1 });

    res.json({
      message: 'All dentists',
      dentists
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> get all users
exports.getAllUsers = async (req, res) => {
  try {
    const users = await User.find().select('-password').sort({ createdAt: -1 });

    res.json({
      message: 'All users',
      users
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> get all patients
exports.getAllPatients = async (req, res) => {
  try {
    const patients = await Patient.find()
      .select('-password')
      .sort({ createdAt: -1 });

    res.json({
      message: 'All patients',
      patients
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> get one patient by id
exports.getPatientById = async (req, res) => {
  try {
    const patient = await Patient.findById(req.params.id).select('-password');
    if (!patient) {
      return res.status(404).json({ message: 'Patient not found' });
    }

    res.json({
      message: 'Patient details',
      patient
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> create patient
exports.createPatient = async (req, res) => {
  try {
    const { name, email, password, phone, gender } = req.body;
    if (!email || !password || !name || !gender) {
      return res.status(400).json({
        message: 'name, email, password and gender are required'
      });
    }

    const existingPatient = await Patient.findOne({ email });
    if (existingPatient) {
      return res.status(400).json({ message: 'Patient already exists' });
    }

    const salt = await bcrypt.genSalt(10);
    const hashedPassword = await bcrypt.hash(password, salt);

    const patient = await Patient.create({
      name,
      email,
      password: hashedPassword,
      phone,
      gender,
      role: 'patient'
    });

    res.status(201).json({
      message: 'Patient created successfully',
      patient: {
        id: patient._id,
        name: patient.name,
        email: patient.email,
        phone: patient.phone,
        gender: patient.gender,
        role: patient.role
      }
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> update patient
exports.updatePatient = async (req, res) => {
  try {
    const allowed = ['name', 'email', 'phone', 'gender', 'role'];
    const payload = {};
    for (const key of allowed) {
      if (req.body[key] !== undefined) payload[key] = req.body[key];
    }

    if (req.body.password) {
      const salt = await bcrypt.genSalt(10);
      payload.password = await bcrypt.hash(req.body.password, salt);
    }

    const patient = await Patient.findByIdAndUpdate(req.params.id, payload, {
      new: true,
      runValidators: true
    }).select('-password');

    if (!patient) {
      return res.status(404).json({ message: 'Patient not found' });
    }

    res.json({
      message: 'Patient updated successfully',
      patient
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> delete patient
exports.deletePatient = async (req, res) => {
  try {
    const deleted = await Patient.findByIdAndDelete(req.params.id);
    if (!deleted) {
      return res.status(404).json({ message: 'Patient not found' });
    }

    res.json({ message: 'Patient deleted successfully' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> get one user by id
exports.getUserById = async (req, res) => {
  try {
    const user = await User.findById(req.params.id).select('-password');
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    res.json({
      message: 'User details',
      user
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> update user
exports.updateUser = async (req, res) => {
  try {
    const allowed = ['name', 'email', 'role'];
    const payload = {};
    for (const key of allowed) {
      if (req.body[key] !== undefined) payload[key] = req.body[key];
    }

    const user = await User.findByIdAndUpdate(req.params.id, payload, {
      new: true,
      runValidators: true
    }).select('-password');

    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    res.json({
      message: 'User updated successfully',
      user
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> delete user
exports.deleteUser = async (req, res) => {
  try {
    const deleted = await User.findByIdAndDelete(req.params.id);
    if (!deleted) {
      return res.status(404).json({ message: 'User not found' });
    }

    res.json({ message: 'User deleted successfully' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> get all appointments
exports.getAllAppointments = async (req, res) => {
  try {
    const appointments = await Appointment.find()
      .populate('patient', 'name email phone')
      .populate('dentist', 'name email')
      .sort({ createdAt: -1 });

    res.json({
      message: 'All appointments',
      appointments
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> get appointments by status
exports.getAppointmentsByStatus = async (req, res) => {
  try {
    const { status } = req.params;

    const allowedStatus = ['pending', 'approved', 'completed', 'rejected', 'cancelled'];
    if (!allowedStatus.includes(status)) {
      return res.status(400).json({ message: 'Invalid status value' });
    }

    const appointments = await Appointment.find({ status })
      .populate('patient', 'name email phone')
      .populate('dentist', 'name email')
      .sort({ createdAt: -1 });

    res.json({
      message: `Appointments with status: ${status}`,
      appointments
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Admin -> update appointment status
exports.updateAppointmentStatus = async (req, res) => {
  try {
    const { id } = req.params;
    const nextStatus = (req.body.status || '').toString().toLowerCase();

    const allowedStatus = ['approved', 'completed', 'rejected', 'cancelled'];
    if (!allowedStatus.includes(nextStatus)) {
      return res.status(400).json({
        message: `Invalid status. Allowed: ${allowedStatus.join(', ')}`
      });
    }

    const appointment = await Appointment.findById(id);
    if (!appointment) {
      return res.status(404).json({ message: 'Appointment not found' });
    }

    if (nextStatus == 'completed' && appointment.status !== 'approved') {
      return res.status(400).json({
        message: 'Only approved appointments can be completed'
      });
    }

    appointment.status = nextStatus;
    await appointment.save();

    const fullAppointment = await Appointment.findById(appointment._id)
      .populate('patient', 'name email phone')
      .populate('dentist', 'name email');

    return res.json({
      message: `Appointment ${nextStatus}`,
      appointment: fullAppointment
    });
  } catch (error) {
    return res.status(500).json({ message: error.message });
  }
};

// Admin -> create appointment for patient
exports.createAppointmentForPatient = async (req, res) => {
  try {
    const { patientId, dentistId, service, appointmentDate, price } = req.body;

    if (!patientId || !dentistId || !service || !appointmentDate) {
      return res.status(400).json({
        message: 'patientId, dentistId, service and appointmentDate are required'
      });
    }

    const patient = await Patient.findById(patientId).select('_id name email phone gender');
    if (!patient) {
      return res.status(404).json({ message: 'Patient not found' });
    }

    const dentist = await User.findOne({ _id: dentistId, role: 'dentist' }).select('_id name email');
    if (!dentist) {
      return res.status(404).json({ message: 'Dentist not found' });
    }

    const parsedPrice = Number(price);
    if (!Number.isFinite(parsedPrice) || parsedPrice <= 0) {
      return res.status(400).json({ message: 'price must be a positive number' });
    }

    const appointment = await Appointment.create({
      patient: patient._id,
      dentist: dentist._id,
      service: service.toString().trim(),
      appointmentDate,
      price: parsedPrice
    });

    const fullAppointment = await Appointment.findById(appointment._id)
      .populate('patient', 'name email phone gender')
      .populate('dentist', 'name email')
      .select('patient dentist service appointmentDate status price');

    return res.status(201).json({
      message: 'Appointment created successfully',
      appointment: fullAppointment
    });
  } catch (error) {
    return res.status(500).json({ message: error.message });
  }
};
