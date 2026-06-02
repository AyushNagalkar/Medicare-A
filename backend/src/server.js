import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import { query } from "./db.js";

dotenv.config();

const app = express();
const port = process.env.PORT || 4000;
const jwtSecret = process.env.JWT_SECRET || "dev_secret";

app.use(cors());
app.use(express.json());

function toUserPayload(row) {
  return {
    id: row.id,
    firstName: row.first_name,
    lastName: row.last_name,
    email: row.email,
    role: row.role,
    registrationNumber: row.registration_number,
  };
}

app.get("/api/health", (_req, res) => {
  res.json({ ok: true, service: "medicare-backend" });
});

app.post("/api/auth/register", async (req, res) => {
  try {
    const { firstName, lastName, email, password, role, registrationNumber } =
      req.body;

    if (!firstName || !lastName || !email || !password || !role) {
      return res.status(400).json({ message: "Missing required fields." });
    }

    if (!["doctor", "patient"].includes(role)) {
      return res.status(400).json({ message: "Invalid role." });
    }

    const passwordHash = await bcrypt.hash(password, 10);
    const insertedUser = await query(
      `INSERT INTO users(first_name, last_name, email, password_hash, role, registration_number)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING *`,
      [firstName, lastName, email.toLowerCase(), passwordHash, role, registrationNumber ?? null]
    );

    const user = insertedUser.rows[0];
    let roleEntityId = null;

    if (role === "patient") {
      const patientCode = `PT-${Date.now().toString().slice(-8)}`;
      const patient = await query(
        `INSERT INTO patients(user_id, patient_code) VALUES ($1, $2) RETURNING id`,
        [user.id, patientCode]
      );
      roleEntityId = patient.rows[0].id;
    } else {
      const doctor = await query(
        `INSERT INTO doctors(user_id) VALUES ($1) RETURNING id`,
        [user.id]
      );
      roleEntityId = doctor.rows[0].id;
    }

    return res.status(201).json({
      message: "Registered successfully.",
      user: toUserPayload(user),
      roleEntityId,
    });
  } catch (error) {
    if (error.code === "23505") {
      return res.status(409).json({ message: "Email already registered." });
    }
    return res.status(500).json({ message: "Registration failed.", error: error.message });
  }
});

app.post("/api/auth/login", async (req, res) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ message: "Email and password are required." });
    }

    const existingUser = await query(`SELECT * FROM users WHERE email = $1`, [
      email.toLowerCase(),
    ]);

    if (!existingUser.rowCount) {
      return res.status(401).json({ message: "Invalid credentials." });
    }

    const user = existingUser.rows[0];
    const validPassword = await bcrypt.compare(password, user.password_hash);
    if (!validPassword) {
      return res.status(401).json({ message: "Invalid credentials." });
    }

    let roleEntityId = null;
    if (user.role === "patient") {
      const patient = await query(`SELECT id FROM patients WHERE user_id = $1`, [user.id]);
      roleEntityId = patient.rows[0]?.id ?? null;
    } else {
      const doctor = await query(`SELECT id FROM doctors WHERE user_id = $1`, [user.id]);
      roleEntityId = doctor.rows[0]?.id ?? null;
    }

    const token = jwt.sign({ userId: user.id, role: user.role }, jwtSecret, {
      expiresIn: "7d",
    });

    return res.json({
      token,
      user: toUserPayload(user),
      roleEntityId,
    });
  } catch (error) {
    return res.status(500).json({ message: "Login failed.", error: error.message });
  }
});

app.get("/api/patients/:patientId/dashboard", async (req, res) => {
  try {
    const { patientId } = req.params;

    const profile = await query(
      `SELECT p.id, p.patient_code, u.first_name, u.last_name, u.email
       FROM patients p
       JOIN users u ON u.id = p.user_id
       WHERE p.id = $1`,
      [patientId]
    );

    if (!profile.rowCount) {
      return res.status(404).json({ message: "Patient not found." });
    }

    const reminders = await query(
      `SELECT id, medicine_name, reminder_time, consumed, streak
       FROM medicine_reminders
       WHERE patient_id = $1
       ORDER BY reminder_time ASC`,
      [patientId]
    );

    const records = await query(
      `SELECT id, disease, diagnosis_date, medicine, notes
       FROM medical_records
       WHERE patient_id = $1
       ORDER BY created_at DESC`,
      [patientId]
    );

    return res.json({
      patient: profile.rows[0],
      reminders: reminders.rows,
      recentRecords: records.rows,
      tips: [
        "Drink plenty of water every day.",
        "Take medicines on time.",
        "Take a short walk after meals."
      ],
    });
  } catch (error) {
    return res.status(500).json({ message: "Failed to fetch dashboard.", error: error.message });
  }
});

app.get("/api/doctors/:doctorId/dashboard", async (req, res) => {
  try {
    const { doctorId } = req.params;
    const summary = await query(
      `SELECT
        (SELECT COUNT(*) FROM appointments WHERE doctor_id = $1 AND status = 'scheduled') AS upcoming_appointments,
        (SELECT COUNT(DISTINCT patient_id) FROM appointments WHERE doctor_id = $1) AS active_patients`,
      [doctorId]
    );

    const appointments = await query(
      `SELECT a.id, a.appointment_date, a.appointment_time, a.reason, a.status,
              u.first_name, u.last_name
       FROM appointments a
       JOIN patients p ON p.id = a.patient_id
       JOIN users u ON u.id = p.user_id
       WHERE a.doctor_id = $1
       ORDER BY a.appointment_date ASC`,
      [doctorId]
    );

    return res.json({
      summary: summary.rows[0],
      appointments: appointments.rows,
    });
  } catch (error) {
    return res.status(500).json({ message: "Failed to fetch doctor dashboard.", error: error.message });
  }
});

app.post("/api/patients/:patientId/records", async (req, res) => {
  try {
    const { patientId } = req.params;
    const {
      doctorId,
      disease,
      diagnosisDate,
      medicine,
      duration,
      hospital,
      doctorName,
      notes,
      precautions,
      avoid,
    } = req.body;

    if (!disease || !diagnosisDate) {
      return res.status(400).json({ message: "Disease and diagnosisDate are required." });
    }

    const inserted = await query(
      `INSERT INTO medical_records(
          patient_id, doctor_id, disease, diagnosis_date, medicine, duration, hospital,
          doctor_name, notes, precautions, avoid
       ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11)
       RETURNING *`,
      [
        patientId,
        doctorId ?? null,
        disease,
        diagnosisDate,
        medicine ?? null,
        duration ?? null,
        hospital ?? null,
        doctorName ?? null,
        notes ?? null,
        precautions ?? null,
        avoid ?? null,
      ]
    );

    return res.status(201).json(inserted.rows[0]);
  } catch (error) {
    return res.status(500).json({ message: "Failed to save medical record.", error: error.message });
  }
});

app.use((err, _req, res, _next) => {
  return res.status(500).json({ message: "Unhandled error.", error: err.message });
});

app.listen(port, () => {
  console.log(`MediCare backend running on port ${port}`);
});
