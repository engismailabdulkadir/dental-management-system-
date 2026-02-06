const User = require('../models/User');
const Patient = require('../models/Patient');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

const createToken = (id, role) =>
  jwt.sign({ id, role }, process.env.JWT_SECRET, { expiresIn: '1d' });

const sanitizeEntity = (entity, role) => ({
  id: entity._id,
  name: entity.name,
  email: entity.email,
  role
});

const findByEmailAcrossRoles = async (email) => {
  const user = await User.findOne({ email });
  if (user) return { entity: user, role: user.role };

  const patient = await Patient.findOne({ email });
  if (patient) return { entity: patient, role: 'patient' };

  return null;
};

exports.register = async (req, res) => {
  try {
    const { name, email, password } = req.body;
    const role = (req.body.role || 'patient').toLowerCase();

    if (!name || !email || !password) {
      return res.status(400).json({ message: 'name, email and password are required' });
    }

    const allowedRoles = ['admin', 'dentist', 'staff', 'patient'];
    if (!allowedRoles.includes(role)) {
      return res.status(400).json({ message: 'Invalid role' });
    }

    const existing = await findByEmailAcrossRoles(email);
    if (existing) {
      return res.status(400).json({ message: 'User already exists' });
    }

    const salt = await bcrypt.genSalt(10);
    const hashedPassword = await bcrypt.hash(password, salt);

    let created;
    let createdRole = role;

    if (role === 'patient') {
      created = await Patient.create({
        name,
        email,
        password: hashedPassword,
        phone: req.body.phone,
        gender: req.body.gender || 'male',
        role: 'patient'
      });
      createdRole = 'patient';
    } else {
      created = await User.create({
        name,
        email,
        password: hashedPassword,
        role
      });
    }

    const token = createToken(created._id, createdRole);

    return res.status(201).json({
      message: 'User registered successfully',
      token,
      user: sanitizeEntity(created, createdRole)
    });
  } catch (error) {
    return res.status(500).json({ message: error.message });
  }
};

exports.login = async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({ message: 'Email and password are required' });
    }

    const found = await findByEmailAcrossRoles(email);
    if (!found) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    const { entity, role } = found;


    const isMatch = await bcrypt.compare(password, entity.password);
    if (!isMatch) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    const token = createToken(entity._id, role);

    return res.status(200).json({
      message: 'Login successful',
      token,
      user: sanitizeEntity(entity, role)
    });
  } catch (error) {
    return res.status(500).json({ message: error.message });
  }
};
