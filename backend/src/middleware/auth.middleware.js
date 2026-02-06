const jwt = require('jsonwebtoken');
const User = require('../models/User');
const Patient = require('../models/Patient');

module.exports = async (req, res, next) => {
  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'No token provided' });
  }

  const token = authHeader.split(' ')[1];

  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET);

    // Return richer user payload so frontend can build session safely.
    let entity = null;
    if (decoded.role === 'patient') {
      entity = await Patient.findById(decoded.id).select('_id name email role');
    } else {
      entity = await User.findById(decoded.id).select('_id name email role');
    }

    if (!entity) {
      return res.status(401).json({ message: 'Token user not found' });
    }

    req.user = {
      id: entity._id.toString(),
      name: entity.name,
      email: entity.email,
      role: entity.role
    };

    next();
  } catch (error) {
    return res.status(401).json({ message: 'Invalid token' });
  }
};
