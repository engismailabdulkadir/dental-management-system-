const Payment = require('../models/Payment');
const Appointment = require('../models/Appointment');

// PATIENT -> make payment for completed appointment
exports.makePayment = async (req, res) => {
  try {
    const { appointmentId, method, amount, status } = req.body;

    if (!appointmentId) {
      return res.status(400).json({ message: 'appointmentId is required' });
    }

    const safeMethod = (method || 'cash').toString().toLowerCase();
    if (!['cash', 'card'].includes(safeMethod)) {
      return res.status(400).json({ message: 'Payment method must be cash or card' });
    }

    const safeStatus = (status || 'paid').toString().toLowerCase();
    if (!['paid', 'unpaid'].includes(safeStatus)) {
      return res.status(400).json({ message: 'Payment status must be paid or unpaid' });
    }

    const appointment = await Appointment.findById(appointmentId);
    if (!appointment) {
      return res.status(404).json({ message: 'Appointment not found' });
    }

    if (appointment.patient.toString() !== req.user.id) {
      return res.status(403).json({
        message: 'You are not allowed to pay for this appointment'
      });
    }

    if (appointment.status !== 'completed') {
      return res.status(400).json({
        message: 'Payment allowed only for completed appointments'
      });
    }

    const existingPayment = await Payment.findOne({
      appointment: appointment._id,
      patient: req.user.id
    });

    const appointmentPrice = Number(appointment.price);
    const finalAmount = Number.isFinite(appointmentPrice) && appointmentPrice > 0
      ? appointmentPrice
      : 50;

    if (amount != null) {
      const requestedAmount = Number(amount);
      if (!Number.isFinite(requestedAmount) || requestedAmount !== finalAmount) {
        return res.status(400).json({
          message: `Amount must match appointment price: ${finalAmount}`
        });
      }
    }

    let payment;

    if (existingPayment) {
      existingPayment.amount = finalAmount;
      existingPayment.method = safeMethod;
      existingPayment.status = safeStatus;
      payment = await existingPayment.save();
    } else {
      payment = await Payment.create({
        appointment: appointment._id,
        patient: req.user.id,
        amount: finalAmount,
        method: safeMethod,
        status: safeStatus
      });
    }

    const fullPayment = await Payment.findById(payment._id)
      .populate('appointment', 'service appointmentDate status')
      .populate('patient', 'name email');

    return res.status(201).json({
      message: `Payment saved as ${safeStatus.toUpperCase()}`,
      payment: fullPayment
    });
  } catch (error) {
    return res.status(500).json({ message: error.message });
  }
};

// PATIENT -> list own payments
exports.getMyPayments = async (req, res) => {
  try {
    const payments = await Payment.find({ patient: req.user.id })
      .populate({
        path: 'appointment',
        select: 'service appointmentDate status dentist',
        populate: { path: 'dentist', select: 'name email' }
      })
      .sort({ createdAt: -1 });

    return res.json({
      message: 'My payments',
      payments
    });
  } catch (error) {
    return res.status(500).json({ message: error.message });
  }
};

// ADMIN/DENTIST -> list all payments
exports.getAllPayments = async (req, res) => {
  try {
    const payments = await Payment.find()
      .populate('patient', 'name email')
      .populate({
        path: 'appointment',
        select: 'service appointmentDate status dentist',
        populate: { path: 'dentist', select: 'name email' }
      })
      .sort({ createdAt: -1 });

    return res.json({
      message: 'All payments',
      payments
    });
  } catch (error) {
    return res.status(500).json({ message: error.message });
  }
};
