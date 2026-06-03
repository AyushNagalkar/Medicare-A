import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import multer from "multer";
import path from "path";
import fs from "fs";
import { query } from "./db.js";

dotenv.config();

const app = express();
const port = process.env.PORT || 4000;
const jwtSecret = process.env.JWT_SECRET || "dev_secret";

app.use(cors());
app.use(express.json());

const uploadsDir = path.resolve(process.cwd(), "uploads");
if (!fs.existsSync(uploadsDir)) fs.mkdirSync(uploadsDir, { recursive: true });
const upload = multer({ dest: uploadsDir });
app.use("/uploads", express.static(uploadsDir));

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

app.get("/api/doctors", async (_req, res) => {
  try {
    const doctors = await query(
      `SELECT d.id, d.specialization, u.first_name, u.last_name, u.email
       FROM doctors d
       JOIN users u ON u.id = d.user_id
       ORDER BY u.first_name ASC`
    );
    return res.json({ doctors: doctors.rows });
  } catch (error) {
    return res.status(500).json({ message: "Failed to list doctors.", error: error.message });
  }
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
      appointments: (
        await query(
          `SELECT a.id, a.appointment_date, a.appointment_time, a.reason, a.status,
                  d.id AS doctor_id, u.first_name AS doctor_first_name, u.last_name AS doctor_last_name, d.specialization
           FROM appointments a
           JOIN doctors d ON d.id = a.doctor_id
           JOIN users u ON u.id = d.user_id
           WHERE a.patient_id = $1
           ORDER BY a.appointment_date ASC`,
          [patientId]
        )
      ).rows,
      reports: (
        await query(
          `SELECT id, title, file_path, mime_type, created_at
           FROM reports
           WHERE patient_id = $1
           ORDER BY created_at DESC`,
          [patientId]
        )
      ).rows,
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

app.get("/api/patients/:patientId/reminders", async (req, res) => {
  try {
    const { patientId } = req.params;
    const reminders = await query(
      `SELECT id, medicine_name, reminder_time, consumed, streak
       FROM medicine_reminders
       WHERE patient_id = $1
       ORDER BY reminder_time ASC`,
      [patientId]
    );
    return res.json({ reminders: reminders.rows });
  } catch (error) {
    return res.status(500).json({ message: "Failed to load reminders.", error: error.message });
  }
});

app.post("/api/patients/:patientId/reminders", async (req, res) => {
  try {
    const { patientId } = req.params;
    const { medicineName, reminderTime } = req.body;
    if (!medicineName || !reminderTime) {
      return res.status(400).json({ message: "medicineName and reminderTime required." });
    }
    const inserted = await query(
      `INSERT INTO medicine_reminders(patient_id, medicine_name, reminder_time)
       VALUES ($1,$2,$3) RETURNING *`,
      [patientId, medicineName, reminderTime]
    );
    return res.status(201).json(inserted.rows[0]);
  } catch (error) {
    return res.status(500).json({ message: "Failed to add reminder.", error: error.message });
  }
});

app.patch("/api/patients/:patientId/reminders/:reminderId", async (req, res) => {
  try {
    const { patientId, reminderId } = req.params;
    const { consumed } = req.body;
    const updated = await query(
      `UPDATE medicine_reminders
       SET consumed = $1,
           streak = CASE WHEN $1 = true THEN streak + 1 ELSE GREATEST(streak - 1, 0) END
       WHERE id = $2 AND patient_id = $3
       RETURNING *`,
      [!!consumed, reminderId, patientId]
    );
    if (!updated.rowCount) return res.status(404).json({ message: "Reminder not found." });
    return res.json(updated.rows[0]);
  } catch (error) {
    return res.status(500).json({ message: "Failed to update reminder.", error: error.message });
  }
});

app.get("/api/patients/:patientId/appointments", async (req, res) => {
  try {
    const { patientId } = req.params;
    const appointments = await query(
      `SELECT a.id, a.appointment_date, a.appointment_time, a.reason, a.status,
              d.id AS doctor_id, u.first_name AS doctor_first_name, u.last_name AS doctor_last_name, d.specialization
       FROM appointments a
       JOIN doctors d ON d.id = a.doctor_id
       JOIN users u ON u.id = d.user_id
       WHERE a.patient_id = $1
       ORDER BY a.appointment_date ASC`,
      [patientId]
    );
    return res.json({ appointments: appointments.rows });
  } catch (error) {
    return res.status(500).json({ message: "Failed to load appointments.", error: error.message });
  }
});

app.post("/api/patients/:patientId/appointments", async (req, res) => {
  try {
    const { patientId } = req.params;
    const { doctorId, appointmentDate, appointmentTime, reason } = req.body;
    if (!doctorId || !appointmentDate || !appointmentTime || !reason) {
      return res.status(400).json({ message: "doctorId, appointmentDate, appointmentTime, reason required." });
    }
    const inserted = await query(
      `INSERT INTO appointments(patient_id, doctor_id, appointment_date, appointment_time, reason)
       VALUES ($1,$2,$3,$4,$5) RETURNING *`,
      [patientId, doctorId, appointmentDate, appointmentTime, reason]
    );
    return res.status(201).json(inserted.rows[0]);
  } catch (error) {
    return res.status(500).json({ message: "Failed to book appointment.", error: error.message });
  }
});

app.post("/api/patients/:patientId/family/invite", async (req, res) => {
  try {
    const { patientId } = req.params;
    const { familyMemberEmail } = req.body;
    if (!familyMemberEmail) return res.status(400).json({ message: "Email required." });

    // Find the user by email
    const userRes = await query(`SELECT id FROM users WHERE email = $1`, [familyMemberEmail.toLowerCase()]);
    if (!userRes.rowCount) return res.status(404).json({ message: "User not found with that email." });
    const familyUserId = userRes.rows[0].id;

    // Get the family member's patient record
    const patientRes = await query(`SELECT id FROM patients WHERE user_id = $1`, [familyUserId]);
    if (!patientRes.rowCount) return res.status(404).json({ message: "User is not a patient." });
    const familyMemberId = patientRes.rows[0].id;

    if (familyMemberId === patientId) return res.status(400).json({ message: "Cannot connect to yourself." });

    // Insert connection request
    await query(
      `INSERT INTO family_connections(patient_id, family_member_id, status)
       VALUES ($1, $2, 'pending')
       ON CONFLICT DO NOTHING`,
      [patientId, familyMemberId]
    );
    return res.status(201).json({ message: "Invitation sent." });
  } catch (error) {
    return res.status(500).json({ message: "Failed to send invitation.", error: error.message });
  }
});

app.get("/api/patients/:patientId/family/requests/incoming", async (req, res) => {
  try {
    const { patientId } = req.params;
    const requests = await query(
      `SELECT fc.id, fc.status, fc.created_at,
              p.id AS patient_id, p.patient_code,
              u.first_name, u.last_name, u.email
       FROM family_connections fc
       JOIN patients p ON p.id = fc.patient_id
       JOIN users u ON u.id = p.user_id
       WHERE fc.family_member_id = $1 AND fc.status = 'pending'`,
      [patientId]
    );
    return res.json({ requests: requests.rows });
  } catch (error) {
    return res.status(500).json({ message: "Failed to load requests.", error: error.message });
  }
});
app.patch("/api/family/requests/:requestId", async (req, res) => {
  try {
    const { requestId } = req.params;
    const { status } = req.body; // 'accepted' or 'rejected'
    if (!['accepted', 'rejected'].includes(status))
      return res.status(400).json({ message: "Invalid status." });

    const updated = await query(
      `UPDATE family_connections SET status = $1 WHERE id = $2 RETURNING *`,
      [status, requestId]
    );
    if (!updated.rowCount) return res.status(404).json({ message: "Request not found." });
    return res.json(updated.rows[0]);
  } catch (error) {
    return res.status(500).json({ message: "Failed to update request.", error: error.message });
  }
});

app.get("/api/patients/:patientId/family/connections", async (req, res) => {
  try {
    const { patientId } = req.params;
    const connections = await query(
      `SELECT fc.id, fc.created_at,
              p.id AS family_patient_id, p.patient_code,
              u.first_name, u.last_name, u.email
       FROM family_connections fc
       JOIN patients p ON p.id = fc.family_member_id
       JOIN users u ON u.id = p.user_id
       WHERE fc.patient_id = $1 AND fc.status = 'accepted'
       UNION
       SELECT fc.id, fc.created_at,
              p.id AS family_patient_id, p.patient_code,
              u.first_name, u.last_name, u.email
       FROM family_connections fc
       JOIN patients p ON p.id = fc.patient_id
       JOIN users u ON u.id = p.user_id
       WHERE fc.family_member_id = $1 AND fc.status = 'accepted'`,
      [patientId]
    );
    return res.json({ connections: connections.rows });
  } catch (error) {
    return res.status(500).json({ message: "Failed to load connections.", error: error.message });
  }
});

app.get("/api/patients/:patientId/family/:familyPatientId/health", async (req, res) => {
  try {
    const { patientId, familyPatientId } = req.params;

    // Verify the connection is accepted
    const conn = await query(
      `SELECT * FROM family_connections
       WHERE ((patient_id = $1 AND family_member_id = $2) OR (patient_id = $2 AND family_member_id = $1))
         AND status = 'accepted'`,
      [patientId, familyPatientId]
    );
    if (!conn.rowCount) return res.status(403).json({ message: "Not connected." });

    // Fetch family member's basic info, reminders, recent records
    const profile = await query(
      `SELECT p.id, p.patient_code, u.first_name, u.last_name, u.email
       FROM patients p JOIN users u ON u.id = p.user_id
       WHERE p.id = $1`,
      [familyPatientId]
    );
    const reminders = await query(
      `SELECT id, medicine_name, reminder_time, consumed, streak
       FROM medicine_reminders WHERE patient_id = $1 ORDER BY reminder_time ASC`,
      [familyPatientId]
    );
    const records = await query(
      `SELECT id, disease, diagnosis_date, medicine, notes
       FROM medical_records WHERE patient_id = $1 ORDER BY created_at DESC LIMIT 5`,
      [familyPatientId]
    );

    return res.json({
      patient: profile.rows[0],
      reminders: reminders.rows,
      recentRecords: records.rows,
    });
  } catch (error) {
    return res.status(500).json({ message: "Failed to load health data.", error: error.message });
  }
});

app.patch("/api/patients/:patientId/profile", async (req, res) => {
  try {
    const { patientId } = req.params;
    const { firstName, lastName, email } = req.body;
    if (!firstName && !lastName && !email) {
      return res.status(400).json({ message: "At least one field to update required." });
    }

    // Get user_id from patient
    const patientRes = await query(`SELECT user_id FROM patients WHERE id = $1`, [patientId]);
    if (!patientRes.rowCount) return res.status(404).json({ message: "Patient not found." });
    const userId = patientRes.rows[0].user_id;

    const updates = [];
    const values = [];
    let idx = 1;
    if (firstName) {
      updates.push(`first_name = $${idx++}`);
      values.push(firstName);
    }
    if (lastName) {
      updates.push(`last_name = $${idx++}`);
      values.push(lastName);
    }
    if (email) {
      updates.push(`email = $${idx++}`);
      values.push(email.toLowerCase());
    }
    values.push(userId);
    await query(
      `UPDATE users SET ${updates.join(", ")} WHERE id = $${idx} RETURNING *`,
      values
    );
    return res.json({ message: "Profile updated successfully." });
  } catch (error) {
    if (error.code === "23505") return res.status(409).json({ message: "Email already in use." });
    return res.status(500).json({ message: "Update failed.", error: error.message });
  }
});

app.post("/api/patients/:patientId/change-password", async (req, res) => {
  try {
    const { patientId } = req.params;
    const { oldPassword, newPassword } = req.body;
    if (!oldPassword || !newPassword) {
      return res.status(400).json({ message: "Old and new password required." });
    }

    const patientRes = await query(`SELECT user_id FROM patients WHERE id = $1`, [patientId]);
    if (!patientRes.rowCount) return res.status(404).json({ message: "Patient not found." });
    const userId = patientRes.rows[0].user_id;

    const userRes = await query(`SELECT password_hash FROM users WHERE id = $1`, [userId]);
    const valid = await bcrypt.compare(oldPassword, userRes.rows[0].password_hash);
    if (!valid) return res.status(401).json({ message: "Incorrect old password." });

    const newHash = await bcrypt.hash(newPassword, 10);
    await query(`UPDATE users SET password_hash = $1 WHERE id = $2`, [newHash, userId]);
    return res.json({ message: "Password changed successfully." });
  } catch (error) {
    return res.status(500).json({ message: "Failed to change password.", error: error.message });
  }
});

app.get("/api/patients/:patientId/stats", async (req, res) => {
  try {
    const { patientId } = req.params;
    const appointments = await query(`SELECT COUNT(*) FROM appointments WHERE patient_id = $1`, [patientId]);
    const reminders = await query(`SELECT COUNT(*) FROM medicine_reminders WHERE patient_id = $1`, [patientId]);
    const reports = await query(`SELECT COUNT(*) FROM reports WHERE patient_id = $1`, [patientId]);
    const records = await query(`SELECT COUNT(*) FROM medical_records WHERE patient_id = $1`, [patientId]);

    return res.json({
      appointments: parseInt(appointments.rows[0].count),
      reminders: parseInt(reminders.rows[0].count),
      reports: parseInt(reports.rows[0].count),
      records: parseInt(records.rows[0].count),
    });
  } catch (error) {
    return res.status(500).json({ message: "Failed to fetch stats.", error: error.message });
  }
});

app.get("/api/doctors/:doctorId/profile", async (req, res) => {
  try {
    const { doctorId } = req.params;
    const result = await query(
      `SELECT d.id, d.specialization, d.experience_years, d.bio, d.achievements,
              d.clinic_address, d.phone, d.consultation_fee, d.specialties, d.profile_picture_url,
              u.first_name, u.last_name, u.email, u.registration_number
       FROM doctors d
       JOIN users u ON u.id = d.user_id
       WHERE d.id = $1`,
      [doctorId]
    );
    if (!result.rowCount) return res.status(404).json({ message: "Doctor not found." });
    return res.json(result.rows[0]);
  } catch (error) {
    return res.status(500).json({ message: "Failed to fetch profile.", error: error.message });
  }
});
app.patch("/api/doctors/:doctorId/profile", async (req, res) => {
  try {
    const { doctorId } = req.params;
    const {
      firstName, lastName, email,
      specialization, experienceYears, bio, achievements,
      clinicAddress, phone, consultationFee, specialties
    } = req.body;

    // Update users table
    const userUpdates = [];
    const userValues = [];
    let idx = 1;
    if (firstName) { userUpdates.push(`first_name = $${idx++}`); userValues.push(firstName); }
    if (lastName) { userUpdates.push(`last_name = $${idx++}`); userValues.push(lastName); }
    if (email) { userUpdates.push(`email = $${idx++}`); userValues.push(email.toLowerCase()); }
    if (userUpdates.length > 0) {
      const doctorRes = await query(`SELECT user_id FROM doctors WHERE id = $1`, [doctorId]);
      const userId = doctorRes.rows[0].user_id;
      userValues.push(userId);
      await query(`UPDATE users SET ${userUpdates.join(", ")} WHERE id = $${idx}`, userValues);
    }

    // Update doctors table
    const docUpdates = [];
    const docValues = [];
    let didx = 1;
    if (specialization !== undefined) { docUpdates.push(`specialization = $${didx++}`); docValues.push(specialization); }
    if (experienceYears !== undefined) { docUpdates.push(`experience_years = $${didx++}`); docValues.push(experienceYears); }
    if (bio !== undefined) { docUpdates.push(`bio = $${didx++}`); docValues.push(bio); }
    if (achievements !== undefined) { docUpdates.push(`achievements = $${didx++}`); docValues.push(achievements); }
    if (clinicAddress !== undefined) { docUpdates.push(`clinic_address = $${didx++}`); docValues.push(clinicAddress); }
    if (phone !== undefined) { docUpdates.push(`phone = $${didx++}`); docValues.push(phone); }
    if (consultationFee !== undefined) { docUpdates.push(`consultation_fee = $${didx++}`); docValues.push(consultationFee); }
    if (specialties !== undefined) { docUpdates.push(`specialties = $${didx++}`); docValues.push(specialties); }

    if (docUpdates.length > 0) {
      docValues.push(doctorId);
      await query(`UPDATE doctors SET ${docUpdates.join(", ")} WHERE id = $${didx}`, docValues);
    }

    return res.json({ message: "Profile updated successfully." });
  } catch (error) {
    return res.status(500).json({ message: "Update failed.", error: error.message });
  }
}); 

app.get("/api/doctors/:doctorId/profile", async (req, res) => {
  try {
    const { doctorId } = req.params;
    const result = await query(
      `SELECT d.id, d.specialization, d.experience_years, d.bio, d.achievements,
              d.clinic_address, d.phone, d.consultation_fee, d.specialties, d.profile_picture_url,
              u.first_name, u.last_name, u.email, u.registration_number
       FROM doctors d
       JOIN users u ON u.id = d.user_id
       WHERE d.id = $1`,
      [doctorId]
    );
    if (!result.rowCount) return res.status(404).json({ message: "Doctor not found." });
    return res.json(result.rows[0]);
  } catch (error) {
    console.error(error);
    return res.status(500).json({ message: "Failed to fetch profile.", error: error.message });
  }
});

app.get("/api/patients/:patientId/reports", async (req, res) => {
  try {
    const { patientId } = req.params;
    const reports = await query(
      `SELECT id, title, file_path, mime_type, created_at
       FROM reports WHERE patient_id = $1
       ORDER BY created_at DESC`,
      [patientId]
    );
    return res.json({ reports: reports.rows });
  } catch (error) {
    return res.status(500).json({ message: "Failed to list reports.", error: error.message });
  }
});

app.post("/api/patients/:patientId/reports", upload.single("file"), async (req, res) => {
  try {
    const { patientId } = req.params;
    const title = req.body.title;
    if (!req.file) return res.status(400).json({ message: "File is required." });
    if (!title) return res.status(400).json({ message: "title is required." });

    const filePath = `/uploads/${path.basename(req.file.path)}`;
    const inserted = await query(
      `INSERT INTO reports(patient_id, title, file_path, mime_type)
       VALUES ($1,$2,$3,$4) RETURNING *`,
      [patientId, title, filePath, req.file.mimetype]
    );
    return res.status(201).json(inserted.rows[0]);
  } catch (error) {
    return res.status(500).json({ message: "Failed to upload report.", error: error.message });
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

app.get("/api/doctors/:doctorId/appointments", async (req, res) => {
  try {
    const { doctorId } = req.params;
    const appointments = await query(
      `SELECT a.id, a.appointment_date, a.appointment_time, a.reason, a.status,
              p.id AS patient_id, p.patient_code,
              u.first_name AS patient_first_name, u.last_name AS patient_last_name
       FROM appointments a
       JOIN patients p ON p.id = a.patient_id
       JOIN users u ON u.id = p.user_id
       WHERE a.doctor_id = $1
       ORDER BY a.appointment_date ASC`,
      [doctorId]
    );
    return res.json({ appointments: appointments.rows });
  } catch (error) {
    return res.status(500).json({ message: "Failed to load doctor appointments.", error: error.message });
  }
});

app.patch("/api/doctors/:doctorId/appointments/:appointmentId", async (req, res) => {
  try {
    const { doctorId, appointmentId } = req.params;
    const { status } = req.body;
    if (!status) return res.status(400).json({ message: "status required." });
    const updated = await query(
      `UPDATE appointments SET status = $1
       WHERE id = $2 AND doctor_id = $3
       RETURNING *`,
      [status, appointmentId, doctorId]
    );
    if (!updated.rowCount) return res.status(404).json({ message: "Appointment not found." });
    return res.json(updated.rows[0]);
  } catch (error) {
    return res.status(500).json({ message: "Failed to update appointment.", error: error.message });
  }
});

app.delete("/api/doctors/:doctorId/appointments/:appointmentId", async (req, res) => {
  try {
    const { doctorId, appointmentId } = req.params;
    const deleted = await query(
      `DELETE FROM appointments WHERE id = $1 AND doctor_id = $2 RETURNING id`,
      [appointmentId, doctorId]
    );
    if (!deleted.rowCount) return res.status(404).json({ message: "Appointment not found." });
    return res.json({ ok: true });
  } catch (error) {
    return res.status(500).json({ message: "Failed to delete appointment.", error: error.message });
  }
});

app.get("/api/doctors/:doctorId/patients", async (req, res) => {
  try {
    const { doctorId } = req.params;
    // Get all patients (everyone with role patient)
    const allPatients = await query(
      `SELECT p.id, p.patient_code, u.first_name, u.last_name, u.email,
              (SELECT COUNT(*) FROM medical_records mr WHERE mr.patient_id = p.id) AS records_count
       FROM patients p
       JOIN users u ON u.id = p.user_id
       ORDER BY u.first_name ASC`
    );
    // Optionally, also include whether this doctor is already linked
    const linked = await query(
      `SELECT patient_id FROM doctor_patients WHERE doctor_id = $1`,
      [doctorId]
    );
    const linkedIds = new Set(linked.rows.map(r => r.patient_id));
    const patientsWithLinkStatus = allPatients.rows.map(p => ({
      ...p,
      isLinked: linkedIds.has(p.id)
    }));
    return res.json({ patients: patientsWithLinkStatus });
  } catch (error) {
    return res.status(500).json({ message: "Failed to load patients.", error: error.message });
  }
});
// Get all patients (for doctor to browse and link)
app.get("/api/patients/all", async (req, res) => {
  try {
    const patients = await query(
      `SELECT p.id, p.patient_code, u.first_name, u.last_name, u.email,
              (SELECT COUNT(*) FROM medical_records WHERE patient_id = p.id) AS records_count
       FROM patients p
       JOIN users u ON u.id = p.user_id
       ORDER BY u.first_name ASC`
    );
    return res.json({ patients: patients.rows });
  } catch (error) {
    return res.status(500).json({ message: "Failed to fetch patients.", error: error.message });
  }
});
app.post("/api/doctors/:doctorId/patients/link", async (req, res) => {
  try {
    const { doctorId } = req.params;
    const { patientCode, patientId } = req.body;
    if (!patientCode && !patientId) {
      return res.status(400).json({ message: "patientCode or patientId required." });
    }

    const patient = patientId
      ? await query(`SELECT id FROM patients WHERE id = $1`, [patientId])
      : await query(`SELECT id FROM patients WHERE patient_code = $1`, [patientCode]);

    if (!patient.rowCount) return res.status(404).json({ message: "Patient not found." });
    const pid = patient.rows[0].id;

    await query(
      `INSERT INTO doctor_patients(doctor_id, patient_id)
       VALUES ($1,$2)
       ON CONFLICT DO NOTHING`,
      [doctorId, pid]
    );
    return res.json({ ok: true, patientId: pid });
  } catch (error) {
    return res.status(500).json({ message: "Failed to link patient.", error: error.message });
  }
});

app.get("/api/patients/:patientId/details", async (req, res) => {
  try {
    const { patientId } = req.params;
    const patient = await query(
      `SELECT p.id, p.patient_code, u.first_name, u.last_name, u.email
       FROM patients p
       JOIN users u ON u.id = p.user_id
       WHERE p.id = $1`,
      [patientId]
    );
    if (!patient.rowCount) return res.status(404).json({ message: "Patient not found." });

    const records = await query(
      `SELECT id, disease, diagnosis_date, medicine, duration, hospital, doctor_name, notes, precautions, avoid, created_at
       FROM medical_records
       WHERE patient_id = $1
       ORDER BY created_at DESC`,
      [patientId]
    );

    const reports = await query(
      `SELECT id, title, file_path, mime_type, created_at
       FROM reports
       WHERE patient_id = $1
       ORDER BY created_at DESC`,
      [patientId]
    );

    return res.json({
      patient: patient.rows[0],
      records: records.rows,
      reports: reports.rows,
    });
  } catch (error) {
    return res.status(500).json({ message: "Failed to load patient details.", error: error.message });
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
