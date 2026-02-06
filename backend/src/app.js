const express = require('express');
const cors = require('cors');
const morgan = require('morgan');

const app = express();

app.use(morgan('dev'));
app.use(cors());

app.use(express.json());


// ROUTES
const authRoutes = require('./routes/auth.routes');
const testRoutes = require('./routes/test.routes');
const adminRoutes = require('./routes/admin.routes');
const dentistRoutes = require('./routes/dentist.routes');
const paymentRoutes = require('./routes/payment.routes');
const patientRoutes = require('./routes/patient.routes');
const appointmentRoutes = require('./routes/appointment.routes');


app.use('/api/auth', authRoutes);
app.use('/api/test', testRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/dentist', dentistRoutes);
app.use('/api/payments', paymentRoutes);
app.use('/api/patient', patientRoutes);
app.use('/api/appointments', appointmentRoutes);


app.get('/', (req, res) => {
  res.send('Dental API is running');
});

module.exports = app;
