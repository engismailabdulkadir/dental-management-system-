const mongoose = require('mongoose');

const paymentSchema = new mongoose.Schema(
  {
    appointment: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Appointment',
      required: true
    },
    patient: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Patient',
      required: true
    },
    amount: {
      type: Number,
      required: true
    },
    method: {
      type: String,
      enum: ['cash', 'card'],
      default: 'cash'
    },
    status: {
      type: String,
      enum: ['paid', 'unpaid'],
      default: 'paid'
    }
  },
  { timestamps: true }
);

module.exports = mongoose.model('Payment', paymentSchema);
